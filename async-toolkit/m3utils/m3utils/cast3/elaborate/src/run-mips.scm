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

(define (mips-load-parsed! parsed-sexp-file)
  (display (string-append "Reading parsed S-expression: " parsed-sexp-file "\n"))
  (set! *mips-parsed*
    (call-with-input-file parsed-sexp-file
      (lambda (p) (read p)))))

(define (mips-load-elaborated! elab-sexp-file)
  (display (string-append "Reading elaborated S-expression: " elab-sexp-file "\n"))
  (set! *mips-elaborated*
    (call-with-input-file elab-sexp-file
      (lambda (p) (read p)))))

;; ====================================================================
;; 2. Inject hex loading and syscall intercept into the CHP body
;; ====================================================================

;; The elaborated flat-design has structure:
;;   (flat-design (process "MipsSeq" "T" (ports) (chp (seq ...body...))))
;;
;; We need to:
;;   a) Insert (foreign-call "read_hex_file" hex-path (ident "imem")) after var-decls
;;   b) Replace the exception handler for exc_code=8 with (syscall)
;;
;; Strategy for (b): we find the det-sel that checks exc_code # 0 and
;; wrap it so that exc_code=8 calls (syscall) instead.
;;
;; Actually, the simpler approach: insert a syscall check BEFORE the
;; exception handler. After the execute dispatch, before the exception
;; handling det-sel, insert:
;;   (det-sel (guard (eq (ident "exc_code") (int-lit 8)) (syscall))
;;            (guard (bool-lit true) (skip)))
;; And in the existing exception handler, skip exc_code=8 by adding
;; an extra check: exc_code # 0 && exc_code # 8.
;;
;; BUT modifying the S-expression tree is complex. Simpler approach:
;; We don't modify the exception handler. Instead, we make the syscall
;; statement handler smarter: it intercepts BEFORE the exception handler
;; runs. We do this by wrapping the entire CHP body in a step-by-step
;; executor that checks for exc_code=8 after each main-loop iteration.
;;
;; ACTUALLY, the simplest approach of all: just modify the flat-design
;; S-expression to insert our code. The seq list is easily manipulable.

;; Walk the S-expression and find the seq body of the loop guard.
;; Inside that seq, after the execute dispatch det-sel, insert our
;; syscall check. Also modify the exc_code # 0 check.

;; Helper: deep-transform an S-expression
(define (sexp-transform sexp pred transform)
  (cond
    ((not (pair? sexp)) sexp)
    ((pred sexp) (transform sexp))
    (else (map (lambda (x) (sexp-transform x pred transform)) sexp))))

;; Insert a (foreign-call ...) statement after all var-decls in the
;; outermost seq of the CHP body.
(define (inject-hex-load design hex-path)
  (let* ((process (cadr design))              ; (process "MipsSeq" "T" (ports) (chp ...))
         (chp (list-ref process 4))           ; (chp (seq ...))
         (body (cadr chp))                    ; (seq stmt1 stmt2 ...)
         (stmts (cdr body)))                  ; (stmt1 stmt2 ...)
    ;; Find the last var-decl, insert foreign-call after it
    (let split-loop ((rest stmts) (decls '()) (non-decls '()))
      (if (null? rest)
          ;; All are decls (unlikely)
          (set-car! (cdr chp)
            (cons 'seq (append (reverse decls)
                               (list (list 'foreign-call "read_hex_file"
                                           (list 'string-lit hex-path)
                                           (list 'ident "imem")))
                               (reverse non-decls))))
          (let ((s (car rest)))
            (if (and (pair? s) (eq? (car s) 'var-decl))
                (split-loop (cdr rest) (cons s decls) non-decls)
                ;; First non-decl found — insert hex load before it
                (set-car! (cdr chp)
                  (cons 'seq (append (reverse decls)
                                     (list (list 'foreign-call "read_hex_file"
                                                 (list 'string-lit hex-path)
                                                 (list 'ident "imem")))
                                     (cons s (cdr rest)))))))))))

;; Insert a syscall check after the execute dispatch.
;; We look for the exc_code # 0 check (which is a det-sel whose first
;; guard checks exc_code != 0) and add a pre-check for exc_code = 8.
(define (inject-syscall-handler design)
  ;; Walk the S-expression and find any det-sel that tests exc_code
  ;; We'll use a simpler approach: find the assign to exc_code inside
  ;; the SYSCALL case (funct_v = 12) and replace it with (syscall).
  ;;
  ;; Actually simplest: walk the tree and replace
  ;;   (assign (ident "exc_code") (int-lit 8))
  ;; with
  ;;   (syscall)
  ;; This way the SYSCALL instruction directly triggers the pseudo-syscall
  ;; instead of going through the exception handler.
  (sexp-transform design
    (lambda (s)
      (and (pair? s)
           (eq? (car s) 'assign)
           (pair? (cdr s))
           (pair? (cadr s))
           (eq? (car (cadr s)) 'ident)
           (string=? (cadr (cadr s)) "exc_code")
           (pair? (cddr s))
           (pair? (caddr s))
           (eq? (car (caddr s)) 'int-lit)
           (= (cadr (caddr s)) 8)))
    (lambda (s) '(syscall))))

;; ====================================================================
;; 3. Constant extraction from parsed S-expressions
;; ====================================================================

;; Walk the parsed S-expression tree and extract (const-def "name" expr)
;; declarations.  Evaluate the expr (which should be an int-lit or hex-lit)
;; and return an alist of (name . value) pairs.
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
                   (else #f))))
       (if val (list (cons name val)) '())))
    (else
     (let loop ((items (cdr sexp)) (acc '()))
       (if (null? items) acc
           (loop (cdr items)
                 (append acc (extract-const-defs (car items)))))))))

;; ====================================================================
;; 4. Main entry point
;; ====================================================================

(define (run-mips-on-hex hex-path)
  (run-mips-on-hex-with-files
    "/tmp/cast3c_mips_seq_parsed.sexp"
    "/tmp/cast3c_mips_seq_elab.sexp"
    hex-path))

(define (run-mips-on-hex-with-files parsed-file elab-file hex-path)
  (display "=== MiniMIPS End-to-End Test ===\n")

  ;; Step 1: Load parsed output and register func-defs + constants
  (mips-load-parsed! parsed-file)
  (set! *proc-table* '())
  (register-func-defs-from-parsed! *mips-parsed*)
  (display (string-append "Registered " (number->string (length *proc-table*))
                          " procedures from parsed output\n"))

  ;; Step 1b: Extract constants from parsed output and append globally
  ;; so procedure bodies can reference them (MASK32, SIGN32, etc.)
  ;; Append to existing (may have been pre-loaded from types file)
  (set! *mips-constants* (append (extract-const-defs *mips-parsed*)
                                  *mips-constants*))
  (display (string-append "Total constants: " (number->string (length *mips-constants*))
                          "\n"))

  ;; Step 2: Load elaborated flat-design
  (mips-load-elaborated! elab-file)
  (display "Loaded elaborated flat-design\n")

  ;; Step 3: Inject hex file loading
  (inject-hex-load *mips-elaborated* hex-path)
  (display "Injected hex file loading\n")

  ;; Step 4: Inject syscall handler
  (set! *mips-elaborated* (inject-syscall-handler *mips-elaborated*))
  (display "Injected syscall handler\n")

  ;; Step 5: Run the interpreter
  (display "--- Running interpreter ---\n")
  (run-single-process *mips-elaborated* '() 10000000))

(display "run-mips.scm loaded.\n")
(display "  (run-mips-on-hex \"/path/to/trivial.hex\")\n")
