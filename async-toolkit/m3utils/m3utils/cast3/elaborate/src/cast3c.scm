;; cast3c.scm — CHP-3 to Modula-3 compiler driver
;;
;; Phase A2: Load a CHP-3 flat-design S-expression and compile it
;; through cspc's 9-pass pipeline to generate Modula-3 code.
;;
;; Usage (from mscheme):
;;   (load "cast3c.scm")
;;   (cast3c-compile! "Buffer")   ;; compile the buffer process
;;
;; Or from the command line:
;;   mscheme -e '(load "cast3c.scm") (cast3c-compile! "Buffer")'
;;
;; April 15, 2026 — Agent D

;; ===================================================================
;; 1. Load dependencies
;; ===================================================================

;; Load the adapter (CHP-3 → cspc format converter)
(load "cast3c-adapter.scm")

;; Load cspc's compilation infrastructure.
;; cspc.scm loads all 40+ .scm files (passes, codegen, etc.)
;; We load it via setup.scm which sets up the load path.
(define *m3utils* (Env.Get "M3UTILS"))
(define *cspc-path* (string-append *m3utils* "/csp/src"))

;; Add cspc source directory to load path
(set! **scheme-load-path**
      (cons *cspc-path* **scheme-load-path**))

;; Load cspc core (this loads passes.scm, codegen-m3.scm, etc.)
(load (string-append *cspc-path* "/cspc.scm"))

(display "cast3c: cspc infrastructure loaded.")
(newline)


;; ===================================================================
;; 2. Build cspc global state from a CHP-3 flat-design process
;; ===================================================================

;; Initialize all cspc global variables to safe defaults for a CHP-3
;; process.  This replaces loaddata0!/loaddata1!/switch-proc!.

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


;; Build a cspc-compatible cellinfo from CHP-3 port declarations.
;;
;; cspc cellinfo format:
;;   (cellinfo "type.name" "type.name" ()
;;     ((port-definition Name dir channel-type) ...))
;;
;; CHP-3 ports are in the flat-design:
;;   (port "Name" direction type)

(define (cast3c-build-cellinfo proc-name ports)
  (let ((port-defs
         (map (lambda (port)
                (let* ((name (string->symbol (cadr port)))
                       (dir  (case (caddr port)
                               ((-) 'in)
                               ((+) 'out)
                               ((+-) 'inout)
                               (else 'in)))
                       (ty   (cadddr port))
                       ;; Convert CHP-3 type to cspc channel type
                       ;; For nat[N]/bits[N], use (channel standard.channel.bd(N) ...)
                       (width (type-bit-width ty))
                       (chan-type
                        (list 'channel
                              (string->symbol
                               (string-append "standard.channel.bd("
                                              (number->string width) ")"))
                              1
                              (expt 2 width)
                              'f
                              (list (list 'port-definition 'D
                                          (if (eq? dir 'in) 'out 'in)
                                          (list 'node #t width))))))
                  (list 'port-definition name dir chan-type)))
              ports)))
    (list 'cellinfo proc-name proc-name '() port-defs)))

;; Extract bit-width from a CHP-3 type expression (best effort).
(define (type-bit-width ty)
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
    (else 32)))


;; ===================================================================
;; 3. Extract a process from a cast3-file S-expression
;; ===================================================================

;; Given a parsed (cast3-file ...) from cast3fe, extract:
;;   - The process name
;;   - The port list
;;   - The CHP body (as a CHP-3 S-expression)
;; Then convert the body to cspc format via the adapter.

(define (cast3c-extract-process sexp)
  ;; Find module name
  (define mod-name #f)
  (define ports '())
  (define chp-body #f)

  (define (walk node)
    (cond
      ((not (pair? node)) #f)
      ((eq? (car node) 'module)
       (set! mod-name (cadr node)))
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

  ;; Step 1: Extract process info
  (let* ((info (cast3c-extract-process sexp))
         (proc-name (car info))
         (ports (cadr info))
         (chp-body (caddr info)))

    (display (string-append "cast3c: compiling process " proc-name))
    (newline)

    ;; Step 2: Initialize cspc globals
    (cast3c-init-globals! proc-name)

    ;; Step 3: Build cellinfo
    (set! *cellinfo* (cast3c-build-cellinfo proc-name ports))

    ;; Step 4: Convert CHP body to cspc format
    (let ((cspc-body (convert-stmt chp-body)))
      (display "cast3c: adapter conversion complete")
      (newline)

      ;; Step 5: Set up the program text (cspc's text0)
      ;; Wrap port declarations + body, same as switch-proc!
      (let* ((port-vars
              (map (lambda (port)
                     (list 'var (list (convert-port port))))
                   ports))
             (full-body
              (if (null? port-vars)
                  cspc-body
                  (cons 'sequence (append port-vars (list cspc-body))))))

        ;; Simplify and set as *the-text*
        (set! *the-text* (simplify-stmt full-body))
        (set! text0 *the-text*)

        (display "cast3c: text0 set, ready to compile")
        (newline)

        ;; Step 6: Run the 9-pass pipeline
        (display "cast3c: running compile!...")
        (newline)
        (compile!)

        (display "cast3c: compile! complete — 9 passes done")
        (newline)

        ;; Step 7: Generate M3 code
        (display "cast3c: running do-m3!...")
        (newline)
        (do-m3!)

        (display (string-append "cast3c: M3 code generated for " proc-name))
        (newline)
        'ok))))


;; Convenience: compile a .cast3 file
(define (cast3c-compile-file! filename)
  (let* ((parser-output
          (call-with-input-file filename
            (lambda (port)
              (read port))))
         ;; Actually: we need to run cast3fe externally and read its output.
         ;; For now, assume the file contains the S-expression directly.
         )
    (cast3c-compile-sexp! parser-output)))


;; Convenience: compile by name (looks for the .scm parse output)
(define (cast3c-compile! proc-name)
  (let ((filename (string-append proc-name ".sexp")))
    (display (string-append "cast3c: reading " filename))
    (newline)
    (let ((sexp (call-with-input-file filename read)))
      (cast3c-compile-sexp! sexp))))


(display "cast3c.scm loaded — CHP-3 compiler driver ready.")
(newline)
(display "  Usage: (cast3c-compile-sexp! <parsed-sexp>)")
(newline)
