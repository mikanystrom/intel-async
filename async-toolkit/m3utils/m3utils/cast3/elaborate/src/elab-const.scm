; elab-const.scm — Elaboration-time constant evaluation
; Depends on: elab-util.scm, types.scm, env.scm
;; ===================================================================
;; Constant expression evaluator
;; ===================================================================
;;
;; Evaluates elaboration-time expressions to concrete values.
;; Returns a Scheme number/boolean/string, or the original sexp
;; if it cannot be reduced.

;; ===================================================================
;; Node accessors for structured S-expression nodes
;; ===================================================================
;;
;; Generic:
;;   (node-tag x)           ≡ (car x)        — tag symbol of any node
;;
;; Predicates:
;;   (const-def? x)         ≡ (and (pair? x) (eq? (car x) 'const-def))
;;   (type-def? x)          ≡ (and (pair? x) (eq? (car x) 'type-def))
;;   (func-def? x)          ≡ (and (pair? x) (eq? (car x) 'func-def))
;;   (module-node? x)       ≡ (and (pair? x) (eq? (car x) 'module))
;;   (id? x)            ≡ (and (pair? x) (eq? (car x) 'id))      [also in elab-util]
;;   (formals-node? x)      ≡ (and (pair? x) (eq? (car x) 'formals))
;;   (generic-node? x)      ≡ (and (pair? x) (memq (car x) '(generic-interface generic-module)))
;;   (type-opaque? x)       ≡ (and (pair? x) (eq? (car x) 'type-opaque))
;;   (encoding-explicit? x) ≡ (and (pair? x) (eq? (car x) 'encoding-explicit))
;;   (represents-type? x)   ≡ (and (pair? x) (eq? (car x) 'represents-type))
;;
;; Field accessors — node structure shown in comment:
;;   (enum-val TYPE INT):
;;     (get-enum-val-value x)       ≡ (caddr x)
;;
;;   (id NAME):
;;     (get-id-name x)              ≡ (cadr x)     [defined in elab-util.scm]
;;
;;   (qualified INTF MEMBER):
;;     (get-qualified-intf x)       ≡ (cadr x)
;;     (get-qualified-member x)     ≡ (caddr x)
;;
;;   (inst-qualified INTF ACTUALS MEMBER):
;;     (get-inst-qualified-intf x)    ≡ (cadr x)
;;     (get-inst-qualified-actuals x) ≡ (caddr x)
;;     (get-inst-qualified-member x)  ≡ (cadddr x)
;;
;;   (instantiated INTF ACTUALS):
;;     (get-instantiated-intf x)    ≡ (cadr x)
;;     (get-instantiated-actuals x) ≡ (caddr x)
;;
;;   (member-access BASE FIELD):
;;     (get-member-access-base x)   ≡ (cadr x)
;;     (get-member-access-field x)  ≡ (caddr x)
;;
;;   (const-def NAME EXPR):
;;     (get-const-def-name x)       ≡ (cadr x)
;;     (get-const-def-expr x)       ≡ (caddr x)
;;
;;   (type-def NAME TYPE):
;;     (get-type-def-name x)        ≡ (cadr x)
;;     (get-type-def-type x)        ≡ (caddr x)
;;
;;   (func-def NAME FORMALS RET BODY):
;;     (get-func-def-formals x)     ≡ (caddr x)
;;
;;   (formals FORMAL...):
;;     (get-formals-list x)         ≡ (cdr x)
;;
;;   (apply PROC ACTUALS...):
;;     (get-apply-proc x)           ≡ (cadr x)
;;     (get-apply-actuals x)        ≡ (cddr x)
;;
;;   (bits EXPR HI LO):
;;     (get-bits-expr x)            ≡ (cadr x)
;;     (get-bits-hi x)              ≡ (caddr x)
;;     (get-bits-lo x)              ≡ (cadddr x)
;;
;;   (val N TYPE):
;;     (get-val-n x)                ≡ (cadr x)
;;     (get-val-type x)             ≡ (caddr x)
;;
;;   (named-arg NAME VAL):
;;     (get-named-arg-val x)        ≡ (caddr x)   [defined in elab-util.scm]
;;
;;   Binary ops (OP LHS RHS):
;;     (get-binop-lhs x)            ≡ (cadr x)
;;     (get-binop-rhs x)            ≡ (caddr x)
;;
;;   Unary ops (OP ARG):
;;     (get-unop-arg x)             ≡ (cadr x)
;;
;;   (enum-type VAL...):
;;     (get-enum-type-vals x)       ≡ (cdr x)
;;
;;   (encoding-explicit PAIR...):
;;     (get-encoding-explicit-pairs x) ≡ (cdr x)
;;
;;   (represents-type BASE ENCODING):
;;     (get-represents-encoding x)  ≡ (caddr x)

;; --- Predicates ---

(define (const-def? x)
  (and (pair? x) (eq? (car x) 'const-def)))

(define (type-def? x)
  (and (pair? x) (eq? (car x) 'type-def)))

(define (func-def? x)
  (and (pair? x) (eq? (car x) 'func-def)))

(define (module-node? x)
  (and (pair? x) (eq? (car x) 'module)))

(define (id? x)
  (and (pair? x) (eq? (car x) 'id)))

(define (formals-node? x)
  (and (pair? x) (eq? (car x) 'formals)))

(define (generic-node? x)
  (and (pair? x) (memq (car x) '(generic-interface generic-module))))

(define (type-opaque? x)
  (and (pair? x) (eq? (car x) 'type-opaque)))

(define (encoding-explicit? x)
  (and (pair? x) (eq? (car x) 'encoding-explicit)))

(define (represents-type? x)
  (and (pair? x) (eq? (car x) 'represents-type)))

;; --- Generic accessor ---

(define (node-tag x) (car x))

;; --- Field accessors ---

(define (get-id-name x) (cadr x))

(define (get-named-arg-val x) (caddr x))

(define (get-enum-val-value x) (caddr x))

(define (get-qualified-intf x) (cadr x))
(define (get-qualified-member x) (caddr x))

(define (get-inst-qualified-intf x) (cadr x))
(define (get-inst-qualified-actuals x) (caddr x))
(define (get-inst-qualified-member x) (cadddr x))

(define (get-instantiated-intf x) (cadr x))
(define (get-instantiated-actuals x) (caddr x))

(define (get-member-access-base x) (cadr x))
(define (get-member-access-field x) (caddr x))

(define (get-const-def-name x) (cadr x))
(define (get-const-def-expr x) (caddr x))

(define (get-type-def-name x) (cadr x))
(define (get-type-def-type x) (caddr x))

(define (get-func-def-formals x) (caddr x))

(define (get-formals-list x) (cdr x))

(define (get-apply-proc x) (cadr x))
(define (get-apply-actuals x) (cddr x))

(define (get-bits-expr x) (cadr x))
(define (get-bits-hi x) (caddr x))
(define (get-bits-lo x) (cadddr x))

(define (get-val-n x) (cadr x))
(define (get-val-type x) (caddr x))

(define (get-binop-lhs x) (cadr x))
(define (get-binop-rhs x) (caddr x))

(define (get-unop-arg x) (cadr x))

(define (get-enum-type-vals x) (cdr x))

(define (get-encoding-explicit-pairs x) (cdr x))

(define (get-represents-encoding x) (caddr x))

;; ===================================================================

(define (eval-const expr env)
  (cond
   ((number? expr) expr)
   ((boolean? expr) expr)
   ((string? expr) expr)

   ((not (pair? expr)) expr)

   (else
    (let ((tag (node-tag expr)))
      (case tag

        ;; Set-literal: return as-is (not a scalar constant)
        ((set-literal) expr)

        ;; Enum value: (enum-val <enum-type> <integer>) → integer
        ((enum-val) (get-enum-val-value expr))

        ((id)
         (let* ((raw-name (get-id-name expr))
                (name (if (symbol? raw-name) (symbol->string raw-name) raw-name))
                (v (env-lookup env name)))
           (if v
               (cond
                ((const-def? v)
                 (eval-const (get-const-def-expr v) env))
                ((number? v) v)
                ((boolean? v) v)
                ;; Interface/generic used as value — error
                ((or (interface-record? v) (generic-node? v))
                 (elab-error (string-append
                  "Semantic error: '" name
                  "' is an interface, not a value. "
                  "Cannot use an interface parameter as a value."))
                 0)
                ;; Module used as value — error
                ((module-node? v)
                 (elab-error (string-append
                  "Type error: '" name "' is a module, not a value."))
                 0)
                (else v))
               expr)))

        ((qualified)
         (let ((v (env-lookup-qualified env (get-qualified-intf expr)
                                            (get-qualified-member expr))))
           (if v
               (if (const-def? v)
                   (eval-const (get-const-def-expr v) env)
                   (if (number? v) v
                       (if (boolean? v) v v)))
               expr)))

        ;; inst-qualified: G(args).member — instantiate generic, look up member
        ((inst-qualified)
         (let* ((intf-name (get-inst-qualified-intf expr))
                (actuals-sexp (get-inst-qualified-actuals expr))
                (member-name (get-inst-qualified-member expr)))
           ;; Try direct qualified lookup first
           (let ((v (env-lookup-qualified env intf-name member-name)))
             (if v
                 (if (const-def? v)
                     (eval-const (get-const-def-expr v) env)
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
         (let* ((intf-name (get-instantiated-intf expr))
                (actuals-sexp (get-instantiated-actuals expr)))
           ;; Look up the interface and return it — primarily used
           ;; as an interface-param actual
           (let ((ir (env-lookup env intf-name)))
             (if ir ir expr))))

        ;; member-access: parser emits (member-access (id I) c)
        ;; for the qualified-name syntax I.c.  Try resolving the base
        ;; as an interface-record; if found, look up the member.
        ;; Also handles T.value where T is an enum type (§2 scoped values).
        ((member-access)
         (let* ((base (get-member-access-base expr))
                (raw-field (get-member-access-field expr))
                (field (if (symbol? raw-field) (symbol->string raw-field) raw-field))
                (base-name (and (id? base)
                                (let ((n (get-id-name base)))
                                  (if (symbol? n) (symbol->string n) n))))
                (ir (and base-name (env-lookup env base-name))))
           (cond
            ;; Interface-record: qualified constant/type access
            ((and ir (interface-record? ir))
             (let ((member (interface-record-lookup ir field)))
               (cond
                 ((and member (const-def? member))
                  (eval-const (get-const-def-expr member) env))
                 ((and member (number? member)) member)
                 ((and member (boolean? member)) member)
                 ;; Type-def: return the type-def itself so chained
                 ;; access (Intf.EnumType.Value) can resolve it.
                 ((and member (pair? member)
                       (or (type-def? member) (type-opaque? member)))
                  member)
                 (else expr))))
            ;; Enum type: T.value — return the ordinal of value in T,
            ;; OR the represents encoding if a _repr type exists.
            ;; When the enum has a represents type with explicit encoding,
            ;; the encoding value is the hardware value (e.g., opcode 32
            ;; for OP_LB), not the ordinal position (17).
            ((and ir (type-def? ir)
                  (pair? (get-type-def-type ir))
                  (eq? (node-tag (get-type-def-type ir)) 'enum-type))
             (let* ((enum-ty (get-type-def-type ir))
                    (vals (get-enum-type-vals enum-ty))
                    ;; Check for a _repr represents type
                    (repr-name (let ((len (string-length base-name)))
                                 (if (and (> len 5)
                                          (string=? (substring base-name (- len 5) len)
                                                    "_enum"))
                                     (string-append (substring base-name 0 (- len 5))
                                                    "_repr")
                                     #f)))
                    (repr-def (and repr-name (env-lookup env repr-name)))
                    (repr-ty (and repr-def (type-def? repr-def)
                                  (pair? (get-type-def-type repr-def))
                                  (represents-type? (get-type-def-type repr-def))
                                  (get-type-def-type repr-def)))
                    (repr-enc (and repr-ty (>= (length repr-ty) 3)
                                   (get-represents-encoding repr-ty)))
                    (explicit-pairs
                     (and repr-enc (encoding-explicit? repr-enc)
                          (get-encoding-explicit-pairs repr-enc))))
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
                    (inner (if (and (type-def? base-val)
                                    (>= (length base-val) 3))
                               (get-type-def-type base-val)
                               base-val)))
               (if (and (pair? inner) (eq? (node-tag inner) 'enum-type))
                   (let find ((vs (get-enum-type-vals inner)) (idx 0))
                     (cond
                      ((null? vs) expr)
                      ((string=? (car vs) field) idx)
                      (else (find (cdr vs) (+ idx 1)))))
                   expr)))
            (else expr))))

        ((+)
         (let ((a (eval-const (get-binop-lhs expr) env))
               (b (eval-const (get-binop-rhs expr) env)))
           (if (and (number? a) (number? b)) (+ a b)
               `(+ ,a ,b))))

        ;; Minus: unary (was neg) or binary (was sub)
        ((-)
         (if (= (length (cdr expr)) 1)
             ;; unary minus (was neg)
             (let ((a (eval-const (get-unop-arg expr) env)))
               (if (number? a) (- a) `(- ,a)))
             ;; binary minus (was sub)
             (let ((a (eval-const (get-binop-lhs expr) env))
                   (b (eval-const (get-binop-rhs expr) env)))
               (if (and (number? a) (number? b)) (- a b)
                   `(- ,a ,b)))))

        ((*)
         (let ((a (eval-const (get-binop-lhs expr) env))
               (b (eval-const (get-binop-rhs expr) env)))
           (if (and (number? a) (number? b)) (* a b)
               `(* ,a ,b))))

        ((/)
         (let ((a (eval-const (get-binop-lhs expr) env))
               (b (eval-const (get-binop-rhs expr) env)))
           (if (and (number? a) (number? b))
               (if (= b 0)
                   (begin
                     (elab-error "Semantic error: division by zero in constant expression.")
                     0)
                   (quotient a b))
               `(/ ,a ,b))))

        ((%)
         (let ((a (eval-const (get-binop-lhs expr) env))
               (b (eval-const (get-binop-rhs expr) env)))
           (if (and (number? a) (number? b))
               (if (= b 0)
                   (begin
                     (elab-error "Semantic error: division by zero in constant expression.")
                     0)
                   (remainder a b))
               `(% ,a ,b))))

        ;; Exponentiation (** / pow)
        ((** pow)
         (let ((a (eval-const (get-binop-lhs expr) env))
               (b (eval-const (get-binop-rhs expr) env)))
           (if (and (number? a) (number? b)) (expt a b)
               `(,tag ,a ,b))))

        ;; Unary plus (identity)
        ((pos)
         (let ((a (eval-const (get-unop-arg expr) env)))
           (if (number? a) a `(pos ,a))))

        ;; Logical NOT and bitwise NOT (~ / bit-not)
        ;; Unified: boolean operand → logical NOT, integer → bitwise NOT
        ((not)
         (let ((a (eval-const (get-unop-arg expr) env)))
           (cond
            ((boolean? a) (not a))
            ((number? a) (- -1 a))  ;; ~a = -1 - a
            (else `(not ,a)))))

        ;; Logical short-circuit AND (&&): bool x bool -> bool
        ;; New tag is && — accept old 'and for backward compat with parser.
        ((&& and)
         (let ((a (eval-const (get-binop-lhs expr) env)))
           (cond
            ((eq? a #f) #f)  ;; short-circuit
            ((eq? a #t) (eval-const (get-binop-rhs expr) env))
            (else
             (let ((b (eval-const (get-binop-rhs expr) env)))
               (if (and (boolean? a) (boolean? b))
                   (and a b)
                   `(,tag ,a ,b)))))))

        ;; Logical short-circuit OR (||): bool x bool -> bool
        ;; New tag is || — accept old 'or for backward compat with parser.
        ((|| or)
         (let ((a (eval-const (get-binop-lhs expr) env)))
           (cond
            ((eq? a #t) #t)  ;; short-circuit
            ((eq? a #f) (eval-const (get-binop-rhs expr) env))
            (else
             (let ((b (eval-const (get-binop-rhs expr) env)))
               (if (and (boolean? a) (boolean? b))
                   (or a b)
                   `(,tag ,a ,b)))))))

        ;; Bitwise AND (&)
        ((&)
         (let ((a (eval-const (get-binop-lhs expr) env))
               (b (eval-const (get-binop-rhs expr) env)))
           (if (and (number? a) (number? b))
               (bitwise-and a b)
               `(& ,a ,b))))

        ;; Bitwise OR (|)
        ((|)
         (let ((a (eval-const (get-binop-lhs expr) env))
               (b (eval-const (get-binop-rhs expr) env)))
           (if (and (number? a) (number? b))
               (bitwise-ior a b)
               `(| ,a ,b))))

        ;; Bitwise XOR (^ / xor)
        ((^ xor)
         (let ((a (eval-const (get-binop-lhs expr) env))
               (b (eval-const (get-binop-rhs expr) env)))
           (if (and (number? a) (number? b))
               (bitwise-xor a b)
               `(,tag ,a ,b))))

        ((==)
         (let ((a (eval-const (get-binop-lhs expr) env))
               (b (eval-const (get-binop-rhs expr) env)))
           (if (and (number? a) (number? b)) (= a b)
               `(== ,a ,b))))

        ;; Not equal (!=, #)
        ((!=)
         (let ((a (eval-const (get-binop-lhs expr) env))
               (b (eval-const (get-binop-rhs expr) env)))
           (if (and (number? a) (number? b)) (not (= a b))
               `(!= ,a ,b))))

        ((<)
         (let ((a (eval-const (get-binop-lhs expr) env))
               (b (eval-const (get-binop-rhs expr) env)))
           (if (and (number? a) (number? b)) (< a b)
               `(< ,a ,b))))

        ((>)
         (let ((a (eval-const (get-binop-lhs expr) env))
               (b (eval-const (get-binop-rhs expr) env)))
           (if (and (number? a) (number? b)) (> a b)
               `(> ,a ,b))))

        ((<=)
         (let ((a (eval-const (get-binop-lhs expr) env))
               (b (eval-const (get-binop-rhs expr) env)))
           (if (and (number? a) (number? b)) (<= a b)
               `(<= ,a ,b))))

        ((>=)
         (let ((a (eval-const (get-binop-lhs expr) env))
               (b (eval-const (get-binop-rhs expr) env)))
           (if (and (number? a) (number? b)) (>= a b)
               `(>= ,a ,b))))

        ;; Left shift (<< / shl)
        ((<< shl)
         (let ((a (eval-const (get-binop-lhs expr) env))
               (b (eval-const (get-binop-rhs expr) env)))
           (if (and (number? a) (number? b))
               (arithmetic-shift a b)
               `(,tag ,a ,b))))

        ;; Right shift (>> / shr)
        ((>> shr)
         (let ((a (eval-const (get-binop-lhs expr) env))
               (b (eval-const (get-binop-rhs expr) env)))
           (if (and (number? a) (number? b))
               (arithmetic-shift a (- b))
               `(,tag ,a ,b))))

        ;; Bit range extraction
        ((bits)
         (let ((base (eval-const (get-bits-expr expr) env))
               (hi (eval-const (get-bits-hi expr) env))
               (lo (eval-const (get-bits-lo expr) env)))
           `(bits ,base ,hi ,lo)))

        ;; Postfix increment: returns old value, mutates designator
        ;; Not foldable at elaboration time (mutates state).
        ((post-inc)
         `(post-inc ,(eval-const (get-unop-arg expr) env)))

        ;; Postfix decrement: returns old value, mutates designator
        ((post-dec)
         `(post-dec ,(eval-const (get-unop-arg expr) env)))

        ;; bitsize / bytesize on a type expression
        ((bitsize)
         (let ((ty (resolve-type (get-unop-arg expr) env)))
           (if (string-type? ty)
               (elab-error "Type error: bitsize(string) is undefined. String type has no fixed bit width."))
           (let ((bs (bitsize ty)))
             (if bs bs `(bitsize ,ty)))))

        ((bytesize)
         (let ((ty (resolve-type (get-unop-arg expr) env)))
           (if (string-type? ty)
               (elab-error "Type error: bytesize(string) is undefined. String type has no fixed bit width."))
           (let ((bs (bytesize ty)))
             (if bs bs `(bytesize ,ty)))))

        ;; first / last on a type
        ((first)
         (let ((ty (resolve-type (get-unop-arg expr) env)))
           (cond ((nat-type? ty) (range-lo ty))
                 ((int-type? ty) (range-lo ty))
                 ((enum-type? ty) 0)
                 (else `(first ,ty)))))

        ((last)
         (let ((ty (resolve-type (get-unop-arg expr) env)))
           (cond ((nat-type? ty) (range-hi ty))
                 ((int-type? ty) (range-hi ty))
                 ((enum-type? ty) (- (enum-count ty) 1))
                 (else `(last ,ty)))))

        ;; named-arg: (named-arg "name" value) — evaluate the value
        ((named-arg)
         (eval-const (get-named-arg-val expr) env))

        ;; apply: evaluate procedure call
        ((apply)
         (let* ((proc-expr (get-apply-proc expr))
                (proc-name (if (id? proc-expr)
                               (let ((n (get-id-name proc-expr)))
                                 (if (symbol? n) (symbol->string n) n))
                               (if (string? proc-expr) proc-expr "")))
                (actuals (get-apply-actuals expr))
                (n-actuals (length actuals))
                (proc-def (if (> (string-length proc-name) 0)
                              (env-lookup env proc-name)
                              #f)))
           ;; #13: check arg count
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
           ;; Return unevaluated call (can't fold at this stage)
           `(apply ,proc-expr ,@(map (lambda (a) (eval-const a env)) actuals))))

        ;; ----- Type operations (§13 of manual) -----

        ;; succ(e) — next value of ordinal type.
        ;; At elaboration time, fold constants: succ(N) = N+1.
        ((succ)
         (let ((v (eval-const (get-unop-arg expr) env)))
           (if (number? v) (+ v 1) `(succ ,v))))

        ;; pred(e) — previous value of ordinal type.
        ((pred)
         (let ((v (eval-const (get-unop-arg expr) env)))
           (if (number? v) (- v 1) `(pred ,v))))

        ;; ord(e) — ordinal position of enum value.
        ;; Enum values are already integers at elaboration time
        ;; (registered via enum encoding tables), so ord is identity.
        ((ord)
         (eval-const (get-unop-arg expr) env))

        ;; val(n, T) — the ordinal-n value of type T.
        ;; For enum types: position-n value's encoding.
        ;; For integer types: identity (the integer IS the value).
        ((val)
         (let ((n (eval-const (get-val-n expr) env))
               (ty (resolve-type (get-val-type expr) env)))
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
         (eval-const (get-unop-arg expr) env))

        ;; abstract(e) — abstract view of a concrete value.
        ;; Identity at elaboration time (the abstraction function
        ;; alpha is applied semantically, not computationally).
        ((abstract)
         (eval-const (get-unop-arg expr) env))

        ;; decode(e, T) — decode encoded representation back to
        ;; logical type.  Identity at elaboration time.
        ((decode)
         (eval-const (get-unop-arg expr) env))

        ;; b2i(e) — boolean to integer: true → 1, false → 0.
        ((b2i)
         (let ((v (eval-const (get-unop-arg expr) env)))
           (cond
            ((eq? v #t) 1)
            ((eq? v #f) 0)
            (else `(b2i ,v)))))

        ;; i2b(e) — integer to boolean: 0 → false, nonzero → true.
        ((i2b)
         (let ((v (eval-const (get-unop-arg expr) env)))
           (cond
            ((and (number? v) (= v 0)) #f)
            ((number? v) #t)
            (else `(i2b ,v)))))

        ;; log2(e) — ceiling log base 2.
        ((log2)
         (let ((v (eval-const (get-unop-arg expr) env)))
           (if (and (number? v) (> v 0))
               (ceiling-log2 v)
               `(log2 ,v))))

        ;; Anything else — try to recurse
        (else expr))))))


