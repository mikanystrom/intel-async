;; elab-const.scm — Elaboration-time constant evaluation
;; Depends on: cast3-accessors.scm, elab-util.scm, types.scm, env.scm
;;
;; Thin wrapper around eval-expr (defined in interp.scm).
;; Handles elaboration-specific lookups (interface-records,
;; enum-type member access, generic instantiation) then
;; delegates arithmetic and expression evaluation to eval-expr.
;;
;; Returns: Scheme number/boolean/string, or the original sexp
;; if it cannot be reduced.  Never raises an error for
;; unresolvable expressions — just returns them as-is.

(define (eval-const expr env)
  (cond
   ;; Atoms: pass through
   ((number? expr) expr)
   ((boolean? expr) expr)
   ((string? expr) expr)
   ((not (pair? expr)) expr)

   (else
    (let ((tag (node-tag expr)))
      (cond

       ;; Set-literal: not a scalar constant
       ((eq? tag 'set-literal) expr)

       ;; Enum value: extract integer
       ((eq? tag 'enum-val) (get-enum-val-value expr))

       ;; Identifier lookup: try env, unwrap const-def
       ((eq? tag 'id)
        (let* ((raw-name (id-name expr))
               (v (env-lookup env raw-name)))
          (if v
              (cond
               ((const-def? v)
                (eval-const (get-const-def-expr v) env))
               ((number? v) v)
               ((boolean? v) v)
               ((or (interface-record? v) (generic-node? v))
                ;; Return as-is — generic instantiation uses eval-const
                ;; for both value and interface actuals.  Kind checking
                ;; happens in the caller (elaborate.scm / elab-util.scm).
                v)
               ((module-node? v)
                (elab-error (string-append
                 "Type error: '" name "' is a module, not a value.")))
               (else v))
              expr)))

       ;; Qualified name: I.c
       ((eq? tag 'qualified)
        (let ((v (env-lookup-qualified env (get-qualified-intf expr)
                                           (get-qualified-member expr))))
          (if v
              (if (const-def? v)
                  (eval-const (get-const-def-expr v) env)
                  (if (number? v) v
                      (if (boolean? v) v v)))
              expr)))

       ;; inst-qualified: G(args).member
       ((eq? tag 'inst-qualified)
        (let* ((intf-name (get-inst-qualified-intf expr))
               (actuals-sexp (get-inst-qualified-actuals expr))
               (member-name (get-inst-qualified-member expr)))
          (let ((v (env-lookup-qualified env intf-name member-name)))
            (if v
                (if (const-def? v)
                    (eval-const (get-const-def-expr v) env)
                    (if (number? v) v
                        (if (boolean? v) v v)))
                (let ((resolved (resolve-type
                                  `(inst-type ,intf-name ,actuals-sexp ,member-name) env)))
                  (if (equal? resolved `(inst-type ,intf-name ,actuals-sexp ,member-name))
                      expr
                      (eval-const resolved env)))))))

       ;; instantiated: G(args) in value position
       ((eq? tag 'instantiated)
        (let ((ir (env-lookup env (sexp-name (get-instantiated-intf expr)))))
          (if ir ir expr)))

       ;; member-access: interface-record or enum-type member
       ((eq? tag 'member-access)
        (eval-const-member-access expr env))

       ;; named-arg: unwrap and evaluate
       ((eq? tag 'named-arg)
        (eval-const (get-named-arg-val expr) env))

       ;; apply: evaluate procedure calls at elaboration time
       ((eq? tag 'apply)
        (let* ((proc-expr (get-apply-proc expr))
               (proc-key (if (id? proc-expr)
                             (id-name proc-expr)
                             (if (string? proc-expr) (string->symbol proc-expr) #f)))
               (actuals (get-apply-actuals expr))
               (n-actuals (length actuals))
               (proc-def (if proc-key
                             (env-lookup env proc-key)
                             #f)))
          (if (and proc-def (func-def? proc-def))
              (let* ((formals-clause (get-func-def-formals proc-def))
                     (formals (if (formals-node? formals-clause)
                                  (get-formals-list formals-clause) '()))
                     (n-formals (length formals))
                     (body (get-func-def-body proc-def))
                     (evaled-actuals (map (lambda (a) (eval-const a env))
                                          actuals)))
                (if (not (= n-actuals n-formals))
                    (elab-error (string-append
                     "Semantic error: procedure '" (if proc-key (symbol->string proc-key) "?")
                     "' expects " (number->string n-formals)
                     " arguments, got " (number->string n-actuals) ".")))
                ;; If all actuals reduced to constants, execute the body
                (if (and (let all-const? ((vals evaled-actuals))
                           (or (null? vals)
                               (and (or (number? (car vals))
                                        (boolean? (car vals)))
                                    (all-const? (cdr vals)))))
                         ;; All formals must be input mode (-)
                         (let all-input? ((fs formals))
                           (or (null? fs)
                               (and (eq? (formal-direction (car fs)) '-)
                                    (all-input? (cdr fs))))))
                    (eval-const-call proc-key formals evaled-actuals body)
                    `(apply ,proc-expr ,@evaled-actuals)))
              ;; proc-def not found or not a func-def — check built-ins
              (let ((evaled-actuals (map (lambda (a) (eval-const a env))
                                         actuals)))
                (cond
                 ;; log2(n): fold to ceiling-log2 if argument is constant
                 ((and (eq? proc-key 'log2) (= n-actuals 1)
                       (number? (car evaled-actuals))
                       (> (car evaled-actuals) 0))
                  (eval-expr (list 'log2 (car evaled-actuals)) env '()))
                 ;; min(a, b), max(a, b): fold if both constant
                 ((and (memq proc-key '(min max)) (= n-actuals 2)
                       (number? (car evaled-actuals))
                       (number? (cadr evaled-actuals)))
                  (let ((a (car evaled-actuals)) (b (cadr evaled-actuals)))
                    (if (eq? proc-key 'min) (if (< a b) a b) (if (> a b) a b))))
                 ;; abs(n): fold if constant
                 ((and (eq? proc-key 'abs) (= n-actuals 1)
                       (number? (car evaled-actuals)))
                  (abs (car evaled-actuals)))
                 ;; Not a known built-in or non-constant args
                 (else `(apply ,proc-expr ,@evaled-actuals)))))))

       ;; ===== Delegate to eval-expr for arithmetic/comparison =====
       ;; All of these are handled identically by eval-expr.

       ;; Binary arithmetic
       ((memq tag '(+ - * / % ** pow))
        (eval-const-binop expr env tag))

       ;; Comparisons
       ((memq tag '(== != < > <= >=))
        (eval-const-binop expr env tag))

       ;; Bitwise
       ((memq tag '(& | ^ xor))
        (eval-const-binop expr env tag))

       ;; Shift
       ((memq tag '(<< >> shl shr))
        (eval-const-binop expr env tag))

       ;; Logical (short-circuit)
       ((memq tag '(&& ||  and or))
        (eval-const-binop expr env tag))

       ;; Unary operators
       ((memq tag '(not pos neg))
        (let ((a (eval-const (get-unop-arg expr) env)))
          (if (or (number? a) (boolean? a))
              (eval-expr `(,tag ,a) env '())
              `(,tag ,a))))

       ;; Bit range extraction
       ((eq? tag 'bits)
        (let ((base (eval-const (get-bits-expr expr) env))
              (hi (eval-const (get-bits-hi expr) env))
              (lo (eval-const (get-bits-lo expr) env)))
          `(bits ,base ,hi ,lo)))

       ;; Post-increment/decrement: not foldable
       ((memq tag '(post-inc post-dec))
        `(,tag ,(eval-const (get-unop-arg expr) env)))

       ;; Type intrinsics: bitsize/bytesize
       ((eq? tag 'bitsize)
        (let ((ty (resolve-type (get-unop-arg expr) env)))
          (if (string-type? ty)
              (elab-error "Type error: bitsize(string) is undefined."))
          (let ((bs (bitsize ty)))
            (if bs bs `(bitsize ,ty)))))

       ((eq? tag 'bytesize)
        (let ((ty (resolve-type (get-unop-arg expr) env)))
          (if (string-type? ty)
              (elab-error "Type error: bytesize(string) is undefined."))
          (let ((bs (bytesize ty)))
            (if bs bs `(bytesize ,ty)))))

       ;; first/last on a type
       ((eq? tag 'first)
        (let ((ty (resolve-type (get-unop-arg expr) env)))
          (cond ((nat-type? ty) (elab-range-lo ty))
                ((int-type? ty) (elab-range-lo ty))
                ((enum-type? ty) 0)
                (else `(first ,ty)))))

       ((eq? tag 'last)
        (let ((ty (resolve-type (get-unop-arg expr) env)))
          (cond ((nat-type? ty) (elab-range-hi ty))
                ((int-type? ty) (elab-range-hi ty))
                ((enum-type? ty) (- (enum-count ty) 1))
                (else `(last ,ty)))))

       ;; number(T) — count of values in an enum type
       ((eq? tag 'number)
        (let ((ty (resolve-type (get-unop-arg expr) env)))
          (if (enum-type? ty)
              (enum-count ty)
              `(number ,ty))))

       ;; succ/pred
       ((eq? tag 'succ)
        (let ((v (eval-const (get-unop-arg expr) env)))
          (if (number? v) (+ v 1) `(succ ,v))))

       ((eq? tag 'pred)
        (let ((v (eval-const (get-unop-arg expr) env)))
          (if (number? v) (- v 1) `(pred ,v))))

       ;; ord — identity at elaboration time (ordinal of enum value = the value)
       ((eq? tag 'ord)
        (eval-const (get-unop-arg expr) env))
       ;; rep/abstract/decode — NOT identity; encoding tables matter.
       ;; Leave for the lowering pass which has access to the symtab.
       ((memq tag '(rep abstract decode)) expr)

       ((eq? tag 'val)
        (let ((n (eval-const (get-val-n expr) env)))
          (if (number? n) n `(val ,n ,(resolve-type (get-val-type expr) env)))))

       ;; b2i/i2b — delegate to eval-expr
       ((eq? tag 'b2i)
        (let ((v (eval-const (get-unop-arg expr) env)))
          (if (or (boolean? v) (number? v))
              (eval-expr (list 'b2i v) env '())
              `(b2i ,v))))

       ((eq? tag 'i2b)
        (let ((v (eval-const (get-unop-arg expr) env)))
          (if (number? v)
              (eval-expr (list 'i2b v) env '())
              `(i2b ,v))))

       ;; log2 — delegate to eval-expr
       ((eq? tag 'log2)
        (let ((v (eval-const (get-unop-arg expr) env)))
          (if (and (number? v) (> v 0))
              (eval-expr (list 'log2 v) env '())
              `(log2 ,v))))

       ;; min/max as bare nodes: (min a b), (max a b)
       ((memq tag '(min max))
        (let ((a (eval-const (cadr expr) env))
              (b (eval-const (caddr expr) env)))
          (if (and (number? a) (number? b))
              (if (eq? tag 'min) (if (< a b) a b) (if (> a b) a b))
              `(,tag ,a ,b))))

       ;; Anything else: return as-is
       (else expr))))))

;; Helper: evaluate binary operation by folding both operands,
;; then calling eval-expr if both are constant.
(define (eval-const-binop expr env tag)
  (let ((args (cdr expr)))
    (if (= (length args) 1)
        ;; Unary (e.g., unary minus)
        (let ((a (eval-const (car args) env)))
          (if (or (number? a) (boolean? a))
              (eval-expr `(,tag ,a) env '())
              `(,tag ,a)))
        ;; Binary
        (let ((a (eval-const (car args) env))
              (b (eval-const (cadr args) env)))
          (if (and (or (number? a) (boolean? a))
                   (or (number? b) (boolean? b)))
              (eval-expr `(,tag ,a ,b) env '())
              `(,tag ,a ,b))))))

;; Look up an enum member's ordinal or encoding value.
;; enum-ty: the (enum-type val ...) sexp
;; field:   member name (symbol)
;; base-name: string name of the enum type (for _repr lookup)
;; env:     elaboration environment
;; Returns: integer (ordinal or encoding), or #f if not found.
(define (enum-member-value enum-ty field base-name env)
  (let* ((vals (get-enum-type-vals enum-ty))
         (field-sym (sexp-name field))
         ;; Check for _repr represents type with explicit encoding
         (repr-name (and base-name
                      (let ((len (string-length base-name)))
                        (if (and (> len 5)
                                 (string=? (substring base-name (- len 5) len)
                                           "_enum"))
                            (string-append (substring base-name 0 (- len 5))
                                           "_repr")
                            #f))))
         (repr-def (and repr-name (env-lookup env (string->symbol repr-name))))
         (repr-ty (and repr-def (type-def? repr-def)
                       (pair? (get-type-def-type repr-def))
                       (represents-type? (get-type-def-type repr-def))
                       (get-type-def-type repr-def)))
         (repr-enc (and repr-ty (>= (length repr-ty) 3)
                        (get-represents-encoding repr-ty)))
         (explicit-pairs
          (and repr-enc (encoding-explicit? repr-enc)
               (get-encoding-explicit-pairs repr-enc))))
    (if explicit-pairs
        (let find-enc ((pairs explicit-pairs))
          (cond
           ((null? pairs)
            ;; Encoding pair not found — fall back to ordinal
            (let find ((vs vals) (idx 0))
              (cond ((null? vs) #f)
                    ((eq? (sexp-name (car vs)) field-sym) idx)
                    (else (find (cdr vs) (+ idx 1))))))
           ((eq? (encoding-pair-member-name (car (car pairs))) field-sym)
            (let ((enc-val (cadr (car pairs))))
              (if (number? enc-val) enc-val
                  (eval-const enc-val env))))
           (else (find-enc (cdr pairs)))))
        ;; No explicit encoding — return ordinal position
        (let find ((vs vals) (idx 0))
          (cond ((null? vs) #f)
                ((eq? (sexp-name (car vs)) field-sym) idx)
                (else (find (cdr vs) (+ idx 1))))))))

;; Helper: member-access on interface-records and enum-type values.
(define (eval-const-member-access expr env)
  (let* ((base (get-member-access-base expr))
         (raw-field (get-member-access-field expr))
         (field (if (string? raw-field) (string->symbol raw-field) raw-field))
         (base-key (and (id? base) (id-name base)))
         (base-name (and base-key (symbol->string base-key)))
         (ir (and base-key (env-lookup env base-key))))
    (cond
     ;; Interface-record: qualified constant/type access
     ((and ir (interface-record? ir))
      (let ((member (interface-record-lookup ir field)))
        (cond
          ((and member (const-def? member))
           (eval-const (get-const-def-expr member) env))
          ((and member (number? member)) member)
          ((and member (boolean? member)) member)
          ((and member (pair? member)
                (or (type-def? member) (type-opaque? member)))
           member)
          (else expr))))
     ;; Enum type: T.value → ordinal or encoding
     ((and ir (type-def? ir)
           (pair? (get-type-def-type ir))
           (enum-type? (get-type-def-type ir)))
      (let ((val (enum-member-value (get-type-def-type ir) field base-name env)))
        (or val 0)))
     ;; Type-def but not enum
     ((and ir (type-def? ir)) ir)
     ;; Not interface-record or enum — return as-is
     (else expr))))

;; Execute a procedure body at elaboration time.
;; All actuals must be constants (numbers or booleans).
;; Uses the interpreter's interp-stmt to evaluate the body.
(define (eval-const-call proc-name formals actuals body)
  (let* ((call-env (env-empty))
         ;; Bind formals to evaluated actuals
         (call-env
          (let bind ((fs formals) (as actuals) (ce call-env))
            (if (null? fs) ce
                (let ((fname (formal-name (car fs))))
                  (bind (cdr fs) (cdr as)
                        (env-set ce fname (car as)))))))
         ;; Pre-bind proc-name to 0 (Pascal-style return value)
         (call-env (env-set call-env proc-name 0))
         ;; Save and register in proc-table for recursive calls
         (saved-procs *proc-table*)
         (saved-ctx *call-context*)
         (_ (proc-table-add!/kind proc-name formals body 'proc))
         (_ (set! *call-context* 'proc))
         (result (interp-stmt body call-env '() '())))
    (set! *call-context* saved-ctx)
    (set! *proc-table* saved-procs)
    (if (eq? (car result) 'done)
        (env-lookup (cadr result) proc-name)
        (elab-error (string-append
         "Semantic error: elaboration-time evaluation of '"
         (if (symbol? proc-name) (symbol->string proc-name)
             (if (string? proc-name) proc-name "?"))
         "' failed.")))))
