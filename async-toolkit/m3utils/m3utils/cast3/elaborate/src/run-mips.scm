;;; run-mips.scm — Bridge script for running MiniMIPS through the interpreter
;;;
;;; Usage (from mscheme, after loading interp.scm):
;;;   (load "run-mips.scm")
;;;   (run-mips-on-hex "/path/to/trivial.hex")
;;;
;;; Or from the shell via the run-minimips.sh wrapper.

;; ====================================================================
;; 1. Read the parsed S-expression to extract func-defs
;; ====================================================================

(define *mips-parsed* #f)
(define *mips-elaborated* #f)
(define *mips-aux-parsed* '())  ;; list of parsed S-expressions from aux files

(define (mips-load-parsed! parsed-sexp-file)
  (display (string-append "Reading parsed S-expression: " parsed-sexp-file)) (newline)
  (set! *mips-parsed*
    (call-with-input-file parsed-sexp-file
      (lambda (p) (read p)))))

(define (mips-load-elaborated! elab-sexp-file)
  (display (string-append "Reading elaborated S-expression: " elab-sexp-file)) (newline)
  (set! *mips-elaborated*
    (call-with-input-file elab-sexp-file
      (lambda (p) (read p)))))

;; ====================================================================
;; 2. Inject hex loading and syscall intercept into the CHP body
;; ====================================================================

;; The elaborated flat-design now uses channel-based I/O:
;;   LoadAddr!pc; LoadData?instr;  (instead of imem[pc>>2])
;;   Result!value;                 (for syscall output)
;;
;; The interpreter doesn't support real channels yet, so we simulate
;; them: replace the send/recv pair with a foreign-call that looks up
;; the instruction from the loaded hex table.

;; Helper: deep-transform an S-expression
(define (sexp-transform sexp pred transform)
  (cond
    ((not (pair? sexp)) sexp)
    ((pred sexp) (transform sexp))
    (else (map (lambda (x) (sexp-transform x pred transform)) sexp))))

;; Load hex into instruction memory and inject a var-decl + load for
;; a hidden imem array.  Then replace (send LoadAddr pc); (recv LoadData instr)
;; with (assign instr (array-access imem (rshift pc 2))).
(define (inject-hex-load design hex-path)
  (let* ((process (or (find-tagged-child design 'process)
                      (cadr design)))  ;; fallback for old format
         ;; Find the (chp ...) node by tag (position varies)
         (chp (find-tagged-child process 'chp))
         ;; The chp body may be wrapped in (chp-block (seq ...))
         (raw-body (cadr chp))
         (body (if (and (pair? raw-body) (eq? (car raw-body) 'chp-block))
                   (cadr raw-body)
                   raw-body))
         (stmts (cdr body)))
    ;; Insert imem var-decl + foreign-call after existing var-decls
    (let split-loop ((rest stmts) (decls '()))
      (if (or (null? rest)
              (not (and (pair? (car rest)) (eq? (car (car rest)) 'var-decl))))
          ;; Insert imem decl + hex load, then rest of body
          (let ((new-seq (cons 'sequence (append (reverse decls)
                               (list '(var-decl "imem" (array-type (subrange-type (int-lit 0) (int-lit 4095)) (bits-type (int-lit 32)))))
                               (list (list 'foreign-call "read_hex_file"
                                           (list 'string-lit hex-path)
                                           (list 'id 'imem)))
                               rest))))
            ;; Write back through chp-block wrapper if present
            (if (and (pair? raw-body) (eq? (car raw-body) 'chp-block))
                (set-car! (cdr raw-body) new-seq)
                (set-car! (cdr chp) new-seq)))
          (split-loop (cdr rest) (cons (car rest) decls)))))
  ;; Replace (send LoadAddr ...) + (recv LoadData ...) with array lookup
  ;; The pattern in the seq is: ...(send "LoadAddr" pc)(recv "LoadData" instr)...
  ;; Replace the pair with: (assign (ident "instr") (array-access (ident "imem") (rshift (ident "pc") (int-lit 2))))
  (set! design
    (sexp-transform design
      (lambda (s)
        (and (pair? s) (eq? (car s) 'send)
             (pair? (cadr s)) (eq? (car (cadr s)) 'id)
             (string=? (cadr (cadr s)) "LoadAddr")))
      (lambda (s)
        ;; Replace send LoadAddr with skip (will be followed by array lookup)
        '(skip))))
  (set! design
    (sexp-transform design
      (lambda (s)
        (and (pair? s) (eq? (car s) 'recv)
             (pair? (cadr s)) (eq? (car (cadr s)) 'id)
             (string=? (cadr (cadr s)) "LoadData")))
      (lambda (s)
        ;; Replace recv LoadData with: instr := imem[pc >> 2]
        (list 'assign (list 'id 'instr)
              (list 'array-access (list 'id 'imem)
                    (list 'rshift (list 'id 'pc) (list 'int-lit 2)))))))
  ;; Replace (send Result ...) with (syscall-output value)
  (set! design
    (sexp-transform design
      (lambda (s)
        (and (pair? s) (eq? (car s) 'send)
             (pair? (cadr s)) (eq? (car (cadr s)) 'id)
             (string=? (cadr (cadr s)) "Result")))
      (lambda (s)
        ;; Replace send Result with syscall-output pseudo-stmt
        (list 'syscall-output (caddr s)))))
  ;; Replace (call "readHexInts" ...) with 0.
  ;; The foreign-call already loaded the hex file into imem; the CHP's
  ;; readHexInts("program.hex", ...) would fail because program.hex
  ;; doesn't exist at the interpreter's working directory.
  (set! design
    (sexp-transform design
      (lambda (s)
        (and (pair? s) (eq? (car s) 'apply)
             (pair? (cdr s))
             (let ((callee (cadr s)))
               (and (pair? callee) (memq (car callee) '(id ident))
                    (eq? (cadr callee) 'readHexInts)))))
      (lambda (s) '(int-lit 0))))
  design)

;; Inject syscall handler: replace (assign exc_code 8) with (syscall)
;; so SYSCALL triggers pseudo-syscall instead of exception handler.
;; Note: with channel-based design, SYSCALL exc_code=8 is now handled
;; via the Result channel in the CHP body. The inject-hex-load above
;; converts those sends to (syscall-output ...). We still need to handle
;; the case where the old exc_code=8 assign exists.
(define (inject-syscall-handler design)
  (sexp-transform design
    (lambda (s)
      (and (pair? s)
           (eq? (car s) 'assign)
           (pair? (cdr s))
           (pair? (cadr s))
           (eq? (car (cadr s)) 'id)
           (string=? (cadr (cadr s)) "exc_code")
           (pair? (cddr s))
           (pair? (caddr s))
           (eq? (car (caddr s)) 'int-lit)
           (= (cadr (caddr s)) 8)))
    (lambda (s) '(syscall))))

;; ====================================================================
;; 3. Constant extraction from parsed S-expressions
;; ====================================================================

;; Walk the parsed S-expression tree and register record type-defs
;; into the record-type-registry (needed for unpack/member-access).
(define (register-record-types-from-parsed! sexp)
  (cond
    ((not (pair? sexp)) '())
    ((and (eq? (car sexp) 'type-def)
          (pair? (cddr sexp))
          (pair? (caddr sexp))
          (eq? (car (caddr sexp)) 'record-type))
     (let ((name (if (symbol? (cadr sexp))
                     (symbol->string (cadr sexp))
                     (cadr sexp))))
       (register-record-from-type-def name (caddr sexp))))
    (else
     (for-each (lambda (child)
                 (if (pair? child) (register-record-types-from-parsed! child)))
               sexp))))

;; Walk the parsed S-expression tree and register non-record type aliases
;; (e.g., type opfield = bits[6]) into *type-alias-env* so that
;; type-expr-bit-width can resolve named types to their widths.
(define (register-type-aliases-from-parsed! sexp)
  (cond
    ((not (pair? sexp)) '())
    ((and (eq? (car sexp) 'type-def)
          (pair? (cddr sexp))
          (pair? (caddr sexp))
          (not (eq? (car (caddr sexp)) 'record-type))
          (not (eq? (car (caddr sexp)) 'enum-type))
          (not (eq? (car (caddr sexp)) 'represents-type))
          (not (eq? (car (caddr sexp)) 'set-type)))
     (let ((name (if (symbol? (cadr sexp))
                     (symbol->string (cadr sexp))
                     (cadr sexp))))
       (type-alias-register! name (caddr sexp))))
    (else
     (for-each (lambda (child)
                 (if (pair? child) (register-type-aliases-from-parsed! child)))
               sexp))))

;; Walk the parsed S-expression tree and extract (const-def "name" expr)
;; declarations.  Evaluate the expr (which should be an int-lit or hex-lit)
;; and return an alist of (name . value) pairs.
;;
;; Also extracts enum values from (type-def NAME (represents-type ...
;;   (encoding-explicit (NAME1 val1) (NAME2 val2) ...)))
;; and plain (type-def NAME (enum-type M1 M2 ...)) → assigns ordinals 0,1,...
(define (extract-const-defs sexp)
  (cond
    ((not (pair? sexp)) '())
    ((eq? (car sexp) 'const-def)
     (let* ((name (cadr sexp))
            (expr (caddr sexp))
            (val (cond
                   ((number? expr) expr)
                   ((and (pair? expr) (eq? (car expr) 'int-lit)) (cadr expr))
                   ((and (pair? expr) (eq? (car expr) 'hex-lit)) (cadr expr))
                   ;; Evaluate constant expressions referencing other constants
                   (else (eval-const-expr expr)))))
       (if (and val (number? val))
           (begin
             ;; Register immediately so later constants can reference this one
             (interp-constant-set! name val)
             (list (cons name val)))
           '())))
    ;; type-def with represents-type + encoding-explicit: extract each mapping
    ((and (eq? (car sexp) 'type-def)
          (pair? (cddr sexp))
          (pair? (caddr sexp))
          (eq? (car (caddr sexp)) 'represents-type))
     (let ((repr (caddr sexp)))
       ;; Find encoding-explicit child
       (let enc-loop ((children (cdr repr)))
         (cond
           ((null? children) '())
           ((and (pair? (car children))
                 (eq? (car (car children)) 'encoding-explicit))
            ;; Each child of encoding-explicit is (NAME val)
            ;; NAME may be a symbol or string depending on parser
            (map (lambda (mapping)
                   (let ((name (let ((raw (car mapping)))
                                 (cond
                                  ((and (pair? raw) (pair? (cdr raw)))
                                   ;; Structured: (enum-name value-name)
                                   (symbol->string (cadr raw)))
                                  ((symbol? raw) (symbol->string raw))
                                  (else raw))))
                         (val (cadr mapping)))
                     (cons name val)))
                 (cdr (car children))))
           (else (enc-loop (cdr children)))))))
    ;; type-def with enum-type: assign ordinals 0,1,2,...
    ((and (eq? (car sexp) 'type-def)
          (pair? (cddr sexp))
          (pair? (caddr sexp))
          (eq? (car (caddr sexp)) 'enum-type))
     (let ((members (cdr (caddr sexp))))
       (let loop ((ms members) (i 0) (acc '()))
         (if (null? ms) (reverse acc)
             (loop (cdr ms) (+ i 1)
                   (cons (cons (if (symbol? (car ms))
                                   (symbol->string (car ms))
                                   (car ms))
                               i) acc))))))
    (else
     (let loop ((items (cdr sexp)) (acc '()))
       (if (null? items) acc
           (loop (cdr items)
                 (append acc (extract-const-defs (car items)))))))))

;; ====================================================================
;; 3b. Constant deduplication — represents-type values override enum ordinals
;; ====================================================================

;; When both (enum-type ...) and (represents-type ... (encoding-explicit ...))
;; define the same name, the encoding-explicit values are the correct hardware
;; encodings. Since represents-type appears AFTER enum-type in source, its
;; values appear later in the extracted list. This dedup keeps the LAST
;; occurrence of each name, which is the represents-type value.
(define (dedup-constants-last-wins alist)
  (let loop ((items (reverse alist)) (seen '()) (acc '()))
    (if (null? items) acc
        (let ((key (car (car items))))
          (if (dedup-member-string key seen)
              (loop (cdr items) seen acc)
              (loop (cdr items) (cons key seen) (cons (car items) acc)))))))

;; String-safe member check (mscheme's member may use eq? not equal?)
(define (dedup-member-string s lst)
  (cond
    ((null? lst) #f)
    ((string=? s (car lst)) #t)
    (else (dedup-member-string s (cdr lst)))))

;; ====================================================================
;; 3c. Resolve set-literal constants
;; ====================================================================
;;
;; After numeric constants are dedup'd, walk all parsed files looking for
;; (const-def "name" (set-literal (ident "typename") "MEMBER1" "MEMBER2" ...)).
;; For each, resolve member names to their integer values from *mips-constants*
;; and compute the bitmask: OR of (1 << member_value) for each member.

(define (resolve-set-constants! parsed-sexps)
  (for-each
   (lambda (sexp)
     (resolve-set-constants-from! sexp))
   parsed-sexps))

(define (resolve-set-constants-from! sexp)
  (cond
   ((not (pair? sexp)) #f)
   ((and (eq? (car sexp) 'const-def)
         (pair? (cddr sexp))
         (pair? (caddr sexp))
         (eq? (car (caddr sexp)) 'set-literal))
    ;; (const-def "name" (set-literal (ident "type") "M1" "M2" ...))
    (let* ((name (cadr sexp))
           (set-expr (caddr sexp))
           (members (cddr set-expr))  ;; skip type ident, get member names
           (mask (let mloop ((ms members) (acc 0))
                   (if (null? ms) acc
                       (let* ((m (car ms))
                              (mname (if (string? m) m
                                         (if (and (pair? m) (eq? (car m) 'id))
                                             (cadr m) #f)))
                              (mval (if mname (assoc mname *mips-constants*) #f))
                              (v (if mval (cdr mval) #f)))
                         (if v
                             (mloop (cdr ms)
                                    (bitwise-ior acc (arithmetic-shift 1 v)))
                             (mloop (cdr ms) acc)))))))
      ;; Store the computed bitmask
      (set! *mips-constants* (cons (cons name mask) *mips-constants*))))
   (else
    (for-each (lambda (child)
                (if (pair? child) (resolve-set-constants-from! child)))
              (cdr sexp)))))

;; ====================================================================
;; 4. Main entry point
;; ====================================================================

(define (run-mips-on-hex hex-path)
  (let ((tmpdir (let ((t (Env.Get "TMPDIR")))
                  (if (and (string? t) (> (string-length t) 0)) t "/tmp"))))
    (run-mips-on-hex-with-files
      (string-append tmpdir "/cast3c_mips_seq_parsed.sexp")
      (string-append tmpdir "/cast3c_mips_seq_elab.sexp")
      hex-path)))

(define (run-mips-on-hex-with-files parsed-file elab-file hex-path)
  (display "=== MiniMIPS End-to-End Test ===") (newline)

  ;; Step 1: Load parsed output and register func-defs + constants
  ;; Preserve any procedures already registered (e.g., from MipsExecute)
  (mips-load-parsed! parsed-file)
  (register-func-defs-from-parsed! *mips-parsed*)
  (display (string-append "Registered " (number->string (length *proc-table*))
                          " procedures from parsed output")) (newline)

  ;; Step 1b: Extract constants from parsed output and append globally
  ;; so procedure bodies can reference them (MASK32, SIGN32, etc.)
  ;; Append to existing (may have been pre-loaded from types file)
  ;; Then dedup: represents-type encoding values override plain enum ordinals.
  (set! *mips-constants* (dedup-constants-last-wins
                           (append (extract-const-defs *mips-parsed*)
                                   *mips-constants*)))
  (display (string-append "Total constants: " (number->string (length *mips-constants*))
                          "")) (newline)

  ;; Step 2: Load elaborated flat-design
  (mips-load-elaborated! elab-file)
  (display "Loaded elaborated flat-design") (newline)

  ;; Step 3: Inject hex file loading + channel simulation
  (set! *mips-elaborated* (inject-hex-load *mips-elaborated* hex-path))
  (display "Injected hex file loading") (newline)

  ;; Step 4: Inject syscall handler
  (set! *mips-elaborated* (inject-syscall-handler *mips-elaborated*))
  (display "Injected syscall handler") (newline)

  ;; Step 5: Final dedup of constants — represents-type encoding values
  ;; override plain enum ordinals from all sources (main + aux files)
  (set! *mips-constants* (dedup-constants-last-wins *mips-constants*))

  ;; Step 5b: Resolve set-literal constants (requires numeric constants
  ;; to already be dedup'd so member values are correct)
  (resolve-set-constants-from! *mips-parsed*)
  (for-each resolve-set-constants-from! *mips-aux-parsed*)

  ;; Step 5c: Add qualified aliases for set constants (MipsTypes.itype_ops etc.)
  ;; The CHP body uses (member-access (id MipsTypes) itype_ops) which
  ;; the interpreter looks up as "MipsTypes.itype_ops" in *mips-constants*.
  (let ((new-quals '()))
    (for-each
     (lambda (c)
       (let ((name (car c)) (val (cdr c)))
         ;; If not already qualified, add Module.name aliases
         (if (not (let scan ((i 0))
                    (if (>= i (string-length name)) #f
                        (if (char=? (string-ref name i) #\.) #t
                            (scan (+ i 1))))))
             (begin
               (set! new-quals (cons (cons (string-append "MipsTypes." name) val)
                                     new-quals))
               (set! new-quals (cons (cons (string-append "MipsExecute." name) val)
                                     new-quals))))))
     *mips-constants*)
    (set! *mips-constants* (append new-quals *mips-constants*)))

  ;; Step 5d: Copy *mips-constants* into the interpreter's O(1) hash table.
  ;; The interpreter's (ident ...) handler uses interp-constant-lookup
  ;; which checks *interp-constants-ht*, not *mips-constants*.
  (for-each (lambda (c)
              (interp-constant-set! (car c) (cdr c)))
            *mips-constants*)

  ;; Step 6: Run the interpreter
  (display "--- Running interpreter ---") (newline)
  ;; Provide one value on the RESET input port so the initial
  ;; RESET? synchronization completes.  The second RESET? (SC_HALT)
  ;; will block — ending the simulation via deadlock.
  (run-single-process *mips-elaborated*
                      (list (cons "RESET" (list 1)))
                      10000000))

(display "run-mips.scm loaded.") (newline)
(display "  (run-mips-on-hex \"/path/to/trivial.hex\")") (newline)
