;;; mips-interp.scm — MiniMIPS-specific interpreter extensions
;;;
;;; Loaded AFTER interp.scm.  Provides:
;;;   - Hex file reader (for loading program.hex)
;;;   - MIPS pseudo-syscalls (print_int, print_string, exit, print_char)
;;;   - Channel-simulated syscall output
;;;   - foreign-call handler (read_hex_file)
;;;   - MIPS constants lookup
;;;
;;; This file contains ONLY MiniMIPS-specific functionality.
;;; General CHP-3 interpreter features (sparse arrays, tag aliases,
;;; array assignment, etc.) belong in interp.scm.

;; ====================================================================
;; 1. Hex file reader
;; ====================================================================

(define (hex-digit-value c)
  (cond
    ((and (char>=? c #\0) (char<=? c #\9))
     (- (char->integer c) (char->integer #\0)))
    ((and (char>=? c #\a) (char<=? c #\f))
     (+ 10 (- (char->integer c) (char->integer #\a))))
    ((and (char>=? c #\A) (char<=? c #\F))
     (+ 10 (- (char->integer c) (char->integer #\A))))
    (else #f)))

(define (mips-read-line-from port)
  (let loop ((acc '()))
    (let ((c (read-char port)))
      (cond
        ((eof-object? c)
         (if (null? acc) #f (list->string (reverse acc))))
        ((or (char=? c (integer->char 10)) (char=? c (integer->char 13)))
         (list->string (reverse acc)))
        (else (loop (cons c acc)))))))

(define (mips-hex-string->number s)
  (let loop ((chars (string->list s)) (acc 0))
    (if (null? chars) acc
        (let ((d (hex-digit-value (car chars))))
          (if d (loop (cdr chars) (+ (* acc 16) d))
              acc)))))

(define (mips-skip-ws-chars chars)
  (cond
    ((null? chars) '())
    ((or (char=? (car chars) #\space) (char=? (car chars) (integer->char 9)))
     (mips-skip-ws-chars (cdr chars)))
    (else chars)))

(define (mips-string-trim s)
  (list->string (reverse (mips-skip-ws-chars (reverse (mips-skip-ws-chars (string->list s)))))))

(define (mips-read-hex-file filename)
  (let ((result '()))
    (call-with-input-file filename
      (lambda (port)
        (let loop ()
          (let ((line (mips-read-line-from port)))
            (if (not line) (reverse result)
                (let ((trimmed (mips-string-trim line)))
                  (cond
                    ((= (string-length trimmed) 0) (loop))
                    ((and (>= (string-length trimmed) 2)
                          (char=? (string-ref trimmed 0) #\/)
                          (char=? (string-ref trimmed 1) #\/))
                     (loop))
                    (else
                     (set! result (cons (mips-hex-string->number trimmed) result))
                     (loop)))))))))))

(define (mips-read-hex-file-into! filename arr)
  (let ((words (mips-read-hex-file filename)))
    (sparse-array-load-list! arr words)))

;; ====================================================================
;; 2. MIPS constants (set by the test runner)
;; ====================================================================

(define *mips-constants* '())

;; ====================================================================
;; 3. Monkey-patch eval-expr for MIPS constant lookup
;; ====================================================================

(define *mips-original-eval-expr* eval-expr)

(define (eval-expr expr env channels)
  (cond
    ((not (pair? expr)) (*mips-original-eval-expr* expr env channels))

    ;; Identifier: try env first, then *mips-constants*
    ((memq (car expr) '(ident id))
     (let ((name (let ((n (cadr expr))) (if (symbol? n) (symbol->string n) n))))
       (let ((val (env-lookup-or-not-found env name)))
         (if (not (eq? val *env-not-found*)) val
             ;; Not in env — try MIPS constants
             (let ((cpair (assoc name *mips-constants*)))
               (if cpair (cdr cpair)
                   ;; Fall through to base eval-expr
                   (*mips-original-eval-expr* expr env channels)))))))

    ;; Field access: try qualified constant (Module.CONST)
    ((eq? (car expr) 'field-access)
     (let ((base-expr (cadr expr))
           (field (caddr expr)))
       (if (and (pair? base-expr) (memq (car base-expr) '(ident id)))
           (let* ((mod-name (let ((n (cadr base-expr))) (if (symbol? n) (symbol->string n) n)))
                  (qualified (string-append mod-name "." field))
                  (cpair (assoc qualified *mips-constants*)))
             (if cpair (cdr cpair)
                 (let ((fpair (assoc field *mips-constants*)))
                   (if fpair (cdr fpair)
                       (*mips-original-eval-expr* expr env channels)))))
           (*mips-original-eval-expr* expr env channels))))

    (else (*mips-original-eval-expr* expr env channels))))

;; ====================================================================
;; 4. Monkey-patch interp-stmt for MIPS syscalls and foreign-call
;; ====================================================================

(define *mips-original-interp-stmt* interp-stmt)

(define (interp-stmt stmt env channels trace)
  (cond
    ((not (pair? stmt)) (*mips-original-interp-stmt* stmt env channels trace))

    ;; MIPS pseudo-syscall: (syscall)
    ((eq? (car stmt) 'syscall)
     (let* ((regs (env-lookup env "reg"))
            (v0 (if (sparse-array? regs) (sparse-array-ref regs 2) (list-ref regs 2)))
            (a0 (if (sparse-array? regs) (sparse-array-ref regs 4) (list-ref regs 4))))
       (cond
         ((= v0 1)
          (display a0)
          (list 'done env (append trace (list (list 'syscall 'print_int a0)))))
         ((= v0 4)
          (let ((mem-arr (env-lookup env "mem")))
            (if (sparse-array? mem-arr)
                (let print-loop ((addr a0))
                  (let ((byte (sparse-array-ref mem-arr addr)))
                    (if (= byte 0) '()
                        (begin (display (integer->char byte))
                               (print-loop (+ addr 1))))))
                (display "[print_string]")))
          (list 'done env (append trace (list (list 'syscall 'print_string a0)))))
         ((= v0 10)
          (display "[exit]") (newline)
          (env-update! env "running" 0)
          (list 'done env (append trace (list (list 'syscall 'exit)))))
         ((= v0 11)
          (display (integer->char a0))
          (list 'done env (append trace (list (list 'syscall 'print_char a0)))))
         (else
          (display (string-append "Unknown syscall $v0=" (number->string v0))) (newline)
          (list 'done env trace)))))

    ;; Channel-simulated syscall output: (syscall-output expr)
    ((eq? (car stmt) 'syscall-output)
     (let* ((val (eval-expr (cadr stmt) env channels)))
       (if (= val #xDEADBEEF)
           (begin
             (display "[exit]") (newline)
             (env-update! env "running" 0)
             (list 'done env (append trace (list (list 'syscall 'exit)))))
           (begin
             (display val)
             (list 'done env (append trace (list (list 'syscall-output val))))))))

    ;; Foreign procedure call: (foreign-call "name" args...)
    ((eq? (car stmt) 'foreign-call)
     (let ((pname (cadr stmt))
           (raw-args (cddr stmt)))
       (cond
         ((string=? pname "read_hex_file")
          (let* ((filename (eval-expr (car raw-args) env channels))
                 (arr-ident (cadr raw-args))
                 (arr-name (if (and (pair? arr-ident) (memq (car arr-ident) '(ident id)))
                               (let ((n (cadr arr-ident))) (if (symbol? n) (symbol->string n) n))
                               (error "read_hex_file: array arg must be ident")))
                 (arr (env-lookup env arr-name))
                 (n (mips-read-hex-file-into! filename arr)))
            (display (string-append "Loaded " (number->string n)
                                    " words from " filename "")) (newline)
            (list 'done env trace)))
         (else
          (error (string-append "Unknown foreign procedure: " pname))))))

    (else (*mips-original-interp-stmt* stmt env channels trace))))

(display "mips-interp.scm loaded (hex reader, MIPS syscalls, foreign-call).") (newline)
