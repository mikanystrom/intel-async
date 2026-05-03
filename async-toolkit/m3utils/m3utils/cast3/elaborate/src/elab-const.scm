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

        ;; Set-literal: return as-is (not a scalar constant)
        ((set-literal) expr)

        ;; Enum value: (enum-val <enum-type> <integer>) → integer
        ((enum-val) (caddr expr))

        ((id)
         (let* ((raw-name (cadr expr))
                (name (if (symbol? raw-name) (symbol->string raw-name) raw-name))
                (v (env-lookup env name)))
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
                  "Semantic error: '" name
                  "' is an interface, not a value. "
                  "Cannot use an interface parameter as a value."))
                 0)
                ;; Module used as value — error
                ((and (pair? v) (eq? (car v) 'module))
                 (elab-error (string-append
                  "Type error: '" name "' is a module, not a value."))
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

        ;; member-access: parser emits (member-access (id I) c)
        ;; for the qualified-name syntax I.c.  Try resolving the base
        ;; as an interface-record; if found, look up the member.
        ;; Also handles T.value where T is an enum type (§2 scoped values).
        ((member-access)
         (let* ((base (cadr expr))
                (raw-field (caddr expr))
                (field (if (symbol? raw-field) (symbol->string raw-field) raw-field))
                (base-name (and (pair? base) (eq? (car base) 'id)
                                (let ((n (cadr base)))
                                  (if (symbol? n) (symbol->string n) n))))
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
            ;; Enum type: T.value — return the ordinal of value in T,
            ;; OR the represents encoding if a _repr type exists.
            ;; When the enum has a represents type with explicit encoding,
            ;; the encoding value is the hardware value (e.g., opcode 32
            ;; for OP_LB), not the ordinal position (17).
            ((and ir (pair? ir) (eq? (car ir) 'type-def)
                  (pair? (caddr ir)) (eq? (car (caddr ir)) 'enum-type))
             (let* ((enum-ty (caddr ir))
                    (vals (cdr enum-ty))
                    ;; Check for a _repr represents type
                    (repr-name (let ((len (string-length base-name)))
                                 (if (and (> len 5)
                                          (string=? (substring base-name (- len 5) len)
                                                    "_enum"))
                                     (string-append (substring base-name 0 (- len 5))
                                                    "_repr")
                                     #f)))
                    (repr-def (and repr-name (env-lookup env repr-name)))
                    (repr-ty (and repr-def (pair? repr-def)
                                  (eq? (car repr-def) 'type-def)
                                  (pair? (caddr repr-def))
                                  (eq? (car (caddr repr-def)) 'represents-type)
                                  (caddr repr-def)))
                    (repr-enc (and repr-ty (>= (length repr-ty) 3)
                                   (caddr repr-ty)))
                    (explicit-pairs
                     (and repr-enc (pair? repr-enc)
                          (eq? (car repr-enc) 'encoding-explicit)
                          (cdr repr-enc))))
               ;; Look up the field in the encoding table if available
               (if explicit-pairs
                   ;; Use the explicit encoding value
                   (let find-enc ((pairs explicit-pairs))
                     (cond
                      ((null? pairs)
                       ;; Encoding not found — fall back to ordinal
                       (let find ((vs vals) (idx 0))
                         (cond ((null? vs) 0)
                               ((string=? (car vs) field) idx)
                               (else (find (cdr vs) (+ idx 1))))))
                      ((string=? (let ((k (car (car pairs))))
                                   ;; Strip qualified prefix: "T.value" → "value"
                                   (let ((dot (let scan ((i (- (string-length k) 1)))
                                               (cond ((< i 0) #f)
                                                     ((char=? (string-ref k i) #\.) i)
                                                     (else (scan (- i 1)))))))
                                     (if dot (substring k (+ dot 1) (string-length k)) k)))
                                 field)
                       (cadr (car pairs)))  ;; encoding value
                      (else (find-enc (cdr pairs)))))
                   ;; No represents type — use ordinal
                   (let find ((vs vals) (idx 0))
                     (cond
                      ((null? vs)
                       (elab-error (string-append
                        "Semantic error: '" field "' is not a value of enum type '"
                        base-name "'."))
                       0)
                      ((string=? (car vs) field) idx)
                      (else (find (cdr vs) (+ idx 1))))))))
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

        ((+)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b)) (+ a b)
               `(+ ,a ,b))))

        ;; Minus: unary (was neg) or binary (was sub)
        ((-)
         (if (= (length (cdr expr)) 1)
             ;; unary minus (was neg)
             (let ((a (eval-const (cadr expr) env)))
               (if (number? a) (- a) `(- ,a)))
             ;; binary minus (was sub)
             (let ((a (eval-const (cadr expr) env))
                   (b (eval-const (caddr expr) env)))
               (if (and (number? a) (number? b)) (- a b)
                   `(- ,a ,b)))))

        ((*)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b)) (* a b)
               `(* ,a ,b))))

        ((/)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b))
               (if (= b 0)
                   (begin
                     (elab-error "Semantic error: division by zero in constant expression.")
                     0)
                   (quotient a b))
               `(/ ,a ,b))))

        ((%)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b))
               (if (= b 0)
                   (begin
                     (elab-error "Semantic error: division by zero in constant expression.")
                     0)
                   (remainder a b))
               `(% ,a ,b))))

        ;; Exponentiation (** / pow)
        ((** pow)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b)) (expt a b)
               `(,tag ,a ,b))))

        ;; Unary plus (identity)
        ((pos)
         (let ((a (eval-const (cadr expr) env)))
           (if (number? a) a `(pos ,a))))

        ;; Logical NOT and bitwise NOT (~ / bit-not)
        ;; Unified: boolean operand → logical NOT, integer → bitwise NOT
        ((not)
         (let ((a (eval-const (cadr expr) env)))
           (cond
            ((boolean? a) (not a))
            ((number? a) (- -1 a))  ;; ~a = -1 - a
            (else `(not ,a)))))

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
        ((&)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b))
               (bitwise-and a b)
               `(& ,a ,b))))

        ;; Bitwise OR (|)
        ((|)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b))
               (bitwise-ior a b)
               `(| ,a ,b))))

        ;; Bitwise XOR (^ / xor)
        ((^ xor)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b))
               (bitwise-xor a b)
               `(,tag ,a ,b))))

        ((==)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b)) (= a b)
               `(== ,a ,b))))

        ;; Not equal (!=, #)
        ((!=)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b)) (not (= a b))
               `(!= ,a ,b))))

        ((<)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b)) (< a b)
               `(< ,a ,b))))

        ((>)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b)) (> a b)
               `(> ,a ,b))))

        ((<=)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b)) (<= a b)
               `(<= ,a ,b))))

        ((>=)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b)) (>= a b)
               `(>= ,a ,b))))

        ;; Left shift (<< / shl)
        ((<< shl)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b))
               (arithmetic-shift a b)
               `(,tag ,a ,b))))

        ;; Right shift (>> / shr)
        ((>> shr)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b))
               (arithmetic-shift a (- b))
               `(,tag ,a ,b))))

        ;; Bit range extraction
        ((bits)
         (let ((base (eval-const (cadr expr) env))
               (hi (eval-const (caddr expr) env))
               (lo (eval-const (cadddr expr) env)))
           `(bits ,base ,hi ,lo)))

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

        ;; apply: evaluate procedure call
        ((apply)
         (let* ((proc-expr (cadr expr))
                (proc-name (if (and (pair? proc-expr) (eq? (car proc-expr) 'id))
                               (let ((n (cadr proc-expr)))
                                 (if (symbol? n) (symbol->string n) n))
                               (if (string? proc-expr) proc-expr "")))
                (actuals (cddr expr))
                (n-actuals (length actuals))
                (proc-def (if (> (string-length proc-name) 0)
                              (env-lookup env proc-name)
                              #f)))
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
           `(apply ,proc-expr ,@(map (lambda (a) (eval-const a env)) actuals))))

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


