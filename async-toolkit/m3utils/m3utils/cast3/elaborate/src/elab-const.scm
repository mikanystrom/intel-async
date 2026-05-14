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
        (let* ((raw-name (get-id-name expr))
               (key (if (symbol? raw-name) raw-name (string->symbol raw-name)))
               (name (if (symbol? raw-name) (symbol->string raw-name) raw-name))
               (v (env-lookup env key)))
          (if v
              (cond
               ((const-def? v)
                (eval-const (get-const-def-expr v) env))
               ((number? v) v)
               ((boolean? v) v)
               ((or (interface-record? v) (generic-node? v))
                (elab-error (string-append
                 "Semantic error: '" name
                 "' is an interface, not a value. "
                 "Cannot use an interface parameter as a value."))
                0)
               ((module-node? v)
                (elab-error (string-append
                 "Type error: '" name "' is a module, not a value."))
                0)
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
        (let ((ir (env-lookup env (sexp-symbol (get-instantiated-intf expr)))))
          (if ir ir expr)))

       ;; member-access: interface-record or enum-type member
       ((eq? tag 'member-access)
        (eval-const-member-access expr env))

       ;; named-arg: unwrap and evaluate
       ((eq? tag 'named-arg)
        (eval-const (get-named-arg-val expr) env))

       ;; apply: check arity, fold actuals, don't execute
       ((eq? tag 'apply)
        (let* ((proc-expr (get-apply-proc expr))
               (proc-name (if (id? proc-expr)
                              (let ((n (get-id-name proc-expr)))
                                (symbol->string n))
                              (if (string? proc-expr) proc-expr "")))
               (proc-key (if (id? proc-expr)
                             (get-id-name proc-expr)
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
                     (n-formals (length formals)))
                (if (not (= n-actuals n-formals))
                    (elab-error (string-append
                     "Semantic error: procedure '" proc-name
                     "' expects " (number->string n-formals)
                     " arguments, got " (number->string n-actuals) ".")))))
          `(apply ,proc-expr ,@(map (lambda (a) (eval-const a env)) actuals))))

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
          (cond ((nat-type? ty) (range-lo ty))
                ((int-type? ty) (range-lo ty))
                ((enum-type? ty) 0)
                (else `(first ,ty)))))

       ((eq? tag 'last)
        (let ((ty (resolve-type (get-unop-arg expr) env)))
          (cond ((nat-type? ty) (range-hi ty))
                ((int-type? ty) (range-hi ty))
                ((enum-type? ty) (- (enum-count ty) 1))
                (else `(last ,ty)))))

       ;; succ/pred
       ((eq? tag 'succ)
        (let ((v (eval-const (get-unop-arg expr) env)))
          (if (number? v) (+ v 1) `(succ ,v))))

       ((eq? tag 'pred)
        (let ((v (eval-const (get-unop-arg expr) env)))
          (if (number? v) (- v 1) `(pred ,v))))

       ;; ord/val/rep/abstract/decode — identity at elaboration time
       ((memq tag '(ord rep abstract decode))
        (eval-const (get-unop-arg expr) env))

       ((eq? tag 'val)
        (let ((n (eval-const (get-val-n expr) env)))
          (if (number? n) n `(val ,n ,(resolve-type (get-val-type expr) env)))))

       ;; b2i/i2b
       ((eq? tag 'b2i)
        (let ((v (eval-const (get-unop-arg expr) env)))
          (cond ((eq? v #t) 1) ((eq? v #f) 0) (else `(b2i ,v)))))

       ((eq? tag 'i2b)
        (let ((v (eval-const (get-unop-arg expr) env)))
          (cond ((and (number? v) (= v 0)) #f)
                ((number? v) #t)
                (else `(i2b ,v)))))

       ;; log2
       ((eq? tag 'log2)
        (let ((v (eval-const (get-unop-arg expr) env)))
          (if (and (number? v) (> v 0))
              (ceiling-log2 v)
              `(log2 ,v))))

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

;; Helper: member-access on interface-records and enum-type values.
(define (eval-const-member-access expr env)
  (let* ((base (get-member-access-base expr))
         (raw-field (get-member-access-field expr))
         (field (if (symbol? raw-field) (symbol->string raw-field) raw-field))
         (base-key (and (id? base) (get-id-name base)))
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
           (eq? (node-tag (get-type-def-type ir)) 'enum-type))
      (let* ((enum-ty (get-type-def-type ir))
             (vals (get-enum-type-vals enum-ty))
             ;; Check for _repr represents type with explicit encoding
             (repr-name (let ((len (string-length base-name)))
                          (if (and (> len 5)
                                   (string=? (substring base-name (- len 5) len)
                                             "_enum"))
                              (string-append (substring base-name 0 (- len 5))
                                             "_repr")
                              #f)))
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
                (let find ((vs vals) (idx 0))
                  (cond ((null? vs) 0)
                        ((eq? (sexp-symbol (car vs)) (sexp-symbol field)) idx)
                        (else (find (cdr vs) (+ idx 1))))))
               ((eq? (let ((k (symbol->string (sexp-symbol (car (car pairs))))))
                       (let ((dot (let scan ((i (- (string-length k) 1)))
                                   (cond ((< i 0) #f)
                                         ((char=? (string-ref k i) #\.) i)
                                         (else (scan (- i 1)))))))
                         (string->symbol (if dot (substring k (+ dot 1) (string-length k)) k))))
                     (sexp-symbol field))
                (let ((enc-val (cadr (car pairs))))
                  (if (number? enc-val) enc-val
                      (eval-const enc-val env))))
               (else (find-enc (cdr pairs)))))
            (let find ((vs vals) (idx 0))
              (cond ((null? vs) 0)
                    ((eq? (sexp-symbol (car vs)) (sexp-symbol field)) idx)
                    (else (find (cdr vs) (+ idx 1))))))))
     ;; Type-def but not enum
     ((and ir (type-def? ir)) ir)
     ;; Not interface-record or enum — return as-is
     (else expr))))
