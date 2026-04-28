;;; run-mips.scm — Run MiniMIPS through the interpreter
;;;
;;; Uses the self-contained flat-design from the elaborator.
;;; No manual extraction of constants, types, or procedures.
;;;
;;; Usage (from mscheme, after loading interp.scm):
;;;   (load "run-mips.scm")
;;;   (run-mips-on-hex-with-files "parsed.sexp" "elab.sexp" "trivial.hex")

;; ====================================================================
;; 1. S-expression transformation helpers
;; ====================================================================

(define (sexp-transform sexp pred transform)
  (cond
    ((not (pair? sexp)) sexp)
    ((pred sexp) (transform sexp))
    (else (map (lambda (x) (sexp-transform x pred transform)) sexp))))

;; ====================================================================
;; 2. Inject hex loading into the CHP body
;; ====================================================================
;; The elaborated flat-design uses channel-based I/O:
;;   LoadAddr!pc; LoadData?instr;
;;   Result!value;
;; We replace these with array-access and syscall-output pseudo-stmts
;; so the interpreter can execute without real channels.

(define (inject-hex-load design hex-path)
  ;; Find the process node
  (let ((process (find (lambda (x) (and (pair? x) (eq? (car x) 'process)))
                       (cdr design))))
    (if (not process) (error "inject-hex-load: no process in flat-design"))
    (let* ((chp (find-tagged-child process 'chp))
           (raw-body (cadr chp))
           (body (if (and (pair? raw-body) (eq? (car raw-body) 'chp-block))
                     (cadr raw-body) raw-body))
           (stmts (cdr body)))
      ;; Insert imem var-decl + hex load after existing var-decls
      (let split-loop ((rest stmts) (decls '()))
        (if (or (null? rest)
                (not (and (pair? (car rest)) (eq? (car (car rest)) 'var-decl))))
            (let ((new-seq (cons 'seq (append (reverse decls)
                                 (list '(var-decl "imem" (array-type
                                          (subrange-type (int-lit 0) (int-lit 4095))
                                          (bits-type (int-lit 32)))))
                                 (list (list 'foreign-call "read_hex_file"
                                             (list 'string-lit hex-path)
                                             (list 'ident "imem")))
                                 rest))))
              (if (and (pair? raw-body) (eq? (car raw-body) 'chp-block))
                  (set-car! (cdr raw-body) new-seq)
                  (set-car! (cdr chp) new-seq)))
            (split-loop (cdr rest) (cons (car rest) decls))))))
  ;; Replace (send LoadAddr ...) with skip
  (set! design
    (sexp-transform design
      (lambda (s)
        (and (pair? s) (eq? (car s) 'send)
             (pair? (cadr s)) (eq? (car (cadr s)) 'ident)
             (string=? (cadr (cadr s)) "LoadAddr")))
      (lambda (s) '(skip))))
  ;; Replace (recv LoadData ...) with: instr := imem[pc >> 2]
  (set! design
    (sexp-transform design
      (lambda (s)
        (and (pair? s) (eq? (car s) 'recv)
             (pair? (cadr s)) (eq? (car (cadr s)) 'ident)
             (string=? (cadr (cadr s)) "LoadData")))
      (lambda (s)
        (list 'assign (list 'ident "instr")
              (list 'array-access (list 'ident "imem")
                    (list 'rshift (list 'ident "pc") (list 'int-lit 2)))))))
  ;; Replace (send Result ...) with syscall-output
  (set! design
    (sexp-transform design
      (lambda (s)
        (and (pair? s) (eq? (car s) 'send)
             (pair? (cadr s)) (eq? (car (cadr s)) 'ident)
             (string=? (cadr (cadr s)) "Result")))
      (lambda (s) (list 'syscall-output (caddr s)))))
  ;; Replace (call "readHexInts" ...) with 0
  (set! design
    (sexp-transform design
      (lambda (s)
        (and (pair? s) (eq? (car s) 'call)
             (pair? (cdr s)) (string? (cadr s))
             (string=? (cadr s) "readHexInts")))
      (lambda (s) '(int-lit 0))))
  design)

;; Inject syscall handler: replace (assign exc_code 8) with (syscall)
(define (inject-syscall-handler design)
  (sexp-transform design
    (lambda (s)
      (and (pair? s) (eq? (car s) 'assign)
           (pair? (cdr s)) (pair? (cadr s))
           (eq? (car (cadr s)) 'ident)
           (string=? (cadr (cadr s)) "exc_code")
           (pair? (cddr s)) (pair? (caddr s))
           (eq? (car (caddr s)) 'int-lit)
           (= (cadr (caddr s)) 8)))
    (lambda (s) '(syscall))))

;; ====================================================================
;; 3. Main entry point
;; ====================================================================

(define (run-mips-on-hex-with-files parsed-file elab-file hex-path)
  (display "=== MiniMIPS End-to-End Test ===") (newline)

  ;; Load elaborated flat-design (self-contained: has const/type/proc-defs
  ;; including qualified names like MipsExecute.decode_and_execute)
  (display (string-append "Reading elaborated S-expression: " elab-file))
  (newline)
  (let ((design (call-with-input-file elab-file (lambda (p) (read p)))))

    ;; Inject hex file loading + channel simulation
    (set! design (inject-hex-load design hex-path))
    (display "Injected hex file loading") (newline)

    ;; Inject syscall handler
    (set! design (inject-syscall-handler design))
    (display "Injected syscall handler") (newline)

    ;; Run the interpreter (run-single-process calls register-flat-design-defs!)
    (display "--- Running interpreter ---") (newline)
    (run-single-process design
                        (list (cons "RESET" (list 1)))
                        10000000)))

(display "run-mips.scm loaded.") (newline)
(display "  (run-mips-on-hex-with-files \"parsed.sexp\" \"elab.sexp\" \"trivial.hex\")")
(newline)
