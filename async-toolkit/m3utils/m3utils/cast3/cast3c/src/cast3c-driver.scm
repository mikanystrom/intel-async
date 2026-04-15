;; cast3c-driver.scm — CHP-3 to Modula-3 compiler driver
;;
;; This file is loaded at runtime by setup.scm (not compiled into the
;; binary).  It provides:
;;
;;   - cast3c-init-globals!       Initialize cspc global state
;;   - cast3c-build-cellinfo      Build cspc cellinfo from CHP-3 ports
;;   - cast3c-type-bit-width      Extract bit width from a CHP-3 type
;;   - cast3c-extract-process     Extract process info from S-expression
;;   - cast3c-compile-sexp!       Main compilation flow (steps 0-9)
;;   - cast3c-compile-file!       Compile from pre-parsed S-expression file
;;   - cast3c-compile-cast3!      Compile from .cast3 source (via cast3fe)
;;   - cast3c-compile!            Compile by process name (.sexp lookup)
;;   - cast3c-compile-design!     Multi-process design compilation
;;
;; The cast3c-specific modules (adapter, records, rangecheck, procedures,
;; tasks, topology) are compiled into the binary and already registered.
;; The cspc infrastructure (40+ pass files) is loaded by setup.scm.


;; ===================================================================
;; 1. Initialize cspc global state for a CHP-3 process
;; ===================================================================

(define (cast3c-init-globals! proc-name)
  ;; Process identity
  (set! *the-prog-name* proc-name)
  (set! *the-proc-type-name* proc-name)

  ;; No FCSP functions — CHP-3 uses procedures (compiled separately)
  ;; and tasks (inlined by the adapter or future pass).
  (set! *the-funcs* '())
  (set! *the-func-tbl* (make-object-hash-table
                         (lambda (x) (if (pair? x) (cadr x) ""))
                         '()))

  ;; No FCSP structs yet — CHP-3 records handled separately
  (set! *the-structs* '())
  (set! *the-struct-tbl* (make-object-hash-table
                           (lambda (x) (if (pair? x) (cadr x) ""))
                           '()))

  ;; No global initialization code (CHP-3 vars are initialized inline)
  (set! *the-inits* '(sequence))
  (set! *the-initvars* '())

  ;; Clear analysis tables
  (set! *the-globals* (make-hash-table 16 atom-hash))
  (set! *the-struct-decls* '())

  ;; Stage tracking
  (set! *stage* 'init)
  'ok)


;; ===================================================================
;; 2. Build cspc cellinfo from CHP-3 port declarations
;; ===================================================================

;; Extract bit-width from a CHP-3 type expression (best effort).
;; Operates on the RAW CHP-3 type (before cast3c-convert-type).
(define (cast3c-type-bit-width ty)
  (cond
    ((not (pair? ty)) 32)
    ((eq? (car ty) 'nat-sugar-type)
     (if (and (pair? (cadr ty)) (eq? (car (cadr ty)) 'int-lit))
         (cadr (cadr ty))
         32))
    ((eq? (car ty) 'bits-type)
     (if (and (pair? (cadr ty)) (eq? (car (cadr ty)) 'int-lit))
         (cadr (cadr ty))
         32))
    ((eq? (car ty) 'sbits-type)
     (if (and (pair? (cadr ty)) (eq? (car (cadr ty)) 'int-lit))
         (cadr (cadr ty))
         32))
    ((eq? (car ty) 'bool-type) 1)
    ;; nat[lo..hi]: width from range
    ((eq? (car ty) 'nat-type)
     (let ((lo (if (and (pair? (cadr ty)) (eq? (car (cadr ty)) 'int-lit))
                   (cadr (cadr ty)) (cadr ty)))
           (hi (if (and (pair? (caddr ty)) (eq? (car (caddr ty)) 'int-lit))
                   (cadr (caddr ty)) (caddr ty))))
       (if (and (number? lo) (number? hi))
           (cast3c-ceiling-log2 (+ hi 1))
           32)))
    ;; int[lo..hi]: signed width from range
    ((eq? (car ty) 'int-type)
     (let ((lo (if (and (pair? (cadr ty)) (eq? (car (cadr ty)) 'int-lit))
                   (cadr (cadr ty)) (cadr ty)))
           (hi (if (and (pair? (caddr ty)) (eq? (car (caddr ty)) 'int-lit))
                   (cadr (caddr ty)) (caddr ty))))
       (if (and (number? lo) (number? hi))
           (cast3c-signed-width lo hi)
           32)))
    ;; Named type: look up in the Phase E type-width table
    ((eq? (car ty) 'named-type)
     (let ((entry (assoc (cadr ty) *cast3c-type-widths*)))
       (if entry (cdr entry) 32)))
    ;; Enum type: width from value count
    ((eq? (car ty) 'enum-type)
     (let ((count (length (cdr ty))))
       (cast3c-ceiling-log2 count)))
    ;; Record type: sum of field widths
    ((eq? (car ty) 'record-type)
     (let ((fields (filter (lambda (f)
                             (and (pair? f) (eq? (car f) 'field)))
                           (cdr ty))))
       (apply + (map (lambda (f) (cast3c-type-bit-width (caddr f))) fields))))
    (else 32)))


(define (cast3c-build-cellinfo proc-name ports)
  ;; Build cellinfo matching cspc's expected format.
  (let* ((user-port-defs
          (map (lambda (port)
                 (let* ((name (string->symbol (cadr port)))
                        (dir  (case (caddr port)
                                ((-) 'in)
                                ((+) 'out)
                                ((+-) 'inout)
                                (else 'in)))
                        (ty   (cadddr port))
                        (width (cast3c-type-bit-width ty))
                        ;; Channel type format: (channel standard.channel.bd (WIDTH) 1 MAXVAL f (sub-ports...))
                        ;; The (WIDTH) is a list because cspfe writes standard.channel.bd(N)
                        ;; which Scheme reads as the symbol followed by a list.
                        (chan-type
                         (list 'channel 'standard.channel.bd (list width)
                               1 (expt 2 width) 'f
                               (list
                                (list 'port-definition 'C 'out
                                      (list 'structure 'standard.channel.bdc
                                            (list (list 'port-definition 'q 'out '(node #f 1))
                                                  (list 'port-definition 'a 'in '(node #f 1)))))
                                (list 'port-definition 'D 'out
                                      (list 'node #t width))))))
                   (list 'port-definition name dir chan-type)))
               ports))
         ;; Standard system ports that cspc expects on every process
         (sys-ports
          (list (list 'port-definition 'Vdd 'in '(node #f 1))
                (list 'port-definition 'GND 'in '(node #f 1))
                (list 'port-definition '_RESET 'in '(node #f 1))
                (list 'port-definition 'START 'in '(node #f 1))
                (list 'port-definition 'DLY 'in '(node #f 1))
                (list 'port-definition 'CAPTURE 'in '(node #f 1))
                (list 'port-definition 'PASSTHRU 'in '(node #f 1))
                (list 'port-definition 'INJECT 'in '(node #f 1))))
         (all-ports (append user-port-defs sys-ports)))
    (list 'cellinfo proc-name proc-name '() all-ports)))


;; ===================================================================
;; 3. Extract a process from a cast3-file S-expression
;; ===================================================================

(define (cast3c-extract-process sexp)
  (define mod-name #f)
  (define ports '())
  (define chp-body #f)

  (define (walk node)
    (cond
      ((not (pair? node)) #f)
      ((eq? (car node) 'module)
       (set! mod-name (cadr node))
       ;; Recurse into module children to find chp, reveal, etc.
       (for-each (lambda (child)
                   (if (pair? child) (walk child)))
                 (cdr node)))
      ((eq? (car node) 'process-type)
       (set! ports (filter (lambda (p)
                             (and (pair? p) (eq? (car p) 'port)))
                           (cdr node))))
      ((eq? (car node) 'chp)
       (set! chp-body (cadr node)))
      (else
       (for-each (lambda (child)
                   (if (pair? child) (walk child)))
                 (cdr node)))))

  (walk sexp)

  (if (not mod-name)
      (error "cast3c: no module found in S-expression"))
  (if (not chp-body)
      (error "cast3c: no CHP body found in S-expression"))

  (list mod-name ports chp-body))


;; ===================================================================
;; 4. Main compilation flow
;; ===================================================================

(define (cast3c-compile-sexp! sexp)
  ;; sexp is a (cast3-file ...) from cast3fe

  ;; Step 0: Inline task calls (Phase D1+D2).
  (let ((sexp (cast3c-inline-tasks sexp)))

  ;; Step 0b: Process type definitions (Phase E).
  (cast3c-reset-records!)
  (cast3c-process-type-defs! sexp)

  ;; Step 1: Extract process info
  (let* ((info (cast3c-extract-process sexp))
         (proc-name (car info))
         (ports (cadr info))
         (chp-body (caddr info)))

    (display (string-append "cast3c: compiling process " proc-name))
    (newline)

    ;; Step 1b: Compile CHP-3 procedure declarations (Phase C1+C2).
    (let ((proc-code (cast3c-compile-procedures sexp)))
      (if (> (string-length proc-code) 0)
          (begin
            (display "cast3c: compiled procedure declarations")
            (newline))
          (begin
            (display "cast3c: no procedure declarations found")
            (newline)))

      ;; Step 2: Initialize cspc globals
      (cast3c-init-globals! proc-name)

      ;; Step 3: Build cellinfo
      (set! *cellinfo* (cast3c-build-cellinfo proc-name ports))

      ;; Step 4: Convert CHP body via adapter (cast3c- prefix).
      (let ((cspc-body (cast3c-convert-stmt chp-body)))
        (display "cast3c: adapter conversion complete")
        (newline)

        ;; Step 5: Set up program text
        (set! *the-text* (simplify-stmt cspc-body))
        (set! text0 *the-text*)

        (display "cast3c: text0 set, ready to compile")
        (newline)

        ;; Step 6: Run the 9-pass pipeline
        (display "cast3c: running compile!...")
        (newline)
        (compile!)

        (display "cast3c: compile! complete")
        (newline)

        ;; Step 7: Ensure build directory exists
        (system "mkdir -p build/src")

        ;; Step 8: Generate M3 code
        (display "cast3c: running do-m3!...")
        (newline)
        (do-m3!)

        ;; Step 9: Write compiled procedures to companion file
        (if (> (string-length proc-code) 0)
            (let* ((root (m3-ident (string->symbol proc-name)))
                   (pfn  (string-append (build-dir) root "_procs.m3"))
                   (pwr  (FileWr.Open pfn)))
              (Wr.PutText pwr
                (string-append
                 "MODULE " root "_procs;" (string #\newline)
                 (string #\newline)
                 "IMPORT Word;" (string #\newline)
                 (string #\newline)
                 proc-code
                 (string #\newline)
                 "BEGIN END " root "_procs." (string #\newline)))
              (Wr.Close pwr)
              (display (string-append "cast3c: procedures written to " pfn))
              (newline)))

        (display (string-append "cast3c: M3 code generated for " proc-name))
        (newline)
        'ok)))))


;; ===================================================================
;; 5. User-facing entry points
;; ===================================================================

;; Compile from a pre-parsed S-expression file
(define (cast3c-compile-file! cast3-sexp-file)
  (display (string-append "cast3c: reading " cast3-sexp-file))
  (newline)
  (let ((sexp (call-with-input-file cast3-sexp-file read)))
    (cast3c-compile-sexp! sexp)))

;; Compile by process name (looks for <name>.sexp)
(define (cast3c-compile! proc-name)
  (let ((filename (string-append proc-name ".sexp")))
    (display (string-append "cast3c: reading " filename))
    (newline)
    (let ((sexp (call-with-input-file filename read)))
      (cast3c-compile-sexp! sexp))))

;; Compile from a .cast3 source file (requires cast3fe)
(define (cast3c-compile-cast3! cast3-file)
  (let* ((m3u *m3utils*)
         (raw (run-command (string-append m3u "/m3arch.sh")))
         (tgt (substring raw 0 (- (string-length raw) 1)))
         (fe  (string-append m3u "/cast3/parse/" tgt "/cast3fe"))
         (tmp "/tmp/cast3c-parse-output.sexp")
         (cmd (string-append fe " " cast3-file " > " tmp))
         (ret (system cmd)))
    (if (not (= ret 0))
        (error (string-append "cast3fe failed (exit "
                              (number->string ret) ")")))
    (cast3c-compile-file! tmp)))

;; Compile a multi-process design
(define (cast3c-compile-design! sexp-file)
  (display (string-append "cast3c: compiling design from " sexp-file))
  (newline)
  (let ((sexp (call-with-input-file sexp-file read)))
    (cast3c-compile-sexp! sexp)
    (display "cast3c: design compilation complete")
    (newline)
    'ok))


(display "cast3c-driver.scm loaded.") (newline)
