;; cast3c-adapter.scm — S-expression adapter: CHP-3 flat-design → cspc format
;;
;; Converts the elaborated flat-design S-expression from the CAST-3
;; parser/elaborator into the internal format that cspc's 9-pass
;; compilation pipeline expects.
;;
;; Usage:
;;   (load "cast3c-adapter.scm")
;;   (define cspc-body (chp3-to-cspc chp-sexp))
;;   ;; cspc-body is now in cspc's (sequence ...) format
;;
;; The adapter handles:
;;   - Statement conversion (seq→sequence, par→parallel, sel→if, etc.)
;;   - Expression conversion (ident→id, int-lit→number, add→+, etc.)
;;   - Type conversion (nat-sugar-type→integer, bits-type→integer, etc.)
;;   - Variable declaration conversion (var-decl→var1 with decl1)
;;
;; IMPORTANT: All conversion functions are prefixed cast3c- to avoid
;; name collisions with cspc's own convert-stmt, convert-expr,
;; convert-type, and convert-port, which are loaded later by cast3c.scm.
;;
;; April 15, 2026 — Agent D

;; ===================================================================
;; -1. Polyfills for standalone mscheme (not needed inside cast3c M3 binary)
;; ===================================================================

;; filter: not built into standalone mscheme but provided by SchemeStubs
;; in the M3-compiled cast3c binary.  Safe to redefine unconditionally.
(define (filter pred lst)
  (cond ((null? lst) '())
        ((pred (car lst)) (cons (car lst) (filter pred (cdr lst))))
        (else (filter pred (cdr lst)))))

;; ===================================================================
;; 0. Bit-width helper (fallback if not loaded from cast3c-driver.scm)
;; ===================================================================

;; Evaluate a compile-time arithmetic expression to a number.
;; Handles both old format (add a b), (int-lit N) and new format
;; (+ a b), bare numbers.
;; Returns #f if expression contains unresolvable symbols.
(define (cast3c-eval-width-expr expr)
  (cond
   ((number? expr) expr)
   ((not (pair? expr)) #f)
   ;; Old format (int-lit N) / (hex-lit N) — kept for backward compat
   ((eq? (car expr) 'int-lit) (cadr expr))
   ((eq? (car expr) 'hex-lit) (cadr expr))
   ;; New format: symbolic operators
   ((memq (car expr) '(+ add))
    (let ((a (cast3c-eval-width-expr (cadr expr)))
          (b (cast3c-eval-width-expr (caddr expr))))
      (if (and a b) (+ a b) #f)))
   ((memq (car expr) '(- sub))
    (let ((a (cast3c-eval-width-expr (cadr expr)))
          (b (cast3c-eval-width-expr (caddr expr))))
      (if (and a b) (- a b) #f)))
   ((memq (car expr) '(* mul))
    (let ((a (cast3c-eval-width-expr (cadr expr)))
          (b (cast3c-eval-width-expr (caddr expr))))
      (if (and a b) (* a b) #f)))
   ((memq (car expr) '(<< lshift))
    (let ((a (cast3c-eval-width-expr (cadr expr)))
          (b (cast3c-eval-width-expr (caddr expr))))
      (if (and a b) (arithmetic-shift a b) #f)))
   (else #f)))

;; cast3c-type-bit-width extracts the integer width from a CHP-3
;; type S-expression.  Always defined here; cast3c-driver.scm may
;; override with a more complete version.
(define (cast3c-type-bit-width ty)
  (cond
    ((not (pair? ty)) 32)
    ;; New format: (integer CONST? SIGNED? WIDTH INTERVAL)
    ;; Width may be a number, () for unbounded, or an expression.
    ((eq? (car ty) 'integer)
     (let ((width (cadddr ty)))
       (cond
        ((number? width) width)
        ((null? width) 'unbounded)
        ((pair? width) (or (cast3c-eval-width-expr width) 32))
        (else 32))))
    ;; New format: (boolean #f) → 1 bit
    ((eq? (car ty) 'boolean) 1)
    ;; New format: (string #f) → unbounded
    ((eq? (car ty) 'string) 'unbounded)
    ;; Old format — kept for backward compat
    ((memq (car ty) '(nat-sugar-type bits-type sbits-type int-sugar-type))
     (let ((w (cadr ty)))
       (cond
        ((number? w) w)
        ((and (pair? w) (eq? (car w) 'int-lit)) (cadr w))
        ;; Expression width: try to evaluate arithmetic
        ((pair? w) (cast3c-eval-width-expr w))
        (else 32))))
    ((eq? (car ty) 'nat-type)
     (let ((hi (caddr ty)))
       (if (number? hi) (cast3c-ceiling-log2 (+ hi 1)) 32)))
    ((eq? (car ty) 'bool-type) 1)
    ((eq? (car ty) 'nil-type) 0)
    ;; Unbounded types: return 'unbounded sentinel
    ((eq? (car ty) 'nat-unbounded) 'unbounded)
    ((eq? (car ty) 'int-unbounded) 'unbounded)
    ((eq? (car ty) 'string-type) 'unbounded)
    ;; int-type with no upper bound
    ((and (eq? (car ty) 'int-type)
          (or (null? (caddr ty)) (not (number? (caddr ty)))))
     'unbounded)
    (else 32)))

;; ===================================================================
;; 1. Expression conversion: CHP-3 expressions → cspc expressions
;; ===================================================================

;; CHP-3 expressions use named operators (add, sub, eq, etc.)
;; cspc expressions use symbolic operators (+, -, ==, etc.)

(define (cast3c-convert-expr expr)
  (cond
    ;; Atoms: bare numbers, booleans, strings are already in new format
    ((number? expr) expr)
    ((boolean? expr) (if expr 1 0))
    ((string? expr) expr)
    ((not (pair? expr)) expr)
    ((null? expr) expr)

    ;; New format: (id x) with symbol — already cspc format, pass through
    ((eq? (car expr) 'id) expr)

    ;; Old format: Identifiers: (ident "x") → (id x)
    ((eq? (car expr) 'ident)
     (let ((n (cadr expr)))
       (list 'id (if (symbol? n) n (string->symbol n)))))

    ;; Qualified identifiers: (qualified "Mod" "name") → (id Mod.name)
    ((eq? (car expr) 'qualified)
     (list 'id (string->symbol
                (string-append (cadr expr) "." (caddr expr)))))

    ;; Instantiated name: (instantiated "Gen" (actuals ...))
    ;; In expression context, this is a generic reference.  Convert to
    ;; a dotted id; the elaborator resolves instantiation before cspc.
    ((eq? (car expr) 'instantiated)
     (list 'id (string->symbol (cadr expr))))

    ;; Inst-qualified name: (inst-qualified "Gen" (actuals ...) "T")
    ;; Generic instantiation + member access.  Convert to dotted id.
    ((eq? (car expr) 'inst-qualified)
     (list 'id (string->symbol
                (string-append (cadr expr) "." (cadddr expr)))))

    ;; Old format: Integer literals: (int-lit N) → N
    ((eq? (car expr) 'int-lit)
     (cadr expr))

    ;; Old format: Hex literals: (hex-lit N) → N
    ((eq? (car expr) 'hex-lit)
     (cadr expr))

    ;; Old format: Boolean literals: (bool-lit #t) → 1, (bool-lit #f) → 0.
    ((eq? (car expr) 'bool-lit)
     (if (cadr expr) 1 0))

    ;; Old format: String literals: (string-lit "s") → "s"
    ((eq? (car expr) 'string-lit)
     (cadr expr))

    ;; New format: binary ops already in cspc symbolic form — pass through
    ;; with recursive conversion of operands
    ((memq (car expr) '(+ - * / % ** == != < > <= >= & | ^ << >> || &&))
     (cons (car expr) (map cast3c-convert-expr (cdr expr))))

    ;; New format: (apply f args...) — already cspc format, recurse
    ((eq? (car expr) 'apply)
     (cons 'apply (map cast3c-convert-expr (cdr expr))))

    ;; New format: (member-access e f) — already cspc format, recurse base
    ((eq? (car expr) 'member-access)
     (let* ((base-raw (cadr expr))
            (field-sym (caddr expr))
            (field-str (if (symbol? field-sym) (symbol->string field-sym) field-sym))
            ;; Check if base is (id Name) — qualified ref
            (base-name (if (and (pair? base-raw) (eq? (car base-raw) 'id))
                           (let ((n (cadr base-raw)))
                             (if (symbol? n) (symbol->string n) n))
                           #f))
            ;; 1. Enum type qualified access: T.value
            (enum-val (if base-name
                          (cast3c-enum-lookup base-name field-str)
                          #f)))
       (if enum-val
           enum-val
           (let* ((iface-entry (if base-name
                                   (assoc base-name *cast3c-iface-constants*)
                                   #f))
                  (const-val (or (if iface-entry
                                    (let ((cv (assoc field-str (cdr iface-entry))))
                                      (if cv (cdr cv) #f))
                                    #f)
                                 (let ((cv (assoc field-str *cast3c-constants*)))
                                   (if cv (cdr cv) #f)))))
             (if const-val
                 (if (number? const-val) const-val
                     (cast3c-convert-expr const-val))
                 (list 'member-access (cast3c-convert-expr base-raw) field-sym))))))

    ;; New format: (bits e hi lo) — already cspc format, recurse
    ((eq? (car expr) 'bits)
     (list 'bits (cast3c-convert-expr (cadr expr))
           (cast3c-convert-expr (caddr expr))
           (cast3c-convert-expr (cadddr expr))))

    ;; New format: (not x) — already cspc format, recurse
    ;; (also handles old 'not' pass-through)
    ((eq? (car expr) 'not)
     (list 'not (cast3c-convert-expr (cadr expr))))

    ;; Old format: Binary arithmetic operators
    ((eq? (car expr) 'add)
     (list '+ (cast3c-convert-expr (cadr expr)) (cast3c-convert-expr (caddr expr))))
    ((eq? (car expr) 'sub)
     (list '- (cast3c-convert-expr (cadr expr)) (cast3c-convert-expr (caddr expr))))
    ((eq? (car expr) 'mul)
     (list '* (cast3c-convert-expr (cadr expr)) (cast3c-convert-expr (caddr expr))))
    ((eq? (car expr) 'div)
     (list '/ (cast3c-convert-expr (cadr expr)) (cast3c-convert-expr (caddr expr))))
    ((eq? (car expr) 'mod)
     (list '% (cast3c-convert-expr (cadr expr)) (cast3c-convert-expr (caddr expr))))
    ((eq? (car expr) 'exp)
     (list '** (cast3c-convert-expr (cadr expr)) (cast3c-convert-expr (caddr expr))))

    ;; Old format: Comparison operators — constant-fold when both operands are literals.
    ((eq? (car expr) 'eq)
     (let ((a (cast3c-convert-expr (cadr expr)))
           (b (cast3c-convert-expr (caddr expr))))
       (if (and (number? a) (number? b)) (if (= a b) 1 0)
           (list '== a b))))
    ((eq? (car expr) 'ne)
     (let ((a (cast3c-convert-expr (cadr expr)))
           (b (cast3c-convert-expr (caddr expr))))
       (if (and (number? a) (number? b)) (if (not (= a b)) 1 0)
           (list '!= a b))))
    ((eq? (car expr) 'gt)
     (let ((a (cast3c-convert-expr (cadr expr)))
           (b (cast3c-convert-expr (caddr expr))))
       (if (and (number? a) (number? b)) (if (> a b) 1 0)
           (list '> a b))))
    ((eq? (car expr) 'lt)
     (let ((a (cast3c-convert-expr (cadr expr)))
           (b (cast3c-convert-expr (caddr expr))))
       (if (and (number? a) (number? b)) (if (< a b) 1 0)
           (list '< a b))))
    ((eq? (car expr) 'ge)
     (let ((a (cast3c-convert-expr (cadr expr)))
           (b (cast3c-convert-expr (caddr expr))))
       (if (and (number? a) (number? b)) (if (>= a b) 1 0)
           (list '>= a b))))
    ((eq? (car expr) 'le)
     (let ((a (cast3c-convert-expr (cadr expr)))
           (b (cast3c-convert-expr (caddr expr))))
       (if (and (number? a) (number? b)) (if (<= a b) 1 0)
           (list '<= a b))))

    ;; Old format: Bitwise operators
    ((eq? (car expr) 'and)
     (list '& (cast3c-convert-expr (cadr expr)) (cast3c-convert-expr (caddr expr))))
    ((eq? (car expr) 'or)
     (list '| (cast3c-convert-expr (cadr expr)) (cast3c-convert-expr (caddr expr))))
    ((eq? (car expr) 'xor)
     (list '^ (cast3c-convert-expr (cadr expr)) (cast3c-convert-expr (caddr expr))))
    ((eq? (car expr) 'bit-and)
     (list '& (cast3c-convert-expr (cadr expr)) (cast3c-convert-expr (caddr expr))))
    ((eq? (car expr) 'bit-or)
     (list '| (cast3c-convert-expr (cadr expr)) (cast3c-convert-expr (caddr expr))))
    ((eq? (car expr) 'bit-xor)
     (list '^ (cast3c-convert-expr (cadr expr)) (cast3c-convert-expr (caddr expr))))
    ;; Old format: Unary NOT.  (bit-not x) → (not x)
    ((eq? (car expr) 'bit-not)
     (list 'not (cast3c-convert-expr (cadr expr))))

    ;; Old format: Shift operators
    ((eq? (car expr) 'lshift)
     (list '<< (cast3c-convert-expr (cadr expr)) (cast3c-convert-expr (caddr expr))))
    ((eq? (car expr) 'rshift)
     (list '>> (cast3c-convert-expr (cadr expr)) (cast3c-convert-expr (caddr expr))))

    ;; Old format: Unary operators
    ((eq? (car expr) 'neg)
     (list '- (cast3c-convert-expr (cadr expr))))
    ((eq? (car expr) 'pos)
     (cast3c-convert-expr (cadr expr)))

    ;; Old format: Bit-range extraction: (bit-range expr hi lo) → (bits expr lo hi)
    ;; NOTE: CHP-3 uses {hi:lo} order; cspc uses (bits expr lo hi) order.
    ((eq? (car expr) 'bit-range)
     (let ((base (cast3c-convert-expr (cadr expr)))
           (hi   (cast3c-convert-expr (caddr expr)))
           (lo   (cast3c-convert-expr (cadddr expr))))
       (list 'bits base lo hi)))

    ;; Old format: Field access: (field-access expr "name")
    ;; Resolution order:
    ;;   1. Qualified enum value (T.value) — look up in *cast3c-enum-types*
    ;;   2. Qualified constant (Intf.CONST) — look up in *cast3c-iface-constants*
    ;;   3. Top-level constant by bare name
    ;;   4. Struct field access (runtime)
    ((eq? (car expr) 'field-access)
     (let* ((base-raw (cadr expr))
            (field-raw (caddr expr))
            (field-str (if (symbol? field-raw) (symbol->string field-raw) field-raw))
            ;; Check if base is (ident "Name") or (id Name) — qualified ref
            (base-name (cond
                        ((and (pair? base-raw) (eq? (car base-raw) 'ident))
                         (cadr base-raw))
                        ((and (pair? base-raw) (eq? (car base-raw) 'id))
                         (let ((n (cadr base-raw)))
                           (if (symbol? n) (symbol->string n) n)))
                        (else #f)))
            ;; 1. Enum type qualified access: T.value
            (enum-val (if base-name
                          (cast3c-enum-lookup base-name field-str)
                          #f)))
       (if enum-val
           ;; Resolved to an enum value (integer)
           enum-val
           ;; 2-3. Interface constants or top-level constants
           (let* ((iface-entry (if base-name
                                   (assoc base-name *cast3c-iface-constants*)
                                   #f))
                  (const-val (or (if iface-entry
                                    (let ((cv (assoc field-str (cdr iface-entry))))
                                      (if cv (cdr cv) #f))
                                    #f)
                                 ;; Also check top-level constants by bare name
                                 (let ((cv (assoc field-str *cast3c-constants*)))
                                   (if cv (cdr cv) #f)))))
             (if const-val
                 ;; Resolved to a constant value
                 (if (number? const-val) const-val
                     (cast3c-convert-expr const-val))
                 ;; 4. Not a qualified constant — struct field access
                 (let ((base (cast3c-convert-expr base-raw))
                       (field (if (symbol? field-raw) field-raw
                                  (string->symbol field-str))))
                   (list 'member-access base field)))))))

    ;; Array access: (array-access expr idx) → (array-access expr idx)
    ((eq? (car expr) 'array-access)
     (list 'array-access
           (cast3c-convert-expr (cadr expr))
           (cast3c-convert-expr (caddr expr))))

    ;; Channel probe: (probe port) → (probe port)
    ((eq? (car expr) 'probe)
     (list 'probe (cast3c-convert-expr (cadr expr))))

    ;; Receive expression: (recv-expression port) → cspc's (recv-expression port).
    ;; Per FCSP manual §receive-expression, `IPort?` performs a receive
    ;; into an anonymous location and returns that as a value.
    ;; cspc uses `recv-expression` as the canonical node name.
    ;; The parser emits 'recv-expression'; handle both names for compat.
    ((memq (car expr) '(recv-expression recv-expr))
     (list 'recv-expression (cast3c-convert-expr (cadr expr))))

    ;; Peek expression: (peek port) → cspc's (peek port).
    ;; Per FCSP manual §peek, `#IPort?` reads the next value without
    ;; consuming it (cR is not incremented).
    ;; The parser emits 'peek'; handle both names for compat.
    ((memq (car expr) '(peek peek-expr))
     (list 'peek (cast3c-convert-expr (cadr expr))))

    ;; Conditional expression: (if-expr cond then else) → (apply choose cond then else)
    ;; cspc uses the 'choose' intrinsic for conditional expressions.
    ((eq? (car expr) 'if-expr)
     (list 'apply (list 'id 'choose)
           (cast3c-convert-expr (cadr expr))
           (cast3c-convert-expr (caddr expr))
           (cast3c-convert-expr (cadddr expr))))

    ;; Old format: Function call: (call "name" arg...) → (apply (id name) arg...)
    ;; Also handles: (call (ident "name") arg...) from CHP statement context
    ((eq? (car expr) 'call)
     (let* ((callee (cadr expr))
            (name (cond ((string? callee) callee)
                        ((and (pair? callee) (eq? (car callee) 'ident))
                         (cadr callee))
                        ((and (pair? callee) (eq? (car callee) 'id))
                         (let ((n (cadr callee)))
                           (if (symbol? n) (symbol->string n) n)))
                        (else #f))))
       ;; Handle CHP-3 builtins that should not become function calls
       (cond
         ((and name (string=? name "b2i"))
          ;; b2i(expr) → just expr (comparisons already produce 0/1)
          (cast3c-convert-expr (caddr expr)))
         ((and name (string=? name "i2b"))
          ;; i2b(expr) → (!= expr 0)
          (list '!= (cast3c-convert-expr (caddr expr)) 0))
         ((and name (string=? name "ord"))
          ;; ord(enum_value) → just expr (enums are integers in cspc)
          (cast3c-convert-expr (caddr expr)))
         ((and name (string=? name "val"))
          ;; val(int_expr) → just expr (inverse of ord)
          (cast3c-convert-expr (caddr expr)))
         ((and name (string=? name "succ"))
          ;; succ(x) → x + 1
          (list '+ (cast3c-convert-expr (caddr expr)) 1))
         ((and name (string=? name "pred"))
          ;; pred(x) → x - 1
          (list '- (cast3c-convert-expr (caddr expr)) 1))
         (else
          (cons 'apply
                (cons (cond
                        ((string? callee) (list 'id (string->symbol callee)))
                        ((and (pair? callee) (eq? (car callee) 'ident))
                         (list 'id (string->symbol (cadr callee))))
                        ((and (pair? callee) (eq? (car callee) 'id))
                         callee)
                        (else (cast3c-convert-expr callee)))
                      (map cast3c-convert-expr (cddr expr))))))))

    ;; Qualified function call: (call-qualified "Mod" "name" arg...)
    ;;   → (apply (id Mod.name) arg...)
    ((eq? (car expr) 'call-qualified)
     (cons 'apply
           (cons (list 'id (string->symbol
                            (string-append (cadr expr) "." (caddr expr))))
                 (map cast3c-convert-expr (cdddr expr)))))

    ;; Lvalue function call: (call-lvalue lvalue arg...)
    ;;   → (apply lvalue' arg...)
    ((eq? (car expr) 'call-lvalue)
     (cons 'apply
           (cons (cast3c-convert-expr (cadr expr))
                 (map cast3c-convert-expr (cddr expr)))))

    ;; Pack/unpack: these are handled at the statement level (assign)
    ;; where they become (call-intrinsic ...).  If encountered here as
    ;; bare expressions, convert to call-intrinsic form directly.
    ((eq? (car expr) 'pack)
     (list 'call-intrinsic 'pack (cast3c-convert-expr (cadr expr))))
    ((eq? (car expr) 'unpack)
     (list 'call-intrinsic 'unpack (cast3c-convert-expr (cadr expr))))

    ;; Reduction expressions
    ((eq? (car expr) 'reduce-add)
     (list 'loop-expression
           (cast3c-convert-expr (cadr expr))
           (cast3c-convert-expr (caddr expr))
           '+
           (cast3c-convert-expr (cadddr expr))))
    ((eq? (car expr) 'reduce-and)
     (list 'loop-expression
           (cast3c-convert-expr (cadr expr))
           (cast3c-convert-expr (caddr expr))
           '&
           (cast3c-convert-expr (cadddr expr))))

    ;; -----------------------------------------------------------------
    ;; Type intrinsics (CHP-3 manual §Type Operations).  Evaluated here
    ;; — cspc doesn't know about these constructs, so we reduce each to
    ;; an integer literal (or an arithmetic expression on one) before
    ;; shared code sees the sexp.  Unresolvable cases fall back to
    ;; passing the original sexp through.
    ;; -----------------------------------------------------------------

    ;; (bitsize T) — bit width of type T
    ((eq? (car expr) 'bitsize)
     (cast3c-type-bit-width (cadr expr)))

    ;; (bytesize T) — ceiling(bitsize / 8)
    ((eq? (car expr) 'bytesize)
     (let ((bits (cast3c-type-bit-width (cadr expr))))
       (if (number? bits) (quotient (+ bits 7) 8) bits)))

    ;; (first T) — first value of ordinal type T
    ((eq? (car expr) 'first)
     (cast3c-type-first (cadr expr)))

    ;; (last T) — last value of ordinal type T
    ((eq? (car expr) 'last)
     (cast3c-type-last (cadr expr)))

    ;; (succ e) — e + 1 on the underlying integer representation
    ((eq? (car expr) 'succ)
     (let ((v (cast3c-convert-expr (cadr expr))))
       (if (number? v) (+ v 1) (list '+ v 1))))

    ;; (pred e) — e - 1 on the underlying integer representation
    ((eq? (car expr) 'pred)
     (let ((v (cast3c-convert-expr (cadr expr))))
       (if (number? v) (- v 1) (list '- v 1))))

    ;; (val n T) — integer n converted to ordinal of type T.
    ;; For an enum, the position-n value name resolves to its encoding;
    ;; for plain integer types, val is the identity.
    ((eq? (car expr) 'val)
     (cast3c-eval-val (cast3c-convert-expr (cadr expr)) (caddr expr)))

    ;; (ord e) — enum to integer.  In cast3c enum values are already
    ;; stored as their encoded integers (registered via
    ;; cast3c-enum-types; bare value-name idents are substituted to
    ;; int-lit by cast3c-substitute-enum-refs), so ord is the
    ;; identity on the integer underlying the enum value.
    ((eq? (car expr) 'ord)
     (cast3c-convert-expr (cadr expr)))

    ;; Conditional expression: (cond-expr guard then else)
    ;;   → (apply (id choose) guard' then' else')
    ;; cspc uses the 'choose' intrinsic for conditional expressions.
    ;; This is the bracketed conditional <? g -> t [] else -> e >.
    ((eq? (car expr) 'cond-expr)
     (list 'apply (list 'id 'choose)
           (cast3c-convert-expr (cadr expr))
           (cast3c-convert-expr (caddr expr))
           (cast3c-convert-expr (cadddr expr))))

    ;; Floored division/modulo: pass through to cspc unchanged.
    ;; cspc handles these as distinct operators (mode-gated for CHP-3)
    ;; with M3 floored semantics and div-by-zero runtime error.
    ((eq? (car expr) 'floored-div)
     (list 'floored-div (cast3c-convert-expr (cadr expr))
                        (cast3c-convert-expr (caddr expr))))

    ((eq? (car expr) 'floored-mod)
     (list 'floored-mod (cast3c-convert-expr (cadr expr))
                        (cast3c-convert-expr (caddr expr))))

    ;; Boolean-to-integer: (b2i expr) → (? expr -> 1 : 0)
    ;; In cspc format: if expr is a comparison, it already produces 0/1.
    ;; Just pass through the expression directly.
    ((eq? (car expr) 'b2i)
     (cast3c-convert-expr (cadr expr)))

    ;; Integer-to-boolean: (i2b expr) → (!= expr 0)
    ((eq? (car expr) 'i2b)
     (list '!= (cast3c-convert-expr (cadr expr)) 0))

    ;; String conversion: (string-conv expr base) → (string-conv expr' base')
    ;; CHP-3 only: converts an integer value to a string representation
    ;; in the given base (10, 16, etc.).  Passed through to codegen-m3.scm
    ;; which emits the appropriate M3 formatting call.
    ((eq? (car expr) 'string-conv)
     (list 'string-conv
           (cast3c-convert-expr (cadr expr))
           (cast3c-convert-expr (caddr expr))))

    ;; Representation conversion: (rep expr type) → identity
    ;; Converts a value to its underlying representation type.
    ;; At the hardware level, the value IS the representation, so
    ;; this is the identity function.
    ((eq? (car expr) 'rep)
     (cast3c-convert-expr (cadr expr)))

    ;; Abstraction: (abstract expr) → identity
    ;; Returns the abstract view of a concrete value.  The abstraction
    ;; function (alpha) was applied at elaboration time; at compilation
    ;; level, the value is unchanged.
    ((eq? (car expr) 'abstract)
     (cast3c-convert-expr (cadr expr)))

    ;; Decode: (decode expr type) → identity
    ;; Converts an encoded representation back to the logical type.
    ;; At the hardware level, all values are already their encodings,
    ;; so decode is the identity.
    ((eq? (car expr) 'decode)
     (cast3c-convert-expr (cadr expr)))

    ;; Nondet: (nondet) → 0 (arbitrary value)
    ;; Nondeterministic value.  For simulation, default to 0.
    ((eq? (car expr) 'nondet) 0)

    ;; None: (none) → 0 (ghost option empty)
    ((eq? (car expr) 'none) 0)

    ;; Some: (some expr) → expr (ghost option with value)
    ((eq? (car expr) 'some)
     (cast3c-convert-expr (cadr expr)))

    ;; Set-member: (set-member expr (set-literal type val1 val2 ...))
    ;; → (or (== expr val1') (== expr val2') ...)
    ;; cspc doesn't have set operations; expand to equality disjunction.
    ((eq? (car expr) 'set-member)
     (let* ((test-expr (cast3c-convert-expr (cadr expr)))
            (set-expr (caddr expr))
            ;; Resolve named set references: (ident "rtype_ops") or (id sym) → look up
            ;; the set definition from *cast3c-constants* or type-defs
            (resolved-set
             (if (and (pair? set-expr) (memq (car set-expr) '(ident id)))
                 (let ((name (let ((n (cadr set-expr)))
                               (if (symbol? n) (symbol->string n) n))))
                   (or (let ((c (assoc name *cast3c-constants*)))
                         (if (and c (pair? (cdr c))
                                  (eq? (car (cdr c)) 'set-literal))
                             (cdr c) #f))
                       ;; Try type-defs table
                       (let ((td (assoc name *cast3c-type-defs-table*)))
                         (if (and td (pair? (cdr td))
                                  (eq? (car (cdr td)) 'set-literal))
                             (cdr td) #f))
                       set-expr))
                 set-expr))
            (members (if (and (pair? resolved-set)
                              (eq? (car resolved-set) 'set-literal))
                         (cddr resolved-set)  ;; skip tag and type
                         (if (and (pair? resolved-set)
                                  (memq (car resolved-set) '(ident id)))
                             '()  ;; unresolved named set — empty
                             (cdr resolved-set))))  ;; fallback
            ;; Members may be strings (enum names) — resolve via enum
            ;; table.  Qualified names ("T.value") are split on the dot
            ;; and looked up via cast3c-enum-lookup.  Bare names fall
            ;; back to scanning all enums.
            (eqs (map (lambda (m)
                        (let ((m-val
                               (cond
                                 ((string? m)
                                  ;; Try qualified name (T.value)
                                  (let ((dot-pos (cast3c-string-index-of m #\.)))
                                    (if dot-pos
                                        (let* ((type-name (substring m 0 dot-pos))
                                               (val-name (substring m (+ dot-pos 1)
                                                                    (string-length m)))
                                               ;; Prefer _repr encoding over _enum ordinal
                                               (repr-name
                                                (let ((len (string-length type-name)))
                                                  (if (and (> len 5)
                                                           (string=? (substring type-name (- len 5) len) "_enum"))
                                                      (string-append (substring type-name 0 (- len 5)) "_repr")
                                                      #f)))
                                               (repr-val (and repr-name (cast3c-enum-lookup repr-name val-name)))
                                               (v (or repr-val (cast3c-enum-lookup type-name val-name))))
                                          (if v v (list 'id (string->symbol m))))
                                        ;; Bare name: scan all enums
                                        (let eloop ((enums *cast3c-enum-types*))
                                          (cond
                                            ((null? enums) (list 'id (string->symbol m)))
                                            ((assoc m (cdr (car enums)))
                                             => (lambda (entry) (cdr entry)))
                                            (else (eloop (cdr enums))))))))
                                 (else (cast3c-convert-expr m)))))
                          (list '== test-expr m-val)))
                      members)))
       ;; For sets with numeric members, compile to a bitmask test:
       ;;   (& (>> MASK test-expr) 1) where MASK has bit N set for each member N.
       ;; This avoids nested || chains that cspc expands incorrectly
       ;; (deep nesting causes the last else to reset the accumulator).
       (let ((numeric-vals (map (lambda (eq)
                                  (if (and (pair? eq) (eq? (car eq) '==)
                                           (number? (caddr eq)))
                                      (caddr eq) #f))
                                eqs)))
         (if (and (not (null? numeric-vals))
                  (not (memq #f numeric-vals))
                  (let all-small ((vs numeric-vals))
                    (or (null? vs) (and (>= (car vs) 0) (< (car vs) 64)
                                        (all-small (cdr vs))))))
             ;; All members are small integers → bitmask test
             (let ((mask (apply + (map (lambda (v) (expt 2 v)) numeric-vals))))
               (list '!= (list '& (list '>> mask test-expr) 1) 0))
             ;; Fallback: OR chain (may break for >3 members)
             (cond ((null? eqs) 0)
                   ((null? (cdr eqs)) (car eqs))
                   (else (let fold ((rest (cdr eqs)) (acc (car eqs)))
                           (if (null? rest) acc
                               (fold (cdr rest) (list '| acc (car rest)))))))))))

    ;; Default: unknown expression node — fatal error
    (else
     (error (string-append "cast3c: unknown expression node '"
                           (symbol->string (car expr)) "'")))))


;; ===================================================================
;; Type intrinsic helpers
;; ===================================================================
;;
;; These unwrap the raw CHP-3 type sexp (nat-sugar-type, bits-type,
;; nat-type, int-type, enum-type, named-type) to produce integer
;; literals for `first`, `last`, and `val`.  cast3c-type-bit-width
;; already exists in cast3c-driver.scm for `bitsize`.

;; First value of a type.  Returns an integer or falls back to the
;; original sexp when the type is not resolvable at compile time.
(define (cast3c-type-first ty)
  (cond
    ((not (pair? ty)) 0)
    ;; New format: (integer CONST? SIGNED? WIDTH INTERVAL)
    ((eq? (car ty) 'integer)
     (let ((signed (caddr ty))
           (width (cadddr ty)))
       (if (and signed (number? width))
           (- (expt 2 (- width 1)))
           0)))
    ;; New format: (boolean #f) → 0
    ((eq? (car ty) 'boolean) 0)
    ;; Old format
    ((memq (car ty) '(nat-sugar-type bits-type bool-type)) 0)
    ((eq? (car ty) 'sbits-type)
     (let ((w (cast3c-type-width-of ty)))
       (if (number? w) (- (expt 2 (- w 1))) 0)))
    ((eq? (car ty) 'nat-type)
     (cast3c-lit-value (cadr ty) 0))
    ((eq? (car ty) 'int-type)
     (cast3c-lit-value (cadr ty) 0))
    ((eq? (car ty) 'enum-type)
     ;; Anonymous enum-type sexp: (enum-type "V1" "V2" ...).  Resolve
     ;; via the first value name if it's a registered enum constant.
     (let ((vals (cdr ty)))
       (if (null? vals) 0
           (let ((hit (cast3c-lookup-enum-constant (car vals))))
             (if hit (cdr hit) 0)))))
    ((eq? (car ty) 'represents-type)
     (cast3c-type-first (cadr ty)))
    ((memq (car ty) '(named-type id))
     (let* ((raw (cadr ty))
            (name (if (symbol? raw) (symbol->string raw) raw)))
       (let ((ud (cast3c-lookup-type-def name)))
         (if ud (cast3c-type-first ud)
             (let ((entry (assoc name *cast3c-enum-types*)))
               (if (and entry (pair? (cdr entry)))
                   (cdr (car (cdr entry)))
                   0))))))
    (else 0)))

(define (cast3c-type-last ty)
  (cond
    ((not (pair? ty)) 0)
    ;; New format: (integer CONST? SIGNED? WIDTH INTERVAL)
    ((eq? (car ty) 'integer)
     (let ((signed (caddr ty))
           (width (cadddr ty)))
       (if (number? width)
           (if signed
               (- (expt 2 (- width 1)) 1)
               (- (expt 2 width) 1))
           0)))
    ;; New format: (boolean #f) → 1
    ((eq? (car ty) 'boolean) 1)
    ;; Old format
    ((memq (car ty) '(nat-sugar-type bits-type))
     (let ((w (cast3c-type-width-of ty)))
       (if (number? w) (- (expt 2 w) 1) 0)))
    ((eq? (car ty) 'sbits-type)
     (let ((w (cast3c-type-width-of ty)))
       (if (number? w) (- (expt 2 (- w 1)) 1) 0)))
    ((eq? (car ty) 'bool-type) 1)
    ((eq? (car ty) 'nat-type)
     (cast3c-lit-value (caddr ty) 0))
    ((eq? (car ty) 'int-type)
     (cast3c-lit-value (caddr ty) 0))
    ((eq? (car ty) 'enum-type)
     (let* ((vals (cdr ty)))
       (if (null? vals) 0
           (let ((hit (cast3c-lookup-enum-constant
                       (car (reverse vals)))))
             (if hit (cdr hit) (- (length vals) 1))))))
    ((eq? (car ty) 'represents-type)
     (cast3c-type-last (cadr ty)))
    ((memq (car ty) '(named-type id))
     (let* ((raw (cadr ty))
            (name (if (symbol? raw) (symbol->string raw) raw)))
       (let ((ud (cast3c-lookup-type-def name)))
         (if ud (cast3c-type-last ud)
             (let ((entry (assoc name *cast3c-enum-types*)))
               (if (and entry (pair? (cdr entry)))
                   (let loop ((vs (cdr entry)) (last-v 0))
                     (if (null? vs) last-v
                         (loop (cdr vs) (cdr (car vs)))))
                   0))))))
    (else 0)))

;; val(n, T): integer n → ordinal of type T.
;; For enum types, n is the position (0-based) and we return the
;; encoded integer at that position.  For integer types it's the
;; identity.  Non-resolvable cases pass through.
(define (cast3c-eval-val n ty)
  (cond
    ((not (number? n)) n)
    ((and (pair? ty) (eq? (car ty) 'enum-type))
     (let ((vals (cdr ty)))
       (if (and (>= n 0) (< n (length vals)))
           (let ((hit (cast3c-lookup-enum-constant (list-ref vals n))))
             (if hit (cdr hit) n))
           n)))
    ((and (pair? ty) (eq? (car ty) 'represents-type))
     (cast3c-eval-val n (cadr ty)))
    ((and (pair? ty) (memq (car ty) '(named-type id)))
     (let* ((raw (cadr ty))
            (name (if (symbol? raw) (symbol->string raw) raw)))
       (let ((ud (cast3c-lookup-type-def name)))
         (if ud (cast3c-eval-val n ud)
             ;; If the named type is a registered enum (perhaps with
             ;; a represents encoding), use the position-n value's
             ;; encoding.
             (let ((entry (assoc name *cast3c-enum-types*)))
               (if (and entry (>= n 0) (< n (length (cdr entry))))
                   (cdr (list-ref (cdr entry) n))
                   n))))))
    (else n)))

;; Common width extraction for sized-integer types.
;; Handles both new format (integer CONST? SIGNED? WIDTH INTERVAL)
;; and old format (bits-type W), (nat-sugar-type W), (sbits-type W).
;; Returns a number or #f.
(define (cast3c-type-width-of ty)
  (cond
    ;; New format: (integer CONST? SIGNED? WIDTH INTERVAL)
    ((eq? (car ty) 'integer)
     (let ((w (cadddr ty)))
       (if (number? w) w #f)))
    ;; Old format: width is second element
    (else
     (let ((w (cadr ty)))
       (cond
         ((number? w) w)
         ((and (pair? w) (eq? (car w) 'int-lit) (number? (cadr w))) (cadr w))
         (else #f))))))

;; Extract numeric value from a (int-lit N) sexp or a bare number.
;; Returns default when neither shape matches.
(define (cast3c-lit-value x default)
  (cond
    ((number? x) x)
    ((and (pair? x) (eq? (car x) 'int-lit) (number? (cadr x))) (cadr x))
    ((and (pair? x) (eq? (car x) 'hex-lit) (number? (cadr x))) (cadr x))
    ;; Evaluate simple binary ops on literals (both old and new format)
    ((and (pair? x) (memq (car x) '(sub -)))
     (let ((a (cast3c-lit-value (cadr x) #f))
           (b (cast3c-lit-value (caddr x) #f)))
       (if (and a b) (- a b) default)))
    ((and (pair? x) (memq (car x) '(add +)))
     (let ((a (cast3c-lit-value (cadr x) #f))
           (b (cast3c-lit-value (caddr x) #f)))
       (if (and a b) (+ a b) default)))
    (else default)))

;; Find the index of character ch in string s.  Returns #f if not found.
(define (cast3c-string-index-of s ch)
  (let loop ((i 0))
    (cond
      ((>= i (string-length s)) #f)
      ((char=? (string-ref s i) ch) i)
      (else (loop (+ i 1))))))

;; Substitute all occurrences of (ident "name") or (id sym) with the value
;; in an S-expression tree.  Used for unrolling replicated selections.
(define (cast3c-subst-ident sexp name value)
  (cond
   ((not (pair? sexp)) sexp)
   ;; Old format: Match (ident "name") → (int-lit value)
   ((and (eq? (car sexp) 'ident)
         (pair? (cdr sexp))
         (string? (cadr sexp))
         (string=? (cadr sexp) name))
    (list 'int-lit value))
   ;; New format: Match (id sym) → bare value
   ((and (eq? (car sexp) 'id)
         (pair? (cdr sexp))
         (symbol? (cadr sexp))
         (string=? (symbol->string (cadr sexp)) name))
    value)
   ;; Recurse into all children
   (else (map (lambda (child) (cast3c-subst-ident child name value)) sexp))))

;; ===================================================================
;; 2. Type conversion: CHP-3 types → cspc types
;; ===================================================================

;; Extract width from a type-width sub-expression.
;; - (int-lit N) → N
;; - bare number → number
;; - compound expression (add ..., sub ..., etc.) → convert through
;;   cast3c-convert-expr so cspc sees +, -, * instead of CHP-3 names.
;;   First try to evaluate to a constant; if that fails, return the
;;   converted symbolic expression for cspc to handle.
(define (cast3c-extract-type-width w)
  (cond
   ((number? w) w)
   ((not (pair? w)) w)
   ;; Old format
   ((eq? (car w) 'int-lit) (cadr w))
   ((eq? (car w) 'hex-lit) (cadr w))
   (else
    ;; Compound expression — try constant folding first
    (let ((folded (cast3c-eval-width-expr w)))
      (if folded
          folded
          ;; Not fully resolvable (has generic params) — convert operators
          (cast3c-convert-expr w))))))

(define (cast3c-convert-type ty)
  (cond
    ((not (pair? ty)) ty)

    ;; New format: (integer ...) — already in cspc format, pass through
    ((eq? (car ty) 'integer) ty)

    ;; New format: (boolean #f) — already in cspc format
    ((eq? (car ty) 'boolean) ty)

    ;; New format: (string #f) — already in cspc format
    ((eq? (car ty) 'string) ty)

    ;; Old format: nat[N] (sugar): (nat-sugar-type (int-lit N))
    ;;   → (integer #f #f N ())
    ((eq? (car ty) 'nat-sugar-type)
     (let ((width (cast3c-extract-type-width (cadr ty))))
       (list 'integer #f #f width '())))

    ;; Old format: bits[N]: (bits-type (int-lit N))
    ;;   → (integer #f #f N ())
    ((eq? (car ty) 'bits-type)
     (let ((width (cast3c-extract-type-width (cadr ty))))
       (list 'integer #f #f width '())))

    ;; Old format: sbits[N]: (sbits-type (int-lit N))
    ;;   → (integer #f #t N ())
    ((eq? (car ty) 'sbits-type)
     (let ((width (cast3c-extract-type-width (cadr ty))))
       (list 'integer #f #t width '())))

    ;; nat[lo..hi]: (nat-type lo hi)
    ;;   → (integer #f #f width ())
    ;; Width is computed from the range: ceiling-log2(hi+1) bits
    ;; are needed to represent values 0..hi.  For ranges not starting
    ;; at 0, the width still covers the full unsigned range 0..2^W-1;
    ;; the subrange lower bound is enforced only at the CHP level
    ;; (runtime checks or proof obligations), not by the type width.
    ((eq? (car ty) 'nat-type)
     (let* ((lo (if (pair? (cadr ty)) (cast3c-convert-expr (cadr ty)) (cadr ty)))
            (hi (if (pair? (caddr ty)) (cast3c-convert-expr (caddr ty)) (caddr ty)))
            (width (if (and (number? lo) (number? hi))
                       (cast3c-ceiling-log2 (+ hi 1))
                       '())))
       (list 'integer #f #f width '())))

    ;; int[lo..hi]: (int-type lo hi)
    ;;   → (integer #f #t width ())
    ;; Width for signed: need enough bits to represent both lo and hi
    ;; in two's complement.  ceiling-log2(max(|lo|, |hi|+1)) + 1.
    ((eq? (car ty) 'int-type)
     (let* ((lo (if (pair? (cadr ty)) (cast3c-convert-expr (cadr ty)) (cadr ty)))
            (hi (if (pair? (caddr ty)) (cast3c-convert-expr (caddr ty)) (caddr ty)))
            (width (if (and (number? lo) (number? hi))
                       (cast3c-signed-width lo hi)
                       '())))
       (list 'integer #f #t width '())))

    ;; bool: (bool-type) → (boolean #f)
    ;; Booleans stay booleans.  CspBoolean.T = M3 BOOLEAN.
    ((eq? (car ty) 'bool-type) '(boolean #f))

    ;; nil: (nil-type) → (integer #f #f 0 ())
    ;; Synchronization-only channels carry no data.  Width 0.
    ((eq? (car ty) 'nil-type) '(integer #f #f 0 ()))

    ;; string: (string-type) → (string #f)
    ;; cspc uses (string CONST?) for string types.
    ((eq? (car ty) 'string-type) '(string #f))

    ;; shared: (shared-type inner) → convert inner type
    ;; Shared variables are M3 variables directly read/written
    ;; (no channel protocol).  The type is just the inner type.
    ((eq? (car ty) 'shared-type)
     (cast3c-convert-type (cadr ty)))

    ;; Unbounded nat/int: truly unbounded (DynamicInt / GMP).
    ((eq? (car ty) 'nat-unbounded)
     '(integer #f #f () ()))
    ((eq? (car ty) 'int-unbounded)
     '(integer #f #t () ()))

    ;; New format: (id sym) as type reference — same as (named-type ...)
    ((eq? (car ty) 'id)
     (let ((n (cadr ty)))
       (cast3c-convert-type (list 'named-type (if (symbol? n) (symbol->string n) n)))))

    ;; Named type: (named-type "X") → pass through for now
    ;; The elaborator should have resolved these, but if not,
    ;; treat as unbounded integer with a warning.
    ((eq? (car ty) 'named-type)
     (let* ((raw-name (cadr ty))
            (name (if (symbol? raw-name) (symbol->string raw-name) raw-name)))
       ;; Check if it's a registered record type
       (if (assoc name *cast3c-record-types*)
           (list 'structure #f (if (string? name) (string->symbol name) name))
           ;; Check if it's a type-def that resolves to an array or other
           ;; compound type (not just a width)
           (let ((td (assoc name *cast3c-type-defs-table*)))
             (if (and td (pair? (cdr td))
                      (eq? (car (cdr td)) 'array-type))
                 ;; Array type: convert the resolved definition
                 (cast3c-convert-type (cdr td))
                 ;; Check if it's a known type alias (width table)
                 (let ((width-entry (assoc name *cast3c-type-widths*)))
                   (if width-entry
                       (list 'integer #f #f (cdr width-entry) '())
                       (begin
                         (display "cast3c warning: unresolved named type '")
                         (display name)
                         (display "', treating as unbounded integer")
                         (newline)
                         '(integer #f #f () ())))))))))

    ;; Ident as type: (ident "X") — same as named-type but from
    ;; the elaborator's type-def resolution.
    ((eq? (car ty) 'ident)
     (let ((n (cadr ty)))
       (cast3c-convert-type (list 'named-type (if (symbol? n) (symbol->string n) n)))))

    ;; Qualified type: (qualified-type "Mod" "Name")
    ;; Try to resolve via the unqualified name in the type tables.
    ((eq? (car ty) 'qualified-type)
     (let ((name (caddr ty)))
       (cond
         ;; Check record types first
         ((assoc name *cast3c-record-types*)
          (list 'structure #f (if (string? name) (string->symbol name) name)))
         ;; Check type widths
         ((assoc name *cast3c-type-widths*)
          (list 'integer #f #f (cdr (assoc name *cast3c-type-widths*)) '()))
         (else
          (display "cast3c warning: unresolved qualified type '")
          (display (cadr ty))
          (display ".")
          (display name)
          (display "', treating as unbounded integer")
          (newline)
          '(integer #f #f () ())))))

    ;; Instantiated type: (instantiated-type "Gen" (actuals ...))
    ;; The elaborator should resolve generic instantiations before cspc
    ;; sees them.  If one reaches the adapter, warn and pass through.
    ((eq? (car ty) 'instantiated-type)
     (begin
       (display "cast3c warning: unresolved instantiated type '")
       (display (cadr ty))
       (display "', treating as unbounded integer")
       (newline)
       '(integer #f #f () ())))

    ;; Inst-type: (inst-type "Gen" (actuals ...) "Member")
    ;; Same: should be resolved by the elaborator before reaching cspc.
    ((eq? (car ty) 'inst-type)
     (begin
       (display "cast3c warning: unresolved inst-type '")
       (display (cadr ty))
       (display ".")
       (display (cadddr ty))
       (display "', treating as unbounded integer")
       (newline)
       '(integer #f #f () ())))

    ;; Record type → structure (handled later in pack pass)
    ;; When the elaborator inlines a named record type, we try to match
    ;; it back to a registered cast3c record type by field names so that
    ;; cspc can find it in the struct table.
    ((eq? (car ty) 'record-type)
     (let* ((field-names (map (lambda (f)
                                (if (and (pair? f) (eq? (car f) 'field))
                                    (cadr f) ""))
                              (cdr ty)))
            ;; Try to find a matching registered record type
            (match (let loop ((recs *cast3c-record-types*))
                     (cond ((null? recs) #f)
                           ((equal? (map car (cdr (car recs))) field-names)
                            (car (car recs)))  ;; return the name
                           (else (loop (cdr recs))))))
            (struct-name (if match
                             (if (string? match) (string->symbol match) match)
                             'anon)))
       (if match
           ;; Use the named type reference — cspc knows this struct
           (list 'structure #f struct-name)
           ;; Anonymous inline record — build full structure
           (let ((fields (map (lambda (f)
                                (if (and (pair? f) (eq? (car f) 'field))
                                    (list (list 'decl1
                                                (list 'id (string->symbol (cadr f)))
                                                (cast3c-convert-type (caddr f))
                                                'none))
                                    f))
                              (cdr ty))))
             (list 'structure #f 'anon fields)))))

    ;; Array type
    ;; cspc array format: (array extent elemtype)
    ;; where extent is a range pair used by codegen-m3: (cadr extent) = lo,
    ;; (caddr extent) = hi.  We use (range lo hi) to match this convention.
    ;; Handles both (array-type (subrange-type lo hi) elem) and
    ;; (array-type lo hi elem) formats.
    ((eq? (car ty) 'array-type)
     (let* ((bounds (array-type-bounds ty))
            (lo (cast3c-convert-expr (car bounds)))
            (hi (cast3c-convert-expr (cadr bounds)))
            (elem (cast3c-convert-type (caddr bounds))))
       (list (string->symbol "array") (list 'range lo hi) elem)))

    ;; Open array: (open-array-type elem) → unbounded integer (placeholder)
    ((eq? (car ty) 'open-array-type)
     '(integer #f #f () ()))

    ;; Enum type: (enum-type "V1" "V2" ...) → integer with width = ceil-log2(count)
    ;; cspc treats enums as integers with width sufficient for the value count.
    ((eq? (car ty) 'enum-type)
     (let ((count (length (cdr ty))))
       (list 'integer #f #f
             (if (= count 0) 1 (cast3c-ceiling-log2 count)) '())))

    ;; Old format: Int sugar: (int-sugar-type (int-lit N)) → signed integer N bits wide
    ((eq? (car ty) 'int-sugar-type)
     (let ((width (cast3c-extract-type-width (cadr ty))))
       (list 'integer #f #t width '())))

    ;; Represents type: (represents-type inner encoding) → convert inner
    ;; The representation is how the type is stored; convert the inner type.
    ((eq? (car ty) 'represents-type)
     (cast3c-convert-type (cadr ty)))

    ;; Channel type: (channel-type data) → convert data type
    ;; cspc uses the channel data type directly.
    ((eq? (car ty) 'channel-type)
     (cast3c-convert-type (cadr ty)))

    ;; Process type: (process-type port...) → pass through
    ((eq? (car ty) 'process-type) ty)

    ;; Port type: (port-type inner) → convert inner
    ((eq? (car ty) 'port-type)
     (cast3c-convert-type (cadr ty)))

    ;; ident as type reference: (ident "word") → same as (named-type "word")
    ;; Parser output uses (ident ...) for simple named types.
    ((eq? (car ty) 'ident)
     (let ((n (cadr ty)))
       (cast3c-convert-type (list 'named-type (if (symbol? n) (symbol->string n) n)))))

    ;; field-access as type reference: (field-access (ident "Mod") "name")
    ;; Resolve qualified type like MipsTypes.word → look up unqualified name.
    ((eq? (car ty) 'field-access)
     (let ((member (caddr ty)))
       (cast3c-convert-type (list 'named-type
                                   (if (symbol? member) (symbol->string member) member)))))

    ;; New format: member-access as type reference: (member-access (id Mod) field)
    ((eq? (car ty) 'member-access)
     (let ((member (caddr ty)))
       (cast3c-convert-type (list 'named-type
                                   (if (symbol? member) (symbol->string member) member)))))

    ;; Ghost types: option, map, seq, set → unbounded integer (placeholder)
    ;; Ghost state is not compiled; these are elaboration-time only.
    ((memq (car ty) '(option-type map-type seq-type set-type))
     '(integer #f #f () ()))

    ;; Default: unknown type node — warn and pass through
    (else
     (display "cast3c warning: unknown type node '")
     (display (car ty))
     (display "' -> ")
     (write ty)
     (newline)
     ty)))

;; Helper: ceiling of log2(n), minimum 1
(define (cast3c-ceiling-log2 n)
  (if (<= n 1) 1
      (let loop ((bits 0) (val 1))
        (if (>= val n) bits
            (loop (+ bits 1) (* val 2))))))

;; Helper: compute two's-complement bit width for signed range [lo..hi].
;; Negative values need |lo| representable (two's complement: -2^(W-1)),
;; positive values need hi+1 representable (two's complement: 2^(W-1)-1).
;; Result: smallest W such that -2^(W-1) <= lo and hi <= 2^(W-1)-1.
(define (cast3c-signed-width lo hi)
  (let* ((neg-need (if (< lo 0) (cast3c-ceiling-log2 (- lo)) 0))
         (pos-need (if (> hi 0) (cast3c-ceiling-log2 (+ hi 1)) 0))
         (data-bits (max neg-need pos-need)))
    (max 1 (+ data-bits 1))))


;; ===================================================================
;; 3. Statement conversion: CHP-3 statements → cspc statements
;; ===================================================================

(define (cast3c-convert-stmt stmt)
  (cond
    ((not (pair? stmt))
     (if (and (symbol? stmt) (eq? stmt 'skip)) 'skip 'skip))
    ((null? stmt) 'skip)

    ;; CHP block: (chp-block stmt) -- unwrap the block wrapper
    ((eq? (car stmt) 'chp-block)
     (cast3c-convert-stmt (cadr stmt)))

    ;; Sequential composition: (seq s1 s2 ...) or (sequence ...) → (sequence s1' s2' ...)
    ((memq (car stmt) '(seq sequence))
     (cons 'sequence (map cast3c-convert-stmt (cdr stmt))))

    ;; Parallel composition: (par s1 s2 ...) or (parallel ...) → (parallel s1' s2' ...)
    ((memq (car stmt) '(par parallel))
     (cons 'parallel (map cast3c-convert-stmt (cdr stmt))))

    ;; Sequential counted loop: <i : N : body> (runtime M3 FOR).
    ;; Parser emits (elab-loop "i" (range lo hi) body).  cspc has a
    ;; native (sequential-loop idxvar range stmt) form; translate
    ;; straight through, giving cspc's loops.scm + convert.scm the
    ;; shape they expect (idxvar is a bare symbol, not (id x)).
    ((memq (car stmt) '(elab-loop sequential-loop))
     (let* ((idx-name (string->symbol (cadr stmt)))
            (range    (caddr stmt))
            (body     (cadddr stmt)))
       (list 'sequential-loop
             idx-name
             (list 'range
                   (cast3c-convert-expr (cadr range))
                   (cast3c-convert-expr (caddr range)))
             (cast3c-convert-stmt body))))

    ;; Parallel replication: <,i : N : body>.  Elaboration-time expansion;
    ;; cspc unrolls (parallel-loop idxvar range stmt) into N parallel
    ;; instances at compile time (cspc/src/loops.scm + blocking.scm).
    ((memq (car stmt) '(elab-par-loop parallel-loop))
     (let* ((idx-name (string->symbol (cadr stmt)))
            (range    (caddr stmt))
            (body     (cadddr stmt)))
       (list 'parallel-loop
             idx-name
             (list 'range
                   (cast3c-convert-expr (cadr range))
                   (cast3c-convert-expr (caddr range)))
             (cast3c-convert-stmt body))))

    ;; Repetition: (loop body) or (do ...) → (do (#t body'))
    ;; CHP-3's *[body] is an infinite loop with exit via guards.
    ;; cspc's (do (guard body)...) with guard=#t (always true) is the same.
    ((memq (car stmt) '(loop do nondet-do))
     (let ((body (cast3c-convert-stmt (cadr stmt))))
       ;; If the body is a sel (now converted to if), wrap it in (do ...)
       ;; with the guards from the if.  If it's just a sequence, wrap as
       ;; (do (#t body)).
       (if (and (pair? body) (eq? (car body) 'if))
           ;; *[g1 -> s1 [] g2 -> s2] → (do (g1 s1) (g2 s2))
           (cons 'do (cdr body))
           ;; *[body] → (do (#t body))
           (list 'do (list #t body)))))

    ;; Deterministic selection: (sel (guard cond body) ...)
    ;;   → (if (cond body') ...)
    ;; Use 'if' (not local-if) so cspc's m3-compile-if handles compound
    ;; guard expressions properly (local-if only supports simple values).
    ;; Guard lists may contain repl-det-guard / repl-nondet-guard elements
    ;; which are expanded inline before conversion.
    ((memq (car stmt) '(sel if))
     (let ((guards (cast3c-expand-and-convert-guards (cdr stmt))))
       (cons 'if guards)))

    ;; det-sel: same as sel for our purposes
    ((eq? (car stmt) 'det-sel)
     (let ((guards (cast3c-expand-and-convert-guards (cdr stmt))))
       (cons 'if guards)))

    ;; nondet-sel/nondet-if: nondeterministic selection.
    ;; CHP-3: treat as deterministic if (no blocking).
    ;; FCSP would use nondet-if (blocking wait).
    ((memq (car stmt) '(nondet-sel nondet-if ndet-sel))
     (let ((guards (cast3c-expand-and-convert-guards (cdr stmt))))
       (cons 'if guards)))

    ;; simple-if: two-armed if with optional else.
    ;; (simple-if (guard cond body) (else-guard body))
    ;; Same as sel/det-sel -- convert guards to cspc 'if form.
    ((eq? (car stmt) 'simple-if)
     (let ((guards (map cast3c-convert-guard (cdr stmt))))
       (cons 'if guards)))

    ;; Replicated selection (single-guard, treated as deterministic):
    ;; New format: repl-if
    ((memq (car stmt) '(repl-sel repl-if))
     (let* ((idx-name (cadr stmt))
            (range-node (caddr stmt))
            (guard-template (cadddr stmt))
            (lo (cast3c-lit-value (cadr range-node) 0))
            (hi (cast3c-lit-value (caddr range-node) 0))
            (guards
             (let loop ((i lo) (acc '()))
               (if (> i hi) (reverse acc)
                   (let* ((substituted (cast3c-subst-ident guard-template idx-name i))
                          (converted (cast3c-convert-guard substituted)))
                     (loop (+ i 1) (cons converted acc)))))))
       (cons 'if guards)))

    ;; Replicated deterministic selection:
    ;; (repl-det-sel "i" (range lo hi) (guard expr body))
    ;; Unroll at adapter time.
    ;; Produces: (if (guard[lo] body[lo]) (guard[lo+1] body[lo+1]) ...)
    ((memq (car stmt) '(repl-det-sel))
     (let* ((idx-name (cadr stmt))
            (range-node (caddr stmt))
            (guard-template (cadddr stmt))
            (lo (cast3c-lit-value (cadr range-node) 0))
            (hi (cast3c-lit-value (caddr range-node) 0))
            ;; Unroll: substitute idx-name with each value lo..hi
            (guards
             (let loop ((i lo) (acc '()))
               (if (> i hi) (reverse acc)
                   (let* ((substituted (cast3c-subst-ident guard-template idx-name i))
                          (converted (cast3c-convert-guard substituted)))
                     (loop (+ i 1) (cons converted acc)))))))
       (cons 'if guards)))

    ;; Replicated nondeterministic selection:
    ;; (repl-nondet-sel "i" (range lo hi) (guard expr body))
    ;; Same unrolling as det-sel; cspc uses (if ...) for both
    ;; (nondeterminism is a semantic contract, not a codegen difference).
    ((memq (car stmt) '(repl-nondet-sel repl-nondet-if))
     (let* ((idx-name (cadr stmt))
            (range-node (caddr stmt))
            (guard-template (cadddr stmt))
            (lo (cast3c-lit-value (cadr range-node) 0))
            (hi (cast3c-lit-value (caddr range-node) 0))
            (guards
             (let loop ((i lo) (acc '()))
               (if (> i hi) (reverse acc)
                   (let* ((substituted (cast3c-subst-ident guard-template idx-name i))
                          (converted (cast3c-convert-guard substituted)))
                     (loop (+ i 1) (cons converted acc)))))))
       (cons 'nondet-if guards)))

    ;; simple-if: #[ guard -> body ] — one guarded arm, else skip
    ;; (simple-if (guard cond body...))
    ;; Use 'if' (not local-if) so cspc's m3-compile-if handles the guard
    ;; expression properly (local-if only supports simple value guards).
    ((eq? (car stmt) 'simple-if)
     (let ((guards (map cast3c-convert-guard (cdr stmt))))
       (cons 'if (append guards (list (list 'else '(skip)))))))

    ;; Send: (send port-expr val-expr) → (send port' val')
    ;; Port-array: (send (array-access (ident "R") (int-lit K)) val)
    ;;   → (send (id R_K) val')
    ((eq? (car stmt) 'send)
     (list 'send
           (cast3c-convert-port-designator (cadr stmt))
           (cast3c-convert-expr (caddr stmt))))

    ;; Receive: (recv port-expr var-expr) → (recv port' var')
    ;; Port-array: (recv (array-access (ident "L") (int-lit K)) var)
    ;;   → (recv (id L_K) var')
    ((eq? (car stmt) 'recv)
     (list 'recv
           (cast3c-convert-port-designator (cadr stmt))
           (cast3c-convert-expr (caddr stmt))))

    ;; Assignment: (assign lhs rhs) → (assign lhs' rhs')
    ;; Special case: (assign lhs (unpack rhs)) → (eval (call-intrinsic unpack lhs' rhs'))
    ;; Special case: (assign lhs (pack rhs))   → (assign lhs' (call-intrinsic pack rhs'))
    ;; cspc's codegen-m3 expects unpack as (call-intrinsic unpack STRUCT-DEST RAW-SRC)
    ;; and pack as (call-intrinsic pack ...).
    ((eq? (car stmt) 'assign)
     (let ((rhs (caddr stmt)))
       (cond
         ;; unpack: emit as (eval (call-intrinsic unpack dest src))
         ((and (pair? rhs) (eq? (car rhs) 'unpack))
          (list 'eval (list 'call-intrinsic 'unpack
                            (cast3c-convert-expr (cadr stmt))
                            (cast3c-convert-expr (cadr rhs)))))
         ;; pack: emit as (assign lhs (call-intrinsic pack src))
         ((and (pair? rhs) (eq? (car rhs) 'pack))
          (list 'assign
                (cast3c-convert-expr (cadr stmt))
                (list 'call-intrinsic 'pack
                      (cast3c-convert-expr (cadr rhs)))))
         ;; Normal assignment
         (else
          (list 'assign
                (cast3c-convert-expr (cadr stmt))
                (cast3c-convert-expr (caddr stmt)))))))

    ;; Variable declaration: (var-decl "name" type)
    ;;   → (var1 (decl1 (id name) type' none))
    ;; cspc uses var1/decl1, not var/decl.  The var form requires
    ;; desugaring through the M3 AST round-trip (desugar-stmt) which
    ;; we skip.  var1 is the post-desugar form that all passes expect.
    ((eq? (car stmt) 'var-decl)
     (let ((name (string->symbol (cadr stmt)))
           (ty   (cast3c-convert-type (caddr stmt))))
       (list 'var1 (list 'decl1 (list 'id name) ty 'none))))

    ;; Variable declaration with init: (var-decl-init "name" type val)
    ;;   → (sequence (var1 (decl1 (id name) type' none))
    ;;              (assign (id name) val'))
    ;; cspc's var1 has no init slot; initialization is a separate assign.
    ((eq? (car stmt) 'var-decl-init)
     (let ((name (string->symbol (cadr stmt)))
           (ty   (cast3c-convert-type (caddr stmt)))
           (val  (cast3c-convert-expr (cadddr stmt))))
       ;; For array-typed vars initialized to 0, skip the assignment —
       ;; M3 arrays are zero-initialized by default, and cspc's
       ;; m3-compile-array-assign can't handle scalar RHS.
       (if (and (pair? ty) (eq? (car ty) 'array)
                (or (equal? val 0) (equal? val '())))
           (list 'var1 (list 'decl1 (list 'id name) ty 'none))
           (list 'sequence
                 (list 'var1 (list 'decl1 (list 'id name) ty 'none))
                 (list 'assign (list 'id name) val)))))

    ;; Discard-assign: _ := expr → (eval expr)
    ;; Evaluates expr for side effects, discards the result.
    ;; Used to call function procedures without consuming the return value.
    ((eq? (car stmt) 'discard-assign)
     (list 'eval (cast3c-convert-expr (cadr stmt))))

    ;; Receive-discard: (recv-discard port) → (recv port (id _discard))
    ;; CHP-3: `Chan?` discards the received value.  cspc needs a target.
    ((eq? (car stmt) 'recv-discard)
     (list 'recv
           (cast3c-convert-port-designator (cadr stmt))
           (list 'id '_discard)))

    ;; Post-increment: (post-inc lv) → (assign lv (+ lv 1))
    ((eq? (car stmt) 'post-inc)
     (let ((lv (cast3c-convert-expr (cadr stmt))))
       (list 'assign lv (list '+ lv 1))))

    ;; Post-decrement: (post-dec lv) → (assign lv (- lv 1))
    ((eq? (car stmt) 'post-dec)
     (let ((lv (cast3c-convert-expr (cadr stmt))))
       (list 'assign lv (list '- lv 1))))

    ;; Skip
    ((eq? (car stmt) 'skip)
     'skip)

    ;; Ghost statements: drop entirely (ghost state is not compiled)
    ((eq? (car stmt) 'ghost-assign)
     'skip)
    ((eq? (car stmt) 'ghost-var-decl)
     'skip)
    ((eq? (car stmt) 'ghost-var-decl-init)
     'skip)

    ;; Pragma: synthesis directives, not for simulation/compilation
    ((eq? (car stmt) 'pragma)
     'skip)

    ;; procedure-skeleton: marker for skeleton func-tbl entries.
    ;; Should never appear in real code, but if it does (e.g.,
    ;; from hoisted func-defs), just skip it.
    ((eq? (car stmt) 'procedure-skeleton)
     'skip)

    ;; func-def / func-forward inside a body: skip (already handled
    ;; by cast3c-compile-all-procedures, not a statement)
    ((memq (car stmt) '(func-def func-forward))
     'skip)

    ;; Eval: (eval expr) — already in cspc format (from new parser).
    ;; Convert the inner expression and pass through.
    ((eq? (car stmt) 'eval)
     (list 'eval (cast3c-convert-expr (cadr stmt))))

    ;; Abort: (abort) → (eval (apply (id abort)))
    ((eq? (car stmt) 'abort)
     (list 'eval (list 'apply (list 'id 'abort))))

    ;; Assert: (assert expr) → (eval (apply (id assert) expr'))
    ((eq? (car stmt) 'assert)
     (list 'eval (list 'apply (list 'id 'assert)
                       (cast3c-convert-expr (cadr stmt)))))

    ;; Print: (print expr) → (eval (apply (id print) expr'))
    ((eq? (car stmt) 'print)
     (list 'eval (list 'apply (list 'id 'print)
                       (cast3c-convert-expr (cadr stmt)))))

    ;; CHP block: (chp body) → convert body
    ((eq? (car stmt) 'chp)
     (cast3c-convert-stmt (cadr stmt)))

    ;; Block (M3-style): (block (decls ...) (body ...))
    ;; Convert decls + body into a flat sequence.
    ((eq? (car stmt) 'block)
     (let ((decls-node (cast3c-assq-from-list stmt 'decls))
           (body-node  (cast3c-assq-from-list stmt 'body)))
       (let ((decl-stmts (if decls-node
                              (map cast3c-convert-stmt (cdr decls-node))
                              '()))
             (body-stmts (if body-node
                              (map cast3c-convert-stmt (cdr body-node))
                              '())))
         (cons 'sequence (append decl-stmts body-stmts)))))

    ;; chp-block: var...begin...end block with lexical scope.
    ;; The inner stmt is typically (seq (var-decl ...) ... (seq body...)).
    ;; For CHP-3 scoping: hoist var-decls, emit re-initialization
    ;; assignments at the scope entry point so loop iterations get
    ;; fresh values. cspc's uniquify-stmt handles name collisions.
    ((eq? (car stmt) 'chp-block)
     (let ((inner (cadr stmt)))
       ;; Extract var-decl nodes and body from a (seq decl... body) pattern.
       ;; If inner is a seq whose elements start with var-decl/var-decl-init,
       ;; insert re-init assignments for each declared var.
       (if (and (pair? inner) (memq (car inner) '(seq sequence)))
           (let collect ((items (cdr inner)) (decls '()) (body-items '()))
             (if (null? items)
                 ;; All items processed — emit: decls + re-inits + body
                 (let* ((converted-decls
                         (map cast3c-convert-stmt (reverse decls)))
                        (reinits
                         (filter
                          (lambda (x) (not (eq? x 'skip)))
                          (map (lambda (d)
                                 (let* ((name (string->symbol (cadr d)))
                                        (has-init (eq? (car d) 'var-decl-init))
                                        (ty (caddr d))
                                        (is-compound (and (pair? ty)
                                                          (memq (car ty)
                                                                '(array-type record-type)))))
                                   (cond
                                     (has-init
                                      ;; Re-init to the declared init value
                                      (list 'assign (list 'id name)
                                            (cast3c-convert-expr (cadddr d))))
                                     (is-compound
                                      ;; Skip re-init for arrays/records
                                      ;; (can't assign 0 to aggregate types)
                                      'skip)
                                     (else
                                      ;; Re-init to zero (type default)
                                      (list 'assign (list 'id name) 0)))))
                               (reverse decls))))
                        (converted-body
                         (map cast3c-convert-stmt (reverse body-items))))
                   (cons 'sequence
                         (append converted-decls reinits converted-body)))
                 ;; Separate leading decls from body
                 (if (and (pair? (car items))
                          (memq (car (car items))
                                '(var-decl var-decl-init var-decl-infer)))
                     (collect (cdr items) (cons (car items) decls) body-items)
                     ;; Rest is body
                     (collect '() decls (append (reverse items) body-items)))))
           ;; Not a seq — just convert the inner stmt
           (cast3c-convert-stmt inner))))

    ;; Procedure/task call as statement:
    ;; (call "name" arg...) → (eval (apply (id name) arg...))
    ;; Also handles: (call (ident "name") arg...) from CHP parser
    ;; and (call-qualified "Mod" "name" arg...)
    ;; and (call-lvalue lvalue arg...)
    ((memq (car stmt) '(call call-qualified call-lvalue))
     (list 'eval (cast3c-convert-expr stmt)))

    ;; Default: unknown statement node — warn and try as expression
    (else
     (display "cast3c warning: unknown statement node '")
     (display (car stmt))
     (display "'")
     (newline)
     (list 'eval (cast3c-convert-expr stmt)))))

;; Convert a port designator expression.  For port arrays,
;; (array-access (ident "R") (int-lit K)) → (id R_K) matching the
;; expanded port-definitions from cast3c-build-cellinfo.  For scalar
;; ports, falls through to the normal cast3c-convert-expr.
(define (cast3c-convert-port-designator expr)
  (cond
    ;; Old format: (array-access (ident "R") (int-lit K))
    ((and (pair? expr) (eq? (car expr) 'array-access)
          (pair? (cadr expr)) (eq? (car (cadr expr)) 'ident)
          (string? (cadr (cadr expr)))
          (pair? (caddr expr)) (eq? (car (caddr expr)) 'int-lit)
          (number? (cadr (caddr expr))))
     (list 'id (string->symbol
                (string-append (cadr (cadr expr)) "_"
                               (number->string (cadr (caddr expr)))))))
    ;; New format: (array-access (id R) K) — bare number index, (id sym) base
    ((and (pair? expr) (eq? (car expr) 'array-access)
          (pair? (cadr expr)) (eq? (car (cadr expr)) 'id)
          (symbol? (cadr (cadr expr)))
          (number? (caddr expr)))
     (list 'id (string->symbol
                (string-append (symbol->string (cadr (cadr expr))) "_"
                               (number->string (caddr expr))))))
    ;; Scalar port or non-constant index
    (else (cast3c-convert-expr expr))))

;; Convert a guard clause from CHP-3 to cspc format.
;; CHP-3: (guard cond-expr body-stmt) or (else-guard body-stmt)
;; cspc:  (cond-expr' body-stmt') or (else body-stmt')
(define (cast3c-convert-guard g)
  (cond
    ((and (pair? g) (eq? (car g) 'guard))
     (list (cast3c-convert-expr (cadr g))
           (cast3c-convert-stmt (caddr g))))
    ((and (pair? g) (memq (car g) '(else-guard else)))
     (list 'else (cast3c-convert-stmt (cadr g))))
    (else
     (list #t (cast3c-convert-stmt g)))))

;; Expand replicated guard elements and convert all guards.
;; Handles repl-det-guard / repl-nondet-guard by unrolling them
;; to individual converted guards, interleaved with plain guards.
(define (cast3c-expand-and-convert-guards guard-list)
  (let loop ((gs guard-list) (acc '()))
    (if (null? gs)
        (reverse acc)
        (let ((g (car gs)))
          (if (and (pair? g)
                   (memq (car g) '(repl-det-guard repl-nondet-guard
                                   repl-if repl-nondet-if)))
              ;; Expand replicated guard: unroll lo..hi
              (let* ((idx-name (cadr g))
                     (range-node (caddr g))
                     (guard-template (cadddr g))
                     (lo (cast3c-lit-value (cadr range-node) 0))
                     (hi (cast3c-lit-value (caddr range-node) 0))
                     (expanded
                      (let iloop ((i lo) (eacc '()))
                        (if (> i hi) (reverse eacc)
                            (let* ((substituted (cast3c-subst-ident guard-template idx-name i))
                                   (converted (cast3c-convert-guard substituted)))
                              (iloop (+ i 1) (cons converted eacc)))))))
                (loop (cdr gs) (append (reverse expanded) acc)))
              ;; Plain guard or else-guard
              (loop (cdr gs) (cons (cast3c-convert-guard g) acc)))))))

;; Helper: find the first element in a list whose car matches tag
(define (cast3c-assq-from-list lst tag)
  (cond
    ((null? lst) #f)
    ((not (pair? lst)) #f)
    ((and (pair? (car lst)) (eq? (caar lst) tag))
     (car lst))
    (else (cast3c-assq-from-list (cdr lst) tag))))


;; ===================================================================
;; 4. Port conversion: CHP-3 ports → cspc port info
;; ===================================================================

;; Convert a CHP-3 port to cspc variable declaration format.
;; CHP-3: (port "Name" direction type)
;; cspc:  (decl1 (id Name) type' direction)
(define (cast3c-convert-port port)
  (cond
    ((and (pair? port) (eq? (car port) 'port))
     (let ((name (string->symbol (cadr port)))
           (dir  (case (caddr port)
                   ((-) 'in)
                   ((+) 'out)
                   ((+-) 'inout)
                   (else 'none)))
           (ty   (cast3c-convert-type (cadddr port))))
       (list 'decl1 (list 'id name) ty dir)))
    ;; Strap port: (strap-port "Name" - type)
    ;; Treated as a shared (pseudo-static) input in cspc.
    ((and (pair? port) (eq? (car port) 'strap-port))
     (let ((name (string->symbol (cadr port)))
           (ty   (cast3c-convert-type (cadddr port))))
       (list 'decl1 (list 'id name) ty 'in)))
    (else port)))


;; ===================================================================
;; 5. Top-level: convert a flat-design process to cspc format
;; ===================================================================

;; Convert a single process from the flat-design.
;; Input:  (process "ModName" "TypeName" (ports ...) (chp body))
;; Output: ("ModName" . cspc-body)
;;   where cspc-body is in cspc's (sequence ...) format
(define (cast3c-convert-process proc)
  (if (and (pair? proc) (eq? (car proc) 'process))
      (let* ((mod-name (cadr proc))
             (type-name (caddr proc))
             (ports-node (cadddr proc))
             (chp-body (let find ((items (cast3c-cddddr proc)))
                         (cond
                           ((null? items) '(skip))
                           ((and (pair? (car items))
                                 (eq? (caar items) 'chp))
                            (cadar items))
                           (else (find (cdr items))))))
             ;; Convert the CHP body
             (body (cast3c-convert-stmt chp-body))
             ;; Build port definitions for cellinfo
             (port-defs
              (if (and (pair? ports-node) (eq? (car ports-node) 'ports))
                  (map (lambda (p)
                         (if (and (pair? p) (eq? (car p) 'port))
                             (let ((pname (cadr p))
                                   (pdir (caddr p))
                                   (ptype (cadddr p)))
                               (list 'port-definition
                                     (string->symbol pname)
                                     (if (equal? pdir '+) 'out 'in)
                                     (list 'node #f
                                           (cast3c-type-bit-width ptype))))
                             p))
                       (cdr ports-node))
                  '()))
             ;; Build the (csp ...) block wrapping the body
             ;; Format: (csp funcs structs refparents declparents inits text)
             ;; Positions: 0=csp 1=funcs 2=structs 3=refparents
             ;;            4=declparents 5=inits 6=text
             (the-text
              (if (and (pair? body) (eq? (car body) 'sequence))
                  body
                  (list 'sequence body)))
             (csp-block
              (list 'csp '() '() '() '() '() the-text))
             ;; Build cellinfo
             (cell-name (string-append mod-name "." type-name))
             (cellinfo
              (list 'cellinfo cell-name cell-name '() port-defs)))
        ;; Return the cell in cspc's expected format:
        ;; (name csp-block cellinfo)
        (list cell-name csp-block cellinfo))
      (list "?" '(csp () () () () (sequence (skip)) ())
            '(cellinfo "?" "?" () ()))))

;; cddddr helper
(define (cast3c-cddddr x) (cdr (cdddr x)))

;; Convert an entire flat-design to a list of (name . cspc-body) pairs.
(define (cast3c-convert-flat-design design)
  (if (and (pair? design) (eq? (car design) 'flat-design))
      (map cast3c-convert-process
           (filter (lambda (entry)
                     (and (pair? entry) (eq? (car entry) 'process)))
                   (cdr design)))
      (error "Expected (flat-design ...)")))


;; ===================================================================
;; 6. Convenience: convert a cast3-file (parsed, not elaborated)
;; ===================================================================

;; For Phase A testing, we often have the parsed (cast3-file ...)
;; directly from cast3fe, not a (flat-design ...) from the elaborator.
;; This function extracts the process body from a cast3-file.

(define (cast3c-convert-cast3-file sexp)
  ;; Find the module, then the reveal, then the process, then the chp body.
  (define (find-chp-body node)
    (cond
      ((not (pair? node)) #f)
      ((eq? (car node) 'chp) (cadr node))
      (else
       (let loop ((children (cdr node)))
         (if (null? children) #f
             (or (find-chp-body (car children))
                 (loop (cdr children))))))))

  ;; Port declarations are NOT included in the text.  They belong
  ;; in cellinfo, which is built separately by cast3c-build-cellinfo.

  (let ((chp-body (find-chp-body sexp)))
    (if chp-body
        (cast3c-convert-stmt chp-body)
        (error "No CHP body found in cast3-file"))))


;; ===================================================================
;; 7. Main entry point
;; ===================================================================

;; Convert a CHP-3 CHP body S-expression to cspc statement format.
;; This is the primary entry point for the adapter.
(define (chp3-to-cspc sexp)
  (cond
    ((and (pair? sexp) (eq? (car sexp) 'flat-design))
     (cast3c-convert-flat-design sexp))
    ((and (pair? sexp) (eq? (car sexp) 'cast3-file))
     (cast3c-convert-cast3-file sexp))
    (else
     ;; Assume it's a raw CHP statement
     (cast3c-convert-stmt sexp))))

(display "cast3c-adapter.scm loaded.")
(newline)
