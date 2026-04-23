;;; interp-mips.scm — MiniMIPS extensions for the CHP-3 interpreter
;;;
;;; Loaded AFTER interp.scm. Adds:
;;;   - Sparse arrays (mutable, alist-backed)
;;;   - Hex file reader
;;;   - Func-def extraction from parsed S-expressions
;;;   - Tag aliases (bit-and → band, etc.)
;;;   - Array element assignment
;;;   - MIPS pseudo-syscalls
;;;   - End-to-end MIPS test runner

;; ====================================================================
;; 1. Sparse arrays
;; ====================================================================

;; Vector-backed arrays: O(1) access instead of O(n) alist scan.
;; Representation: (vec-array default-value vector)
;; Falls back to sparse alist for arrays larger than *vec-array-max-size*.
(define *vec-array-max-size* 70000)  ;; covers mem[0..65535]

(define (make-sparse-array default)
  ;; Default: create a vector-backed array.  Size is determined lazily
  ;; on first set or by explicit make-sparse-array-sized.
  (list 'sparse-array default '()))

(define (make-vec-array size default)
  (list 'vec-array default (make-vector size default)))

(define (sparse-array? v)
  (and (pair? v)
       (or (eq? (car v) 'sparse-array)
           (eq? (car v) 'vec-array))))

(define (vec-array? v)
  (and (pair? v) (eq? (car v) 'vec-array)))

(define (sparse-array-ref arr idx)
  (if (vec-array? arr)
      (let ((vec (caddr arr)))
        (if (< idx (vector-length vec))
            (vector-ref vec idx)
            (cadr arr)))  ;; out of bounds → default
      ;; alist fallback
      (let loop ((entries (caddr arr)))
        (if (null? entries) (cadr arr)
            (if (= (caar entries) idx) (cdar entries)
                (loop (cdr entries)))))))

(define (sparse-array-set! arr idx val)
  (if (vec-array? arr)
      (let ((vec (caddr arr)))
        (if (< idx (vector-length vec))
            (vector-set! vec idx val)
            ;; grow: ignore for now (shouldn't happen for fixed MIPS arrays)
            #f))
      ;; alist fallback
      (let loop ((entries (caddr arr)))
        (if (null? entries)
            (set-car! (cddr arr) (cons (cons idx val) (caddr arr)))
            (if (= (caar entries) idx)
                (set-cdr! (car entries) val)
                (loop (cdr entries)))))))

(define (sparse-array-load-list! arr lst)
  (let loop ((i 0) (rest lst))
    (if (null? rest) i
        (begin (sparse-array-set! arr i (car rest))
               (loop (+ i 1) (cdr rest))))))

;; ====================================================================
;; 2. Hex file reader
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

(define (read-line-from port)
  (let loop ((acc '()))
    (let ((c (read-char port)))
      (cond
        ((eof-object? c)
         (if (null? acc) #f (list->string (reverse acc))))
        ((or (char=? c (integer->char 10)) (char=? c (integer->char 13)))
         (list->string (reverse acc)))
        (else (loop (cons c acc)))))))

(define (hex-string->number s)
  (let loop ((chars (string->list s)) (acc 0))
    (if (null? chars) acc
        (let ((d (hex-digit-value (car chars))))
          (if d (loop (cdr chars) (+ (* acc 16) d))
              acc)))))

(define (skip-ws-chars chars)
  (cond
    ((null? chars) '())
    ((or (char=? (car chars) #\space) (char=? (car chars) (integer->char 9)))
     (skip-ws-chars (cdr chars)))
    (else chars)))

(define (string-trim-ws-mips s)
  (list->string (reverse (skip-ws-chars (reverse (skip-ws-chars (string->list s)))))))

(define (read-hex-file filename)
  (let ((result '()))
    (call-with-input-file filename
      (lambda (port)
        (let loop ()
          (let ((line (read-line-from port)))
            (if (not line) (reverse result)
                (let ((trimmed (string-trim-ws-mips line)))
                  (cond
                    ((= (string-length trimmed) 0) (loop))
                    ((and (>= (string-length trimmed) 2)
                          (char=? (string-ref trimmed 0) #\/)
                          (char=? (string-ref trimmed 1) #\/))
                     (loop))
                    (else
                     (set! result (cons (hex-string->number trimmed) result))
                     (loop)))))))))))

(define (read-hex-file-into! filename arr)
  (let ((words (read-hex-file filename)))
    (sparse-array-load-list! arr words)))

;; ====================================================================
;; 3. Func-def extraction from parsed S-expression
;; ====================================================================

(define (register-func-defs-from-parsed! sexp)
  (cond
    ((not (pair? sexp)) '())
    ((eq? (car sexp) 'func-def)
     (let* ((name (cadr sexp))
            (formals-node (caddr sexp))
            (params (if (and (pair? formals-node) (eq? (car formals-node) 'formals))
                        (cdr formals-node) '()))
            (body (last-elem (cdr sexp))))
       (proc-table-add! name params body)))
    (else
     (for-each (lambda (child)
                 (if (pair? child) (register-func-defs-from-parsed! child)))
               sexp))))

;; ====================================================================
;; 4. Monkey-patch eval-expr to handle parser tags
;; ====================================================================

;; Global constants extracted from parsed output (set by run-mips.scm)
(define *mips-constants* '())

;; Save the original eval-expr
(define *original-eval-expr* eval-expr)

;; Extended eval-expr that handles parser-emitted tags
(define (eval-expr expr env channels)
  (cond
    ;; Non-pair: delegate
    ((not (pair? expr)) (*original-eval-expr* expr env channels))

    ;; Identifier lookup: try env first, then fall back to *mips-constants*
    ((eq? (car expr) 'ident)
     (let ((name (cadr expr)))
       (let ((pair (assoc name env)))
         (if pair
             (let ((v (cdr pair)))
               (if (ref-cell? v) (ref-cell-read v) v))
             ;; Not in env — try constants
             (let ((cpair (assoc name *mips-constants*)))
               (if cpair (cdr cpair)
                   (error (string-append "Undefined variable: " name))))))))

    ;; Field access: try qualified constant (Module.CONST) before record access
    ((eq? (car expr) 'field-access)
     (let ((base-expr (cadr expr))
           (field (caddr expr)))
       ;; If base is (ident "Module"), try Module.field in constants
       (if (and (pair? base-expr) (eq? (car base-expr) 'ident))
           (let* ((mod-name (cadr base-expr))
                  (qualified (string-append mod-name "." field))
                  ;; Try qualified name in constants
                  (cpair (assoc qualified *mips-constants*)))
             (if cpair (cdr cpair)
                 ;; Try unqualified field name in constants
                 (let ((fpair (assoc field *mips-constants*)))
                   (if fpair (cdr fpair)
                       ;; Fall through to record field access
                       (*original-eval-expr* expr env channels)))))
           ;; Base is not a simple ident — delegate to record field access
           (*original-eval-expr* expr env channels))))

    ;; Tag aliases from parser/elaborator
    ((eq? (car expr) 'bit-and)
     (bitwise-and (eval-expr (cadr expr) env channels)
                  (eval-expr (caddr expr) env channels)))
    ((eq? (car expr) 'bit-or)
     (bitwise-ior (eval-expr (cadr expr) env channels)
                  (eval-expr (caddr expr) env channels)))
    ((eq? (car expr) 'bit-xor)
     (bitwise-xor (eval-expr (cadr expr) env channels)
                  (eval-expr (caddr expr) env channels)))

    ;; bool-lit with symbol true/false (from parser/elaborator)
    ((eq? (car expr) 'bool-lit)
     (let ((v (cadr expr)))
       (cond
         ((eq? v #t) 1) ((eq? v #f) 0)
         ((eq? v 'true) 1) ((eq? v 'false) 0)
         (else (if v 1 0)))))

    ;; Array access with sparse-array support
    ((eq? (car expr) 'array-access)
     (let ((arr (eval-expr (cadr expr) env channels))
           (idx (eval-expr (caddr expr) env channels)))
       (cond
         ((sparse-array? arr) (sparse-array-ref arr idx))
         ((and (pair? arr) (list? arr))
          (if (< idx (length arr))
              (list-ref arr idx)
              (error (string-append "Array index out of bounds: "
                                    (number->string idx)))))
         (else (error "Array access on non-array value")))))

    ;; Default: delegate to original
    (else (*original-eval-expr* expr env channels))))

;; ====================================================================
;; 5. Monkey-patch interp-stmt for array assign, syscall, foreign-call
;; ====================================================================

(define *original-interp-stmt* interp-stmt)

(define (interp-stmt stmt env channels trace)
  (cond
    ((not (pair? stmt)) (*original-interp-stmt* stmt env channels trace))

    ;; Array element assignment: (assign (array-access ...) rhs)
    ((and (eq? (car stmt) 'assign)
          (pair? (cadr stmt))
          (eq? (car (cadr stmt)) 'array-access))
     (let* ((lhs (cadr stmt))
            (rhs (caddr stmt))
            (val (eval-expr rhs env channels))
            (base (cadr lhs))
            (idx-expr (caddr lhs))
            (idx (eval-expr idx-expr env channels))
            (arr-name (if (and (pair? base) (eq? (car base) 'ident))
                          (cadr base)
                          (error "Complex array base in assignment")))
            (arr (env-lookup env arr-name)))
       (cond
         ((sparse-array? arr) (sparse-array-set! arr idx val))
         ((and (pair? arr) (list? arr)) (list-set! arr idx val))
         (else (error (string-append "Assignment to non-array: " arr-name))))
       (list 'done env trace)))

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
    ;; From the channel-based design: Result!value is transformed to this.
    ((eq? (car stmt) 'syscall-output)
     (let* ((val (eval-expr (cadr stmt) env channels)))
       ;; Check for halt sentinel (0xDEADBEEF)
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
                 (arr-name (if (and (pair? arr-ident) (eq? (car arr-ident) 'ident))
                               (cadr arr-ident)
                               (error "read_hex_file: array arg must be ident")))
                 (arr (env-lookup env arr-name))
                 (n (read-hex-file-into! filename arr)))
            (display (string-append "Loaded " (number->string n)
                                    " words from " filename "")) (newline)
            (list 'done env trace)))
         (else
          (error (string-append "Unknown foreign procedure: " pname))))))

    ;; var-decl with array-type → vector-backed array (O(1) access)
    ;; New format: (array-type index-type elem-type)
    ;; where index-type is (subrange-type lo hi) or (nat-type lo hi)
    ((and (eq? (car stmt) 'var-decl)
          (pair? (caddr stmt))
          (eq? (car (caddr stmt)) 'array-type))
     (let* ((name (cadr stmt))
            (ty (caddr stmt))
            (idx-type (cadr ty))
            ;; Extract lo/hi from index type
            (lo (if (and (pair? idx-type)
                         (memq (car idx-type) '(subrange-type nat-type)))
                    (cadr idx-type) 0))
            (hi (if (and (pair? idx-type)
                         (memq (car idx-type) '(subrange-type nat-type)))
                    (caddr idx-type) 0))
            (size (if (and (number? lo) (number? hi))
                      (+ (- hi lo) 1) 0))
            (init (if (and (> size 0) (<= size *vec-array-max-size*))
                      (make-vec-array size 0)
                      (make-sparse-array 0))))
       (list 'done (env-set env name init) trace)))

    ;; Default: delegate to original
    (else (*original-interp-stmt* stmt env channels trace))))

;; ====================================================================
;; 6. Monkey-patch type-default for array-type
;; ====================================================================

(define *original-type-default* type-default)

(define (type-default ty)
  (cond
    ((and (pair? ty) (eq? (car ty) 'array-type))
     (let* ((lo (cadr ty))
            (hi (caddr ty))
            (size (if (and (number? lo) (number? hi))
                      (+ (- hi lo) 1) 0))
            (elem-default (*original-type-default* (cadddr ty))))
       (if (and (> size 0) (<= size *vec-array-max-size*))
           (make-vec-array size elem-default)
           (make-sparse-array elem-default))))
    (else (*original-type-default* ty))))

;; ====================================================================
;; 7. Monkey-patch interp-sel-det to treat (guard (bool-lit true) ...)
;;    as an else-guard (only fires if no other guard is true)
;; ====================================================================

(define *original-interp-sel-det* interp-sel-det)

(define (is-else-guard? g)
  ;; Check if guard is (guard (bool-lit true) ...) or (else-guard ...)
  (or (eq? (car g) 'else-guard)
      (and (eq? (car g) 'guard)
           (pair? (cdr g))
           (pair? (cadr g))
           (eq? (car (cadr g)) 'bool-lit)
           (let ((v (cadr (cadr g))))
             (or (eq? v #t) (eq? v 'true))))))

(define (interp-sel-det guards env channels trace)
  ;; Separate else-guards (including (guard (bool-lit true) ...)) from regular guards
  (let* ((regular (filter (lambda (g) (not (is-else-guard? g))) guards))
         (else-g (find is-else-guard? guards)))
    ;; Evaluate ALL regular guards
    (let eval-all ((gs regular) (idx 0) (true-list '()))
      (if (null? gs)
          ;; All guards evaluated — check count
          (let ((n-true (length true-list)))
            (cond
              ((= n-true 0)
               ;; No guard true — try else, or sel-none
               (if else-g
                   (let* ((marker (env-scope-marker env))
                          (body (if (eq? (car else-g) 'else-guard)
                                    (cdr else-g) (cddr else-g)))
                          (result (interp-seq body env channels trace)))
                     (if (eq? (car result) 'done)
                         (list 'sel-done (env-pop-to-marker (cadr result) marker)
                               (caddr result))
                         result))
                   (list 'sel-none env trace)))
              ((= n-true 1)
               ;; Exactly 1 true — execute in new scope
               (let* ((entry (car true-list))
                      (g (cadr entry))
                      (marker (env-scope-marker env))
                      (result (interp-seq (cddr g) env channels trace)))
                 (cond
                   ((eq? (car result) 'done)
                    (list 'sel-done (env-pop-to-marker (cadr result) marker)
                          (caddr result)))
                   (else result))))
              (else
               ;; >1 true — PROGRAMMING ERROR
               (let ((msg (string-append
                           "Deterministic selection error: "
                           (number->string n-true)
                           " guards simultaneously true (guards #"
                           (apply string-append
                                  (map (lambda (entry)
                                         (string-append
                                          (number->string (car entry)) " "))
                                       (reverse true-list)))
                           "— must be mutually exclusive)")))
                 (list 'error msg)))))
          ;; Evaluate next guard
          (let* ((g (car gs))
                 (guard-expr (cadr g))
                 (guard-val (eval-expr guard-expr env channels))
                 (new-true (if (not (= guard-val 0))
                               (cons (list idx g) true-list)
                               true-list)))
            (eval-all (cdr gs) (+ idx 1) new-true))))))

;; Also patch interp-sel-nd to treat (guard (bool-lit true) ...) like else-guard
(define *original-interp-sel-nd* interp-sel-nd)

(define (interp-sel-nd guards env channels trace)
  (let loop ((gs guards))
    (if (null? gs)
        (list 'sel-none env trace)
        (let* ((g (car gs)))
          (cond
            ((is-else-guard? g)
             (let* ((marker (env-scope-marker env))
                    (body (if (eq? (car g) 'else-guard) (cdr g) (cddr g)))
                    (result (interp-seq body env channels trace)))
               (if (eq? (car result) 'done)
                   (list 'sel-done (env-pop-to-marker (cadr result) marker)
                         (caddr result))
                   result)))
            (else
             (let* ((guard-expr (cadr g))
                    (guard-val (eval-expr guard-expr env channels)))
               (if (not (= guard-val 0))
                   (let* ((marker (env-scope-marker env))
                          (result (interp-seq (cddr g) env channels trace)))
                     (cond
                       ((eq? (car result) 'done)
                        (list 'sel-done (env-pop-to-marker (cadr result) marker)
                              (caddr result)))
                       (else result)))
                   (loop (cdr gs))))))))))

(display "interp-mips.scm loaded (sparse arrays, hex reader, syscalls, tag aliases).") (newline)
