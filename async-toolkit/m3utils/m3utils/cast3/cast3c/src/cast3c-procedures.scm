;; cast3c-procedures.scm — CHP-3 procedure compilation to Modula-3
;;
;; Phase C1+C2: Compile chp-proc-def nodes from the elaborated
;; S-expression into standalone Modula-3 PROCEDURE declarations.
;;
;; CHP-3 procedures are pure computation (no channels, no concurrency)
;; and map directly to M3 procedures.  Input formals (-) become VALUE
;; parameters; output (+) and inout (+-) formals become VAR parameters.
;;
;; April 15, 2026 — Agent D

;; ===================================================================
;; 1. Extract procedures from a cast3-file S-expression
;; ===================================================================

;; Walk the S-expression tree and collect all chp-proc-def nodes.
(define (cast3c-extract-procedures sexp)
  (cond
    ((not (pair? sexp)) '())
    ((or (eq? (car sexp) 'chp-proc-def)
         (eq? (car sexp) 'func-def))
     (list sexp))
    (else
     (apply append (map cast3c-extract-procedures (cdr sexp))))))


;; ===================================================================
;; 2. Expression compilation: CHP-3 expr -> M3 text
;; ===================================================================

(define (cast3c-emit-m3-expr expr)
  (cond
    ;; Atoms
    ((not (pair? expr))
     (cond
       ((number? expr) (number->string expr))
       ((string? expr) expr)
       ((symbol? expr) (symbol->string expr))
       ((boolean? expr) (if expr "TRUE" "FALSE"))
       (else "(*unknown*)")))

    ;; Identifiers: check enum constants, then general constants, then
    ;; distinguish procedure names from local variables
    ((eq? (car expr) 'ident)
     (let ((name (cadr expr)))
       (let ((enum-hit (cast3c-lookup-enum-constant name)))
         (if enum-hit
             (number->string (cdr enum-hit))
             (let ((const-hit (assoc name *cast3c-constants*)))
               (if (and const-hit (number? (cdr const-hit)))
                   (number->string (cdr const-hit))
                   ;; Check if this is a known procedure name
                   (if (member name *cast3c-known-proc-names*)
                       (m3-ident (string->symbol name))
                       ;; Regular variable — bare name
                       name)))))))

    ;; Qualified identifiers
    ((eq? (car expr) 'qualified)
     (string-append (cadr expr) "." (caddr expr)))

    ;; Integer literals
    ((eq? (car expr) 'int-lit)
     (number->string (cadr expr)))

    ;; Hex literals
    ((eq? (car expr) 'hex-lit)
     (string-append "16_" (number->string (cadr expr))))

    ;; Boolean literals
    ((eq? (car expr) 'bool-lit)
     (if (cadr expr) "TRUE" "FALSE"))

    ;; Arithmetic: add, sub use Word ops; mul uses *
    ((eq? (car expr) 'add)
     (string-append "Word.Plus("
                    (cast3c-emit-m3-expr (cadr expr)) ", "
                    (cast3c-emit-m3-expr (caddr expr)) ")"))

    ((eq? (car expr) 'sub)
     (string-append "Word.Minus("
                    (cast3c-emit-m3-expr (cadr expr)) ", "
                    (cast3c-emit-m3-expr (caddr expr)) ")"))

    ((eq? (car expr) 'mul)
     (string-append (cast3c-emit-m3-expr (cadr expr))
                    " * "
                    (cast3c-emit-m3-expr (caddr expr))))

    ((eq? (car expr) 'div)
     (string-append (cast3c-emit-m3-expr (cadr expr))
                    " DIV "
                    (cast3c-emit-m3-expr (caddr expr))))

    ((eq? (car expr) 'mod)
     (string-append (cast3c-emit-m3-expr (cadr expr))
                    " MOD "
                    (cast3c-emit-m3-expr (caddr expr))))

    ;; Comparisons
    ((eq? (car expr) 'eq)
     (string-append (cast3c-emit-m3-expr (cadr expr))
                    " = "
                    (cast3c-emit-m3-expr (caddr expr))))

    ((eq? (car expr) 'ne)
     (string-append (cast3c-emit-m3-expr (cadr expr))
                    " # "
                    (cast3c-emit-m3-expr (caddr expr))))

    ((eq? (car expr) 'gt)
     (string-append (cast3c-emit-m3-expr (cadr expr))
                    " > "
                    (cast3c-emit-m3-expr (caddr expr))))

    ((eq? (car expr) 'lt)
     (string-append (cast3c-emit-m3-expr (cadr expr))
                    " < "
                    (cast3c-emit-m3-expr (caddr expr))))

    ((eq? (car expr) 'ge)
     (string-append (cast3c-emit-m3-expr (cadr expr))
                    " >= "
                    (cast3c-emit-m3-expr (caddr expr))))

    ((eq? (car expr) 'le)
     (string-append (cast3c-emit-m3-expr (cadr expr))
                    " <= "
                    (cast3c-emit-m3-expr (caddr expr))))

    ;; Bitwise operators -> Word module
    ((eq? (car expr) 'and)
     (string-append "Word.And("
                    (cast3c-emit-m3-expr (cadr expr)) ", "
                    (cast3c-emit-m3-expr (caddr expr)) ")"))

    ((eq? (car expr) 'or)
     (string-append "Word.Or("
                    (cast3c-emit-m3-expr (cadr expr)) ", "
                    (cast3c-emit-m3-expr (caddr expr)) ")"))

    ((eq? (car expr) 'xor)
     (string-append "Word.Xor("
                    (cast3c-emit-m3-expr (cadr expr)) ", "
                    (cast3c-emit-m3-expr (caddr expr)) ")"))

    ((eq? (car expr) 'bit-and)
     (string-append "Word.And("
                    (cast3c-emit-m3-expr (cadr expr)) ", "
                    (cast3c-emit-m3-expr (caddr expr)) ")"))

    ((eq? (car expr) 'bit-or)
     (string-append "Word.Or("
                    (cast3c-emit-m3-expr (cadr expr)) ", "
                    (cast3c-emit-m3-expr (caddr expr)) ")"))

    ((eq? (car expr) 'bit-xor)
     (string-append "Word.Xor("
                    (cast3c-emit-m3-expr (cadr expr)) ", "
                    (cast3c-emit-m3-expr (caddr expr)) ")"))

    ((eq? (car expr) 'bit-not)
     (string-append "Word.Not(" (cast3c-emit-m3-expr (cadr expr)) ")"))

    ;; Set membership: (set-member value set-expr)
    ;; → Word.And(Word.LeftShift(1, value), set_mask) # 0
    ((eq? (car expr) 'set-member)
     (string-append "Word.And(Word.LeftShift(1, "
                    (cast3c-emit-m3-expr (cadr expr))
                    "), " (cast3c-emit-m3-expr (caddr expr)) ")"))

    ;; Array access: (array-access base idx)
    ((eq? (car expr) 'array-access)
     (string-append (cast3c-emit-m3-expr (cadr expr))
                    "[" (cast3c-emit-m3-expr (caddr expr)) "]"))

    ;; Shift operators
    ((eq? (car expr) 'lshift)
     (string-append "Word.LeftShift("
                    (cast3c-emit-m3-expr (cadr expr)) ", "
                    (cast3c-emit-m3-expr (caddr expr)) ")"))

    ((eq? (car expr) 'rshift)
     (string-append "Word.RightShift("
                    (cast3c-emit-m3-expr (cadr expr)) ", "
                    (cast3c-emit-m3-expr (caddr expr)) ")"))

    ;; Unary operators
    ((eq? (car expr) 'not)
     (string-append "Word.Not(" (cast3c-emit-m3-expr (cadr expr)) ")"))

    ((eq? (car expr) 'neg)
     (string-append "-" (cast3c-emit-m3-expr (cadr expr))))

    ;; Bit-range extraction: (bit-range e hi lo) -> Word.Extract(e, lo, hi-lo+1)
    ((eq? (car expr) 'bit-range)
     (let ((base (cast3c-emit-m3-expr (cadr expr)))
           (hi   (caddr expr))
           (lo   (cadddr expr)))
       ;; If hi and lo are int-lit, compute width statically
       (if (and (pair? hi) (eq? (car hi) 'int-lit)
                (pair? lo) (eq? (car lo) 'int-lit))
           (let ((hi-val (cadr hi))
                 (lo-val (cadr lo)))
             (string-append "Word.Extract("
                            base ", "
                            (number->string lo-val) ", "
                            (number->string (+ (- hi-val lo-val) 1)) ")"))
           ;; Dynamic: emit expression form
           (string-append "Word.Extract("
                          base ", "
                          (cast3c-emit-m3-expr lo) ", "
                          (cast3c-emit-m3-expr hi)
                          " - " (cast3c-emit-m3-expr lo)
                          " + 1)"))))

    ;; Built-in functions
    ((and (eq? (car expr) 'call)
          (member (cadr expr) '("b2i" "ord")))
     ;; b2i(x) and ord(x) → ORD(x) in M3
     ;; But in our integer representation, booleans are already 0/1,
     ;; so b2i is identity. Just emit the argument.
     (cast3c-emit-m3-expr (caddr expr)))

    ;; Function call: (call "name" args...)
    ((eq? (car expr) 'call)
     (let ((name (cadr expr))
           (args (cddr expr)))
       (let ((m3name (m3-ident (string->symbol name))))
         (if (null? args)
             (string-append m3name "()")
             (string-append m3name "("
                            (cast3c-join-strings
                             (map cast3c-emit-m3-expr args) ", ")
                            ")")))))

    ;; If-expression: (if-expr cond then else)
    ;; M3 does not have a ternary operator.  Use a conditional form
    ;; via ORD/boolean arithmetic for simple cases.
    ((eq? (car expr) 'if-expr)
     (string-append "ORD(" (cast3c-emit-m3-expr (cadr expr))
                    ") * (" (cast3c-emit-m3-expr (caddr expr))
                    ") + (1 - ORD(" (cast3c-emit-m3-expr (cadr expr))
                    ")) * (" (cast3c-emit-m3-expr (cadddr expr)) ")"))

    ;; Field access: (field-access base-expr "field-name")
    ;; → Word.Extract(base, offset, width) using the record registry
    ((eq? (car expr) 'field-access)
     (cast3c-emit-field-access-m3 (cadr expr) (caddr expr)))

    ;; Pack: (pack base-expr) — pass through as identity for now;
    ;; the real pack logic is in cast3c-pack-m3 (called from the
    ;; adapter when full record context is available).
    ((eq? (car expr) 'pack)
     (cast3c-emit-m3-expr (cadr expr)))

    ;; Unpack: (unpack base-expr) — identity at expression level;
    ;; the unpack expansion happens at the statement level where
    ;; individual field assignments are generated.
    ((eq? (car expr) 'unpack)
     (cast3c-emit-m3-expr (cadr expr)))

    ;; Built-in functions: b2i (bool to int), ord (ordinal)
    ((and (eq? (car expr) 'call) (equal? (cadr expr) "b2i"))
     ;; b2i(x) → ORD(x) in M3, but our bools are already integers
     (string-append "ORD(" (cast3c-emit-m3-expr (caddr expr)) ")"))
    ((and (eq? (car expr) 'call) (equal? (cadr expr) "ord"))
     (string-append "ORD(" (cast3c-emit-m3-expr (caddr expr)) ")"))

    ;; Qualified call: (call-qualified "Module" "proc" args...)
    ((eq? (car expr) 'call-qualified)
     (let* ((proc-name (caddr expr))
            (args (cdddr expr))
            (m3-args (map cast3c-emit-m3-expr args)))
       (string-append (m3-ident (string->symbol proc-name)) "("
                      (cast3c-join-strings m3-args ", ")
                      ")")))

    ;; Procedure call as expression: (proc-call "name" args...)
    ((eq? (car expr) 'proc-call)
     (let* ((name (cadr expr))
            (args (cddr expr))
            (m3-args (map cast3c-emit-m3-expr args)))
       (string-append name "("
                      (cast3c-join-strings m3-args ", ")
                      ")")))

    ;; Default fallback
    (else
     (string-append "(*?:" (symbol->string (car expr)) "*)"))))


;; ===================================================================
;; 3. Statement compilation: CHP-3 stmt -> M3 text
;; ===================================================================

;; Collect var-decl nodes from the body (for hoisting to top of procedure).
(define (cast3c-collect-var-decls stmt)
  (cond
    ((not (pair? stmt)) '())
    ((or (eq? (car stmt) 'var-decl)
         (eq? (car stmt) 'var-decl-init))
     (list stmt))
    ((memq (car stmt) '(seq sequence chp-block))
     (apply append (map cast3c-collect-var-decls (cdr stmt))))
    ((memq (car stmt) '(det-sel sel simple-if))
     ;; Recurse into guard bodies
     (apply append (map (lambda (g)
                          (if (pair? g)
                              (apply append (map cast3c-collect-var-decls (cdr g)))
                              '()))
                        (cdr stmt))))
    (else '())))

;; Filter out var-decl nodes from the body (after hoisting).
(define (cast3c-strip-var-decls stmt)
  (cond
    ((not (pair? stmt)) stmt)
    ((eq? (car stmt) 'var-decl) 'skip)
    ((eq? (car stmt) 'var-decl-init)
     ;; Replace with assignment: (assign (ident "name") init-expr)
     `(assign (ident ,(cadr stmt)) ,(cadddr stmt)))
    ((memq (car stmt) '(seq sequence chp-block))
     (let ((stripped (map cast3c-strip-var-decls (cdr stmt))))
       (let ((filtered (filter (lambda (s) (not (eq? s 'skip))) stripped)))
         (if (null? filtered) 'skip
             (cons (car stmt) filtered)))))
    ((memq (car stmt) '(det-sel sel simple-if))
     ;; Recurse into guard bodies
     (cons (car stmt)
           (map (lambda (g)
                  (if (pair? g)
                      (cons (car g) (map cast3c-strip-var-decls (cdr g)))
                      g))
                (cdr stmt))))
    (else stmt)))

(define (cast3c-emit-m3-stmt stmt indent)
  (let ((pad (make-string (* indent 2) #\space)))
    (cond
      ;; Skip
      ((eq? stmt 'skip)
       (string-append pad "(* skip *)"))

      ((not (pair? stmt))
       (string-append pad "(* " (if (symbol? stmt) (symbol->string stmt) "?") " *)"))

      ;; Assignment: (assign lhs rhs)
      ;; Special case: (assign (field-access base "field") value)
      ;; → base := Word.Insert(base, value, offset, width);
      ;; Phase B3: After assignment, emit range check for checked types.
      ((eq? (car stmt) 'assign)
       (let ((lhs (cadr stmt))
             (rhs (caddr stmt)))
         (let ((assign-text
                (if (and (pair? lhs) (eq? (car lhs) 'field-access))
                    ;; Field assignment: lhs is (field-access base-expr "field-name")
                    (let* ((base-sexp (cadr lhs))
                           (field-name (caddr lhs))
                           (base-m3 (cast3c-emit-m3-expr base-sexp))
                           (insert-expr (cast3c-emit-field-assign-m3
                                         base-sexp field-name rhs)))
                      (string-append pad base-m3 " := " insert-expr ";"))
                    ;; Normal assignment
                    (string-append pad
                                   (cast3c-emit-m3-expr lhs)
                                   " := "
                                   (cast3c-emit-m3-expr rhs)
                                   ";")))
               ;; Phase B3: range check for checked-type variables
               (range-check (cast3c-maybe-range-check lhs indent)))
           (if range-check
               (string-append assign-text (string #\newline) range-check)
               assign-text))))

      ;; Sequential composition: (seq s1 s2 ...)
      ((eq? (car stmt) 'seq)
       (cast3c-join-strings
        (map (lambda (s) (cast3c-emit-m3-stmt s indent)) (cdr stmt))
        (string #\newline)))

      ;; Local-if (deterministic selection):
      ;; (local-if (cond1 body1) (cond2 body2) ...)
      ((eq? (car stmt) 'local-if)
       (let ((guards (cdr stmt)))
         (if (null? guards)
             (string-append pad "(* empty if *)")
             (let loop ((gs guards) (first? #t) (acc ""))
               (if (null? gs)
                   (string-append acc (string #\newline) pad "END;")
                   (let* ((g (car gs))
                          (cond-expr (car g))
                          (body (cadr g)))
                     (cond
                       ;; else guard
                       ((or (eq? cond-expr 'else-guard) (eq? cond-expr 'else))
                        (loop (cdr gs) #f
                              (string-append acc
                                             (string #\newline) pad "ELSE"
                                             (string #\newline)
                                             (cast3c-emit-m3-stmt body (+ indent 1)))))
                       (first?
                        (loop (cdr gs) #f
                              (string-append acc
                                             pad "IF "
                                             (cast3c-emit-m3-expr cond-expr)
                                             " THEN"
                                             (string #\newline)
                                             (cast3c-emit-m3-stmt body (+ indent 1)))))
                       (else
                        (loop (cdr gs) #f
                              (string-append acc
                                             (string #\newline) pad "ELSIF "
                                             (cast3c-emit-m3-expr cond-expr)
                                             " THEN"
                                             (string #\newline)
                                             (cast3c-emit-m3-stmt body (+ indent 1))))))))))))

      ;; Procedure call as statement: (eval (proc-call "name" args...))
      ((and (eq? (car stmt) 'eval)
            (pair? (cadr stmt))
            (eq? (car (cadr stmt)) 'proc-call))
       (let* ((call-expr (cadr stmt))
              (name (cadr call-expr))
              (args (cddr call-expr))
              (m3-args (map cast3c-emit-m3-expr args)))
         (string-append pad (m3-ident (string->symbol name)) "("
                        (cast3c-join-strings m3-args ", ")
                        ");")))

      ;; Procedure call in assignment RHS: (assign lhs (proc-call "name" args...))
      ;; (handled above in the assign case — but the RHS might be proc-call)

      ;; Deterministic selection: (det-sel (guard cond body) (guard cond body) ...)
      ((eq? (car stmt) 'det-sel)
       (let ((guards (cdr stmt)))
         (if (null? guards)
             (string-append pad "(* empty det-sel *)")
             (let loop ((gs guards) (first? #t) (acc ""))
               (if (null? gs)
                   (string-append acc (string #\newline) pad "END;")
                   (let* ((g (car gs))
                          (cond-expr (cadr g))
                          (body (caddr g)))
                     (cond
                       ((or (eq? (car g) 'else-guard) (eq? (car g) 'else))
                        (loop (cdr gs) #f
                              (string-append acc
                                (string #\newline) pad "ELSE"
                                (string #\newline) (cast3c-emit-m3-stmt body (+ indent 1)))))
                       (first?
                        (loop (cdr gs) #f
                              (string-append acc
                                pad "IF " (cast3c-emit-m3-expr cond-expr) " # 0 THEN"
                                (string #\newline) (cast3c-emit-m3-stmt body (+ indent 1)))))
                       (else
                        (loop (cdr gs) #f
                              (string-append acc
                                (string #\newline) pad "ELSIF " (cast3c-emit-m3-expr cond-expr) " # 0 THEN"
                                (string #\newline) (cast3c-emit-m3-stmt body (+ indent 1))))))))))))

      ;; Nondeterministic selection: same as det-sel for compiled code
      ((eq? (car stmt) 'sel)
       (cast3c-emit-m3-stmt (cons 'det-sel (cdr stmt)) indent))

      ;; Simple-if: #[ g -> S ] — if g then S, else skip
      ((eq? (car stmt) 'simple-if)
       (cast3c-emit-m3-stmt (cons 'det-sel (cdr stmt)) indent))

      ;; CHP block: (chp-block body) — just compile the body
      ((eq? (car stmt) 'chp-block)
       (cast3c-emit-m3-stmt (cadr stmt) indent))

      ;; Sequence alias
      ((eq? (car stmt) 'sequence)
       (cast3c-emit-m3-stmt (cons 'seq (cdr stmt)) indent))

      ;; Return statement: (return expr)
      ((eq? (car stmt) 'return)
       (string-append pad "RETURN " (cast3c-emit-m3-expr (cadr stmt)) ";"))

      ;; Variable declaration (should be hoisted, but handle inline too)
      ((eq? (car stmt) 'var-decl)
       (string-append pad "VAR " (cadr stmt) ": INTEGER;"))

      ;; Variable declaration with init: (var-decl-init name type expr)
      ((eq? (car stmt) 'var-decl-init)
       (string-append pad "VAR " (cadr stmt) ": INTEGER := "
                      (cast3c-emit-m3-expr (cadddr stmt)) ";"))

      ;; Qualified call as statement: (call-qualified "Module" "proc" args...)
      ((eq? (car stmt) 'call-qualified)
       (let* ((proc-name (caddr stmt))
              (args (cdddr stmt))
              (m3-args (map cast3c-emit-m3-expr args)))
         (string-append pad proc-name "("
                        (cast3c-join-strings m3-args ", ")
                        ");")))

      ;; Procedure call as statement: (call "name" args...)
      ((eq? (car stmt) 'call)
       (let* ((name (cadr stmt))
              (args (cddr stmt))
              (m3-args (map cast3c-emit-m3-expr args)))
         (string-append pad (m3-ident (string->symbol name)) "("
                        (cast3c-join-strings m3-args ", ")
                        ");")))

      ;; Default
      (else
       (string-append pad "(* unhandled: " (symbol->string (car stmt)) " *)")))))


;; ===================================================================
;; 4. Compile a single chp-proc-def to M3 text
;; ===================================================================

;; (chp-proc-def "name"
;;   (formals (formal "x" - type) (formal "y" + type) ...)
;;   return-type
;;   body)

(define (cast3c-compile-procedure proc-def)
  ;; Reset per-procedure variable type table for range checking.
  (cast3c-reset-proc-var-types!)

  (let* ((name    (cadr proc-def))
         (formals-node (caddr proc-def))
         (ret-type (cadddr proc-def))
         (body-raw (car (cddddr proc-def)))  ;; 5th element
         ;; Apply constant and enum substitution to the body
         (body-const (cast3c-substitute-constants body-raw))
         (body    (cast3c-substitute-enum-refs body-const))
         ;; Extract formal list from (formals f1 f2 ...)
         (formals (if (and (pair? formals-node)
                           (eq? (car formals-node) 'formals))
                      (cdr formals-node)
                      '())))

    ;; Register formal parameter types for range checking (Phase B3).
    (for-each
     (lambda (f)
       (if (and (pair? f) (eq? (car f) 'formal) (>= (length f) 4))
           (cast3c-register-proc-var-type! (cadr f) (cadddr f))))
     formals)

    (let* (;; Build parameter string
           (param-strs (map cast3c-compile-formal formals))
           (param-text (cast3c-join-strings param-strs "; "))
           ;; Collect var-decls from body for hoisting
           (var-decls (cast3c-collect-var-decls body))
           (stripped-body (cast3c-strip-var-decls body)))

      ;; Register local variable types for range checking (Phase B3).
      (for-each
       (lambda (vd)
         (if (and (pair? vd) (eq? (car vd) 'var-decl) (>= (length vd) 3))
             (cast3c-register-proc-var-type! (cadr vd) (caddr vd))))
       var-decls)

      (let* (;; Emit var declarations
             (var-text (if (null? var-decls)
                           ""
                           (string-append
                            (cast3c-join-strings
                             (map (lambda (vd)
                                    (string-append "  VAR " (cadr vd) ": INTEGER;"))
                                  var-decls)
                             (string #\newline))
                            (string #\newline))))
             ;; Check if this is a value-returning procedure
             (has-return (not (or (equal? ret-type '(void-type))
                                  (eq? ret-type 'void-type)
                                  (not ret-type))))
             ;; Convert final assign-to-name to RETURN
             (final-body (if has-return
                             (cast3c-convert-return stripped-body name)
                             stripped-body))
             ;; Emit body
             (body-text (cast3c-emit-m3-stmt final-body 1)))
        (string-append
         "PROCEDURE " (m3-ident (string->symbol name)) "(" param-text ")"
         (if has-return ": INTEGER =" " =")
         (string #\newline)
         var-text
         "BEGIN"
         (string #\newline)
         body-text
         (string #\newline)
         "END " (m3-ident (string->symbol name)) ";"
         (string #\newline))))))

;; Convert the last (assign (ident "name") expr) to (return expr)
;; in a procedure body. The CHP-3 convention is to assign the
;; return value to the procedure name; M3 uses RETURN.
(define (cast3c-convert-return body proc-name)
  (cond
    ((not (pair? body)) body)
    ;; Direct assignment to proc name → return
    ((and (eq? (car body) 'assign)
          (pair? (cadr body))
          (eq? (car (cadr body)) 'ident)
          (equal? (cadr (cadr body)) proc-name))
     `(return ,(caddr body)))
    ;; Sequence: convert the last statement
    ((eq? (car body) 'seq)
     (let* ((stmts (cdr body))
            (last (list-ref stmts (- (length stmts) 1)))
            (converted (cast3c-convert-return last proc-name))
            (init (take stmts (- (length stmts) 1))))
       (cons 'seq (append init (list converted)))))
    (else body)))

;; Helper: take first n elements of a list
(define (take lst n)
  (if (<= n 0) '()
      (cons (car lst) (take (cdr lst) (- n 1)))))

;; Compile a single formal parameter.
;; (formal "name" direction type)
;; - direction -> VALUE param (just name: INTEGER)
;; + or +- direction -> VAR param (VAR name: INTEGER)
(define (cast3c-compile-formal formal)
  (if (and (pair? formal) (eq? (car formal) 'formal))
      (let ((name (cadr formal))
            (dir  (caddr formal)))
        (case dir
          ((-) (string-append name ": INTEGER"))
          ((+) (string-append "VAR " name ": INTEGER"))
          ((+-) (string-append "VAR " name ": INTEGER"))
          (else (string-append name ": INTEGER"))))
      "(*bad-formal*)"))


;; ===================================================================
;; 5. Top-level: emit all procedures from a cast3-file
;; ===================================================================

(define (cast3c-emit-all-procedures sexp)
  (let* ((procs (cast3c-extract-procedures sexp))
         ;; Deduplicate by name (func-def may appear at both
         ;; design level and inside process body)
         (seen '())
         (unique (let loop ((ps procs) (acc '()))
                   (if (null? ps) (reverse acc)
                       (let ((name (cadr (car ps))))
                         (if (member name seen)
                             (loop (cdr ps) acc)
                             (begin
                               (set! seen (cons name seen))
                               (loop (cdr ps) (cons (car ps) acc)))))))))
    ;; Register known procedure names for the expression compiler
    (set! *cast3c-known-proc-names* (map cadr unique))
    (if (null? unique)
        ""
        (cast3c-join-strings
         (map cast3c-compile-procedure unique)
         (string #\newline)))))

;; Alias used by cast3c.scm driver
(define cast3c-compile-procedures cast3c-emit-all-procedures)

;; Known procedure names — set during compilation so the
;; expression compiler can distinguish proc names from locals.
(define *cast3c-known-proc-names* '())


;; ===================================================================
;; 6. Utilities
;; ===================================================================

;; Join a list of strings with a separator.
(define (cast3c-join-strings lst sep)
  (cond
    ((null? lst) "")
    ((null? (cdr lst)) (car lst))
    (else (string-append (car lst) sep
                         (cast3c-join-strings (cdr lst) sep)))))

;; cddddr helper (5th element onward)
(define (cddddr x) (cdr (cdddr x)))


(display "cast3c-procedures.scm loaded.")
(newline)
