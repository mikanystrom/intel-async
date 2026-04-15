;; cast3c-procedures.scm — Compile CHP-3 procedures to M3 PROCEDURE declarations
;;
;; CHP-3 procedures are stack-based, may recurse, and CANNOT access ports.
;; They compile to ordinary M3 PROCEDURE declarations in the module body.
;; This is genuinely new — cspc inlines everything and has no procedures.
;;
;; Procedure calls in the process body compile to M3 procedure calls:
;;   (call "gcd" (id a) (id b))  →  frame.result := Gcd(frame.a, frame.b);
;;
;; Parameter modes:
;;   -  (input/READONLY) → M3 VALUE parameter (copy-in)
;;   +  (output)         → M3 VAR parameter (copy-out)
;;   +- (inout/VAR)      → M3 VAR parameter (copy-in/copy-out)
;;
;; April 15, 2026 — Agent D

;; ===================================================================
;; 1. Extract procedure declarations from a CHP-3 parsed S-expression
;; ===================================================================

;; CHP-3 func-def format:
;;   (func-def "name"
;;     (formals (formal "param1" - type1) (formal "param2" + type2) ...)
;;     return-type
;;     body-stmt)

(define (cast3c-extract-procedures sexp)
  ;; Walk the S-expression and collect all func-def nodes.
  ;; Returns a list of (name formals return-type body) tuples.
  (define procs '())
  (define (walk node)
    (cond
      ((not (pair? node)) #f)
      ((eq? (car node) 'func-def)
       (let* ((name (cadr node))
              (formals-node (caddr node))
              (ret-type (cadddr node))
              (body (if (> (length node) 4) (list-ref node 4) '(skip))))
         (set! procs (cons (list name formals-node ret-type body) procs))))
      (else
       (for-each (lambda (child) (if (pair? child) (walk child)))
                 (cdr node)))))
  (walk sexp)
  (reverse procs))


;; ===================================================================
;; 2. Compile a single procedure to M3 text
;; ===================================================================

;; Generate M3 PROCEDURE declaration.
;;
;; Example:
;;   (func-def "sign_ext"
;;     (formals (formal "x" - nat) (formal "n" - nat))
;;     nat
;;     (seq ...))
;;
;; Emits:
;;   PROCEDURE Sign_ext(x : Word.T; n : Word.T) : Word.T =
;;     VAR mask : Word.T; sign_bit : Word.T;
;;     BEGIN
;;       <body>
;;       RETURN frame.sign_ext
;;     END Sign_ext;

(define (cast3c-compile-procedure proc-info)
  (let* ((name (car proc-info))
         (formals-node (cadr proc-info))
         (ret-type (caddr proc-info))
         (body (cadddr proc-info))
         (m3-name (cast3c-m3-ident name))
         ;; Extract formals
         (formals (if (and (pair? formals-node) (eq? (car formals-node) 'formals))
                      (cdr formals-node)
                      '()))
         ;; Build M3 parameter list
         (m3-params (map cast3c-compile-formal formals))
         ;; Build M3 return type
         (m3-ret (cast3c-m3-type-name ret-type))
         ;; Collect local vars from body
         (local-vars (cast3c-collect-locals body))
         ;; Compile body to M3 statements
         (m3-body (cast3c-compile-proc-body name body)))

    ;; Assemble the PROCEDURE declaration
    (string-append
     "PROCEDURE " m3-name "("
     (cast3c-join-strings m3-params "; ")
     ")"
     (if (not (void-type? ret-type))
         (string-append " : " m3-ret)
         "")
     " =\n"
     ;; VAR declarations for locals
     (if (null? local-vars) ""
         (string-append "  VAR "
                        (cast3c-join-strings
                         (map (lambda (v)
                                (string-append (car v) " : " (cdr v)))
                              local-vars)
                         "; ")
                        ";\n"))
     "  BEGIN\n"
     m3-body
     (if (not (void-type? ret-type))
         (string-append "    RETURN " (cast3c-m3-ident name) "\n")
         "")
     "  END " m3-name ";\n")))


;; Compile a formal parameter to M3.
;; CHP-3: (formal "name" direction type)
;; M3:    "name : Word.T" or "VAR name : Word.T"
(define (cast3c-compile-formal formal)
  (let* ((name (cadr formal))
         (dir  (caddr formal))
         (ty   (cadddr formal))
         (m3-name (cast3c-m3-ident name))
         (m3-type (cast3c-m3-type-name ty))
         (is-var (or (eq? dir '+) (eq? dir '+-))))
    (string-append
     (if is-var "VAR " "")
     m3-name " : " m3-type)))


;; Compile a procedure body to M3 statements.
;; The body is a CHP-3 S-expression (seq, assign, sel, etc.)
;; converted to M3 statement syntax.
(define (cast3c-compile-proc-body func-name stmt)
  (cond
    ((not (pair? stmt)) "    (* skip *)\n")

    ((eq? (car stmt) 'seq)
     (apply string-append
            (map (lambda (s) (cast3c-compile-proc-body func-name s))
                 (cdr stmt))))

    ((eq? (car stmt) 'assign)
     (let* ((lhs (cadr stmt))
            (rhs (caddr stmt))
            (m3-lhs (cast3c-compile-proc-expr lhs))
            (m3-rhs (cast3c-compile-proc-expr rhs)))
       (string-append "    " m3-lhs " := " m3-rhs ";\n")))

    ((eq? (car stmt) 'var-decl)
     ;; Local variable — handled by VAR block above
     "")
    ((eq? (car stmt) 'var-decl-init)
     ;; Local variable with init
     (let* ((name (cadr stmt))
            (val (list-ref stmt 3))
            (m3-name (cast3c-m3-ident name))
            (m3-val (cast3c-compile-proc-expr val)))
       (string-append "    " m3-name " := " m3-val ";\n")))

    ((eq? (car stmt) 'det-sel)
     (cast3c-compile-proc-if (cdr stmt) func-name))
    ((eq? (car stmt) 'sel)
     (cast3c-compile-proc-if (cdr stmt) func-name))

    ((eq? (car stmt) 'loop)
     (let ((body (cast3c-compile-proc-body func-name (cadr stmt))))
       (string-append "    LOOP\n" body "    END;\n")))

    ((eq? (car stmt) 'call)
     (let* ((callee (cadr stmt))
            (args (cddr stmt))
            (m3-args (map cast3c-compile-proc-expr args)))
       (string-append "    "
                      (cast3c-m3-ident callee) "("
                      (cast3c-join-strings m3-args ", ")
                      ");\n")))

    (else (string-append "    (* unhandled: " (symbol->string (car stmt)) " *)\n"))))


;; Compile an if/det-sel as M3 IF-ELSIF chain inside a procedure.
(define (cast3c-compile-proc-if guards func-name)
  (let ((parts
         (map (lambda (g)
                (cond
                  ((and (pair? g) (eq? (car g) 'guard))
                   (let ((cond-expr (cast3c-compile-proc-expr (cadr g)))
                         (body (cast3c-compile-proc-body func-name (caddr g))))
                     (list cond-expr body)))
                  ((and (pair? g) (eq? (car g) 'else-guard))
                   (list #f (cast3c-compile-proc-body func-name (cadr g))))
                  (else (list "#t" ""))))
              guards)))
    (let loop ((ps parts) (first #t) (result ""))
      (if (null? ps) (string-append result "    END;\n")
          (let ((cond-str (caar ps))
                (body-str (cadar ps)))
            (loop (cdr ps) #f
                  (string-append result
                    (cond
                      ((not cond-str)
                       (string-append "    ELSE\n" body-str))
                      (first
                       (string-append "    IF " cond-str " THEN\n" body-str))
                      (else
                       (string-append "    ELSIF " cond-str " THEN\n" body-str))))))))))


;; Compile a procedure-level expression to M3.
(define (cast3c-compile-proc-expr expr)
  (cond
    ((number? expr) (number->string expr))
    ((string? expr) (string-append "\"" expr "\""))
    ((not (pair? expr)) (if (symbol? expr) (symbol->string expr) "0"))

    ((eq? (car expr) 'ident)
     (cast3c-m3-ident (cadr expr)))
    ((eq? (car expr) 'int-lit)
     (number->string (cadr expr)))
    ((eq? (car expr) 'bool-lit)
     (if (cadr expr) "TRUE" "FALSE"))

    ;; Binary ops
    ((eq? (car expr) 'add) (cast3c-m3-binop "+" expr))
    ((eq? (car expr) 'sub) (cast3c-m3-binop "-" expr))
    ((eq? (car expr) 'mul) (cast3c-m3-binop "*" expr))
    ((eq? (car expr) 'eq)  (cast3c-m3-binop "=" expr))
    ((eq? (car expr) 'ne)  (cast3c-m3-binop "#" expr))
    ((eq? (car expr) 'gt)  (cast3c-m3-binop ">" expr))
    ((eq? (car expr) 'lt)  (cast3c-m3-binop "<" expr))
    ((eq? (car expr) 'ge)  (cast3c-m3-binop ">=" expr))
    ((eq? (car expr) 'le)  (cast3c-m3-binop "<=" expr))
    ((eq? (car expr) 'bit-and) (cast3c-m3-word-op "Word.And" expr))
    ((eq? (car expr) 'and) (cast3c-m3-word-op "Word.And" expr))
    ((eq? (car expr) 'bit-or) (cast3c-m3-word-op "Word.Or" expr))
    ((eq? (car expr) 'or)  (cast3c-m3-word-op "Word.Or" expr))
    ((eq? (car expr) 'xor) (cast3c-m3-word-op "Word.Xor" expr))
    ((eq? (car expr) 'lshift) (cast3c-m3-word-op "Word.LeftShift" expr))
    ((eq? (car expr) 'rshift) (cast3c-m3-word-op "Word.RightShift" expr))
    ((eq? (car expr) 'not) (string-append "Word.Not(" (cast3c-compile-proc-expr (cadr expr)) ")"))
    ((eq? (car expr) 'neg) (string-append "(- " (cast3c-compile-proc-expr (cadr expr)) ")"))

    ;; Bit-range
    ((eq? (car expr) 'bit-range)
     (let ((base (cast3c-compile-proc-expr (cadr expr)))
           (hi (cast3c-compile-proc-expr (caddr expr)))
           (lo (cast3c-compile-proc-expr (cadddr expr))))
       (string-append "Word.And(Word.RightShift(" base ", " lo "), "
                      "Word.RightShift(16_FFFFFFFF, 32 - (" hi " - " lo " + 1)))")))

    ;; Function call
    ((eq? (car expr) 'call)
     (let* ((callee (cadr expr))
            (args (cddr expr))
            (m3-args (map cast3c-compile-proc-expr args)))
       (string-append (cast3c-m3-ident callee) "("
                      (cast3c-join-strings m3-args ", ") ")")))

    ;; Field access
    ((eq? (car expr) 'field-access)
     (string-append (cast3c-compile-proc-expr (cadr expr))
                    "." (cast3c-m3-ident (caddr expr))))

    ;; Array access
    ((eq? (car expr) 'array-access)
     (string-append (cast3c-compile-proc-expr (cadr expr))
                    "[" (cast3c-compile-proc-expr (caddr expr)) "]"))

    (else (string-append "(* expr: " (if (pair? expr) (symbol->string (car expr)) "?") " *)"))))


;; Helpers
(define (cast3c-m3-binop op expr)
  (string-append "(" (cast3c-compile-proc-expr (cadr expr))
                 " " op " "
                 (cast3c-compile-proc-expr (caddr expr)) ")"))

(define (cast3c-m3-word-op fn expr)
  (string-append fn "(" (cast3c-compile-proc-expr (cadr expr))
                 ", " (cast3c-compile-proc-expr (caddr expr)) ")"))

(define (cast3c-m3-ident name)
  (if (string? name) name (symbol->string name)))

(define (cast3c-m3-type-name ty)
  (cond
    ((not (pair? ty)) "Word.T")
    ((eq? (car ty) 'nat-sugar-type) "Word.T")
    ((eq? (car ty) 'bits-type) "Word.T")
    ((eq? (car ty) 'nat-unbounded) "Word.T")
    ((eq? (car ty) 'int-unbounded) "INTEGER")
    ((eq? (car ty) 'bool-type) "BOOLEAN")
    (else "Word.T")))

(define (void-type? ty)
  (or (null? ty)
      (and (pair? ty) (eq? (car ty) 'void))))

(define (cast3c-join-strings strs sep)
  (if (null? strs) ""
      (let loop ((rest (cdr strs)) (result (car strs)))
        (if (null? rest) result
            (loop (cdr rest) (string-append result sep (car rest)))))))

;; Collect local variable declarations from a procedure body.
;; Returns list of (m3-name . m3-type).
(define (cast3c-collect-locals stmt)
  (cond
    ((not (pair? stmt)) '())
    ((eq? (car stmt) 'var-decl)
     (list (cons (cast3c-m3-ident (cadr stmt))
                 (cast3c-m3-type-name (caddr stmt)))))
    ((eq? (car stmt) 'var-decl-init)
     (list (cons (cast3c-m3-ident (cadr stmt))
                 (cast3c-m3-type-name (caddr stmt)))))
    ((eq? (car stmt) 'seq)
     (apply append (map cast3c-collect-locals (cdr stmt))))
    (else '())))


;; ===================================================================
;; 3. Register procedures in cspc's function table
;; ===================================================================

;; CHP-3 procedures compile to M3 PROCEDURE declarations (not inlined).
;; But we still need cspc's function table populated so that calls
;; inside the process body are recognized.
;;
;; For each procedure, we add an entry to *the-func-tbl* with the
;; procedure's signature.  When cspc's inliner sees (apply (id name) ...),
;; it checks *the-func-tbl*.  For CHP-3 procedures (not tasks), we
;; DON'T inline — we leave the call as-is and compile it to an M3
;; procedure call.

(define (cast3c-register-procedures! procs)
  ;; procs: list of (name formals ret-type body) from extract-procedures
  (for-each
   (lambda (proc)
     (let* ((name (car proc))
            (formals-node (cadr proc))
            (formals (if (and (pair? formals-node) (eq? (car formals-node) 'formals))
                         (cdr formals-node)
                         '()))
            ;; Build cspc function entry format:
            ;; (function name ((param-list)) ret-type body)
            (cspc-params
             (map (lambda (f)
                    (list (list 'decl (list 'id (string->symbol (cadr f)))
                                (cast3c-convert-type (cadddr f))
                                (case (caddr f)
                                  ((-) 'in) ((+) 'out) ((+-) 'inout)
                                  (else 'in))
                                '())))
                  formals))
            (cspc-ret (cast3c-convert-type (caddr proc)))
            (cspc-body (cast3c-convert-stmt (cadddr proc)))
            ;; Mark as non-inlinable (CHP-3 procedure, not task)
            (func-entry (list 'function (string->symbol name)
                              cspc-params cspc-ret cspc-body)))
       ;; Add to function table
       ;; (We use a simple alist for now; cspc uses a hash table)
       (set! *the-funcs* (cons func-entry *the-funcs*))))
   procs)
  'ok)


(display "cast3c-procedures.scm loaded.")
(newline)
