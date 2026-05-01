; elab-const.scm — Elaboration-time constant evaluation
; Depends on: elab-util.scm, types.scm, env.scm
;; ===================================================================
;; Constant expression evaluator
;; ===================================================================
;;
;; Evaluates elaboration-time expressions to concrete values.
;; Returns a Scheme number/boolean/string, or the original sexp
;; if it cannot be reduced.

(define (eval-const expr env)
  (cond
   ((number? expr) expr)
   ((boolean? expr) expr)
   ((string? expr) expr)

   ((not (pair? expr)) expr)

   (else
    (let ((tag (car expr)))
      (case tag
        ((int-lit)  (cadr expr))
        ((hex-lit)  (cadr expr))
        ((bool-lit) (cadr expr))
        ((string-lit) (cadr expr))

        ;; Set-literal: return as-is (not a scalar constant)
        ((set-literal) expr)

        ((ident)
         (let ((v (env-lookup env (cadr expr))))
           (if v
               (cond
                ((and (pair? v) (eq? (car v) 'const-def))
                 (eval-const (caddr v) env))
                ((number? v) v)
                ((boolean? v) v)
                ;; Interface/generic used as value — error
                ((or (interface-record? v)
                     (and (pair? v) (memq (car v)
                           '(generic-interface generic-module))))
                 (elab-error (string-append
                  "Semantic error: '" (cadr expr)
                  "' is an interface, not a value. "
                  "Cannot use an interface parameter as a value."))
                 0)
                ;; Module used as value — error
                ((and (pair? v) (eq? (car v) 'module))
                 (elab-error (string-append
                  "Type error: '" (cadr expr) "' is a module, not a value."))
                 0)
                (else v))
               expr)))

        ((qualified)
         (let ((v (env-lookup-qualified env (cadr expr) (caddr expr))))
           (if v
               (if (and (pair? v) (eq? (car v) 'const-def))
                   (eval-const (caddr v) env)
                   (if (number? v) v
                       (if (boolean? v) v v)))
               expr)))

        ;; inst-qualified: G(args).member — instantiate generic, look up member
        ((inst-qualified)
         (let* ((intf-name (cadr expr))
                (actuals-sexp (caddr expr))
                (member-name (cadddr expr)))
           ;; Try direct qualified lookup first
           (let ((v (env-lookup-qualified env intf-name member-name)))
             (if v
                 (if (and (pair? v) (eq? (car v) 'const-def))
                     (eval-const (caddr v) env)
                     (if (number? v) v
                         (if (boolean? v) v v)))
                 ;; Try instantiating the generic on-the-fly
                 (let ((resolved (resolve-type
                                  `(inst-type ,intf-name ,actuals-sexp ,member-name) env)))
                   (if (equal? resolved `(inst-type ,intf-name ,actuals-sexp ,member-name))
                       expr
                       (eval-const resolved env)))))))

        ;; instantiated: G(args) — used in value position (e.g., call)
        ((instantiated)
         (let* ((intf-name (cadr expr))
                (actuals-sexp (caddr expr)))
           ;; Look up the interface and return it — primarily used
           ;; as an interface-param actual
           (let ((ir (env-lookup env intf-name)))
             (if ir ir expr))))

        ;; field-access: parser emits (field-access (ident "I") "c")
        ;; for the qualified-name syntax I.c.  Try resolving the base
        ;; as an interface-record; if found, look up the member.
        ;; Also handles T.value where T is an enum type (§2 scoped values).
        ((field-access)
         (let* ((base (cadr expr))
                (field (caddr expr))
                (base-name (and (pair? base) (eq? (car base) 'ident)
                                (cadr base)))
                (ir (and base-name (env-lookup env base-name))))
           (cond
            ;; Interface-record: qualified constant/type access
            ((and ir (interface-record? ir))
             (let ((member (interface-record-lookup ir field)))
               (cond
                 ((and member (pair? member) (eq? (car member) 'const-def))
                  (eval-const (caddr member) env))
                 ((and member (number? member)) member)
                 ((and member (boolean? member)) member)
                 ;; Type-def: return the type-def itself so chained
                 ;; access (Intf.EnumType.Value) can resolve it.
                 ((and member (pair? member)
                       (memq (car member) '(type-def type-opaque)))
                  member)
                 (else expr))))
            ;; Enum type: T.value — return the ordinal of value in T
            ((and ir (pair? ir) (eq? (car ir) 'type-def)
                  (pair? (caddr ir)) (eq? (car (caddr ir)) 'enum-type))
             (let* ((enum-ty (caddr ir))
                    (vals (cdr enum-ty)))
               (let find ((vs vals) (idx 0))
                 (cond
                  ((null? vs)
                   (elab-error (string-append
                    "Semantic error: '" field "' is not a value of enum type '"
                    base-name "'."))
                   0)
                  ((string=? (car vs) field) idx)
                  (else (find (cdr vs) (+ idx 1)))))))
            ;; Chained access: base is not a simple ident (e.g.,
            ;; MipsTypes.opcode.OP_SUB).  Evaluate the base first;
            ;; if it resolves to an enum-type, look up the field.
            ((not base-name)
             (let* ((base-val (eval-const base env))
                    ;; Unwrap type-def to get the inner type
                    (inner (if (and (pair? base-val)
                                    (eq? (car base-val) 'type-def)
                                    (>= (length base-val) 3))
                               (caddr base-val)
                               base-val)))
               (if (and (pair? inner) (eq? (car inner) 'enum-type))
                   (let find ((vs (cdr inner)) (idx 0))
                     (cond
                      ((null? vs) expr)
                      ((string=? (car vs) field) idx)
                      (else (find (cdr vs) (+ idx 1)))))
                   expr)))
            (else expr))))

        ((add)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b)) (+ a b)
               `(add ,a ,b))))

        ((sub)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b)) (- a b)
               `(sub ,a ,b))))

        ((mul)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b)) (* a b)
               `(mul ,a ,b))))

        ((div)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b))
               (if (= b 0)
                   (begin
                     (elab-error "Semantic error: division by zero in constant expression.")
                     0)
                   (quotient a b))
               `(div ,a ,b))))

        ((mod)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b))
               (if (= b 0)
                   (begin
                     (elab-error "Semantic error: division by zero in constant expression.")
                     0)
                   (remainder a b))
               `(mod ,a ,b))))

        ;; Exponentiation (** / pow)
        ((exp pow)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b)) (expt a b)
               `(,tag ,a ,b))))

        ;; Unary minus
        ((neg)
         (let ((a (eval-const (cadr expr) env)))
           (if (number? a) (- a) `(neg ,a))))

        ;; Unary plus (identity)
        ((pos)
         (let ((a (eval-const (cadr expr) env)))
           (if (number? a) a `(pos ,a))))

        ;; Logical NOT (!): bool -> bool
        ((not)
         (let ((a (eval-const (cadr expr) env)))
           (if (boolean? a) (not a) `(not ,a))))

        ;; Logical short-circuit AND (&&): bool x bool -> bool
        ;; New tag is && — accept old 'and for backward compat with parser.
        ((&& and)
         (let ((a (eval-const (cadr expr) env)))
           (cond
            ((eq? a #f) #f)  ;; short-circuit
            ((eq? a #t) (eval-const (caddr expr) env))
            (else
             (let ((b (eval-const (caddr expr) env)))
               (if (and (boolean? a) (boolean? b))
                   (and a b)
                   `(,tag ,a ,b)))))))

        ;; Logical short-circuit OR (||): bool x bool -> bool
        ;; New tag is || — accept old 'or for backward compat with parser.
        ((|| or)
         (let ((a (eval-const (cadr expr) env)))
           (cond
            ((eq? a #t) #t)  ;; short-circuit
            ((eq? a #f) (eval-const (caddr expr) env))
            (else
             (let ((b (eval-const (caddr expr) env)))
               (if (and (boolean? a) (boolean? b))
                   (or a b)
                   `(,tag ,a ,b)))))))

        ;; Bitwise AND (&)
        ((bit-and)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b))
               (bitwise-and a b)
               `(bit-and ,a ,b))))

        ;; Bitwise OR (|)
        ((bit-or)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b))
               (bitwise-ior a b)
               `(bit-or ,a ,b))))

        ;; Bitwise XOR (^)
        ((bit-xor xor)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b))
               (bitwise-xor a b)
               `(,tag ,a ,b))))

        ;; Bitwise NOT (~)
        ((bit-not)
         (let ((a (eval-const (cadr expr) env)))
           (if (number? a)
               (- -1 a)  ;; ~a = -1 - a
               `(bit-not ,a))))

        ((eq)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b)) (= a b)
               `(eq ,a ,b))))

        ;; Not equal (!=, #)
        ((ne)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b)) (not (= a b))
               `(ne ,a ,b))))

        ((lt)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b)) (< a b)
               `(lt ,a ,b))))

        ((gt)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b)) (> a b)
               `(gt ,a ,b))))

        ((le)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b)) (<= a b)
               `(le ,a ,b))))

        ((ge)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b)) (>= a b)
               `(ge ,a ,b))))

        ;; Left shift (<< / shl)
        ((lshift shl)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b))
               (arithmetic-shift a b)
               `(,tag ,a ,b))))

        ;; Right shift (>> / shr)
        ((rshift shr)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b))
               (arithmetic-shift a (- b))
               `(,tag ,a ,b))))

        ;; Postfix increment: returns old value, mutates designator
        ;; Not foldable at elaboration time (mutates state).
        ((post-inc)
         `(post-inc ,(eval-const (cadr expr) env)))

        ;; Postfix decrement: returns old value, mutates designator
        ((post-dec)
         `(post-dec ,(eval-const (cadr expr) env)))

        ;; bitsize / bytesize on a type expression
        ((bitsize)
         (let ((ty (resolve-type (cadr expr) env)))
           (if (string-type? ty)
               (elab-error "Type error: bitsize(string) is undefined. String type has no fixed bit width."))
           (let ((bs (bitsize ty)))
             (if bs bs `(bitsize ,ty)))))

        ((bytesize)
         (let ((ty (resolve-type (cadr expr) env)))
           (if (string-type? ty)
               (elab-error "Type error: bytesize(string) is undefined. String type has no fixed bit width."))
           (let ((bs (bytesize ty)))
             (if bs bs `(bytesize ,ty)))))

        ;; first / last on a type
        ((first)
         (let ((ty (resolve-type (cadr expr) env)))
           (cond ((nat-type? ty) (range-lo ty))
                 ((int-type? ty) (range-lo ty))
                 ((enum-type? ty) 0)
                 (else `(first ,ty)))))

        ((last)
         (let ((ty (resolve-type (cadr expr) env)))
           (cond ((nat-type? ty) (range-hi ty))
                 ((int-type? ty) (range-hi ty))
                 ((enum-type? ty) (- (enum-count ty) 1))
                 (else `(last ,ty)))))

        ;; named-arg: (named-arg "name" value) — evaluate the value
        ((named-arg)
         (eval-const (caddr expr) env))

        ;; call: evaluate procedure call
        ((call)
         (let* ((proc-name (cadr expr))
                (actuals (cddr expr))
                (n-actuals (length actuals))
                (proc-def (env-lookup env proc-name)))
           ;; #13: check arg count
           (if (and proc-def (pair? proc-def) (eq? (car proc-def) 'func-def))
               (let* ((formals-clause (caddr proc-def))
                      (formals (if (and (pair? formals-clause)
                                        (eq? (car formals-clause) 'formals))
                                   (cdr formals-clause) '()))
                      (n-formals (length formals)))
                 (if (not (= n-actuals n-formals))
                     (elab-error (string-append
                      "Semantic error: procedure '" proc-name
                      "' expects " (number->string n-formals)
                      " arguments, got " (number->string n-actuals) ".")))))
           ;; Return unevaluated call (can't fold at this stage)
           `(call ,proc-name ,@(map (lambda (a) (eval-const a env)) actuals))))

        ;; ----- Type operations (§13 of manual) -----

        ;; succ(e) — next value of ordinal type.
        ;; At elaboration time, fold constants: succ(N) = N+1.
        ((succ)
         (let ((v (eval-const (cadr expr) env)))
           (if (number? v) (+ v 1) `(succ ,v))))

        ;; pred(e) — previous value of ordinal type.
        ((pred)
         (let ((v (eval-const (cadr expr) env)))
           (if (number? v) (- v 1) `(pred ,v))))

        ;; ord(e) — ordinal position of enum value.
        ;; Enum values are already integers at elaboration time
        ;; (registered via enum encoding tables), so ord is identity.
        ((ord)
         (eval-const (cadr expr) env))

        ;; val(n, T) — the ordinal-n value of type T.
        ;; For enum types: position-n value's encoding.
        ;; For integer types: identity (the integer IS the value).
        ((val)
         (let ((n (eval-const (cadr expr) env))
               (ty (resolve-type (caddr expr) env)))
           (cond
            ;; For enums, could look up position n, but at elab time
            ;; the enum encoding table may not be available.  Return
            ;; as integer if n is a number.
            ((number? n) n)
            (else `(val ,n ,ty)))))

        ;; rep(e, T) — representation of value e in encoding T.
        ;; At the hardware level, values ARE their representations;
        ;; rep is the identity function.
        ((rep)
         (eval-const (cadr expr) env))

        ;; abstract(e) — abstract view of a concrete value.
        ;; Identity at elaboration time (the abstraction function
        ;; alpha is applied semantically, not computationally).
        ((abstract)
         (eval-const (cadr expr) env))

        ;; decode(e, T) — decode encoded representation back to
        ;; logical type.  Identity at elaboration time.
        ((decode)
         (eval-const (cadr expr) env))

        ;; b2i(e) — boolean to integer: true → 1, false → 0.
        ((b2i)
         (let ((v (eval-const (cadr expr) env)))
           (cond
            ((eq? v #t) 1)
            ((eq? v #f) 0)
            (else `(b2i ,v)))))

        ;; i2b(e) — integer to boolean: 0 → false, nonzero → true.
        ((i2b)
         (let ((v (eval-const (cadr expr) env)))
           (cond
            ((and (number? v) (= v 0)) #f)
            ((number? v) #t)
            (else `(i2b ,v)))))

        ;; log2(e) — ceiling log base 2.
        ((log2)
         (let ((v (eval-const (cadr expr) env)))
           (if (and (number? v) (> v 0))
               (ceiling-log2 v)
               `(log2 ,v))))

        ;; Anything else — try to recurse
        (else expr))))))


