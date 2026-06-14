
;; cast3c-lower.scm --- CHP-3 lowering pass
;;
;; Input:  CHP-3 AST from the elaborator (elab-resolve.scm output).
;;         Tags: assign, post-inc, post-dec, send, recv, if, nondet-if,
;;         do, nondet-do, loop, sequence, parallel, var1, block, chp,
;;         call, apply, repl-sel, repl-det-sel,
;;         repl-nondet-sel, sequential-loop, parallel-loop, eval,
;;         skip, ghost-assign, pragma, func-def, type-def, const-def,
;;         procedure-skeleton, task-def, func-forward,
;;         discard-assign, recv-discard.
;;         Expressions: member-access, enum-val, call, apply, pack,
;;         unpack, loop-expression, bitsize, bytesize, first,
;;         last, number, succ, pred, val, ord, b2i, i2b, rep, abstract,
;;         decode, some, nondet, none, set-union, set-intersect,
;;         set-diff, set-eq, set-ne, set-subset, set-literal,
;;         set-member.
;;
;; Output: cspc-compatible S-expressions.
;;         Tags: assign, increment, decrement, send, recv, if, do,
;;         sequence, parallel, var1, eval, skip, proc-call, apply,
;;         sequential-loop, parallel-loop, call-intrinsic,
;;         loop-expression, runtime-repl-if, local-if.
;;         Expressions: numeric literals, booleans, (id sym),
;;         member-access (for record fields), call-intrinsic,
;;         loop-expression, bitwise/arithmetic ops.
;;
;; What this pass does:
;;   - CHP-3-specific lowering ONLY:
;;     * Map post-inc/post-dec to cspc's increment/decrement
;;     * Resolve enum member-access to integer constants
;;     * Route calls through proc-tbl (proc-call vs apply)
;;     * Compute type intrinsics (first, last, bitsize, number)
;;     * Emit call-intrinsic for succ/pred/ord/val/b2i/i2b/pack/unpack
;;     * Lower rep/abstract/decode via encoding tables
;;     * Lower set operations to bitwise ops
;;     * Expand replicated guards
;;     * Alpha-rename shadowed variables (#65)
;;     * Flatten block nodes to sequences
;;
;; What this pass does NOT do:
;;   - No boolean-to-integer conversion (REJECTED_PATTERNS.md)
;;   - No FCSP feature reimplementation --- cspc handles FCSP natively
;;   - No task/function inlining (cspc's inline.scm does that)
;;   - No guard tag emission (REJECTED_PATTERNS.md)
;;
;; Reference: cast3/doc/adapter-elimination-plan-v2.tex, Phases 3-4.

;; Override peel-array to handle open-array types.
;; The compiled cspclib version only handles (array range elem);
;; CHP-3 open-array formals produce (open-array elem).
(define (peel-array t)
  (if (or (not (pair? t))
          (not (or (eq? 'array (car t)) (eq? 'open-array (car t)))))
      (error "peel-array : not an array type " t)
      (if (eq? 'open-array (car t))
          (cadr t)          ;; (open-array elem) → elem
          (get-array-type-elem t))))

;; ===================================================================
;; Open-array formal tracking
;; ===================================================================
;; Set of formal names that have open-array type.  Populated by
;; cast3c-register-open-array-formals! in cast3c-driver.scm before
;; the lowering pass runs.  Used by chp3-lower-expr to compile
;; number(a) → (id a__len), first(a) → 0, last(a) → (sub (id a__len) 1).

(define *open-array-formals* '())

;; Enum-typed variable registry: ((sym . count) ...)
;; Built from var1 declarations; used by succ/pred bounds checks.
(define *enum-typed-vars* '())

(define (register-enum-typed-var! sym count)
  (if (not (assq sym *enum-typed-vars*))
      (set! *enum-typed-vars* (cons (cons sym count) *enum-typed-vars*))))

(define (lookup-enum-var-count sym)
  (let ((e (assq sym *enum-typed-vars*)))
    (if e (cdr e) #f)))

(define (cast3c-is-open-array-formal? sym)
  (memq sym *open-array-formals*))

(define (open-array-len-sym name)
  (string->symbol
   (string-append (symbol->string name) "__len")))

;; Resolve a type name from various formats.
;; Names from the parser are always symbols.
(define (lower-resolve-type-name ty-expr)
  (cond
    ((symbol? ty-expr) ty-expr)
    ((not (pair? ty-expr)) #f)
    ((memq (car ty-expr) '(named-type id))
     (get-named-type-name ty-expr))
    (else #f)))

;; Normalize array type bounds.  The parser emits three formats:
;;   NEW: (array (subrange-type lo hi) elem-type) — 2 children
;;   CSPC: (array (range lo hi) elem-type) — 2 children (cspc format)
;;   ENUM: (array (id EnumName) elem-type) — 2 children (enum index)
;;   OLD: (array lo hi elem-type) — 3 children (elaborated output)
;; Returns (lo hi elem) regardless of format.
;; For enum-indexed arrays, resolves the enum to (0 N-1) bounds.
(define (array-type-bounds ty)
  (let ((first-child (get-array-type-index ty)))
    (cond
      ;; NEW format: (subrange-type lo hi) + elem  OR  cspc (range lo hi) + elem
      ((and (pair? first-child)
            (memq (car first-child) '(subrange-type range)))
       (list (cadr first-child) (caddr first-child) (get-array-type-elem ty)))
      ;; RESOLVED-ENUM: the elaborator resolved the enum reference
      ;; to an (enum-type val ...) node. Count members directly.
      ((and (pair? first-child) (eq? (car first-child) 'enum-type))
       (let ((count (length (cdr first-child))))
         (if (> count 0)
             (list 0 (- count 1) (get-array-type-elem ty))
             (list 0 0 (get-array-type-elem ty)))))
      ;; UNRESOLVED ENUM: (id Name), (named-type Name), or
      ;; (member-access (id Intf) Name) + elem.
      ;; Resolve enum cardinality from symtab.
      ((and (pair? first-child)
            (memq (car first-child) '(id named-type member-access)))
       (let* ((name (cond
                      ((member-access? first-child)
                       ;; Qualified: Intf.Type → look up the member name
                       (sexp-name (member-access-field first-child)))
                      (else (get-named-type-name first-child))))
              (count (lower-enum-count name)))
         (if (and count (> count 0))
             (list 0 (- count 1) (get-array-type-elem ty))
             ;; Fallback: treat as subrange [0..0] (shouldn't happen)
             (list 0 0 (get-array-type-elem ty)))))
      ;; OLD format: lo hi elem (3 children after tag)
      (else
       (list (cadr ty) (caddr ty) (cadddr ty))))))

;; Counter for generating unique temp variable names in range checks.
(define *chp3-range-tmp-counter* 0)
(define (chp3-make-range-tmp!)
  (set! *chp3-range-tmp-counter* (+ *chp3-range-tmp-counter* 1))
  (string->symbol
   (string-append "chk_" (number->string *chp3-range-tmp-counter*))))

;; Counter for lifting abstract() decoding chains from expression
;; context to statement level.  Reset per process in chp3-lower.
(define *chp3-lift-temp-counter* 0)
(define (chp3-make-lift-temp!)
  (set! *chp3-lift-temp-counter* (+ *chp3-lift-temp-counter* 1))
  (string->symbol
   (string-append "abs_" (number->string *chp3-lift-temp-counter*))))

;; chp3-lift-abstract-in-expr : expr repr-env -> (lifted-expr . prefix-stmts)
;;   Walk an expression tree. For each abstract() node that would
;;   produce a local-if decoding chain (non-ordinal encoding, runtime
;;   value), replace it with a temp variable and emit a local-if
;;   assignment as a prefix statement.
;;   Input:  raw CHP-3 expression (before lowering).
;;   Output: (cons modified-expr list-of-prefix-statements).
;;   prefix-stmts are local-if assignments to temp variables.
;;   Pure except for *chp3-lift-temp-counter* mutation.
(define (chp3-lift-abstract-in-expr expr repr-env)
  (cond
    ;; Atoms: no lifting needed
    ((not (pair? expr)) (cons expr '()))
    ;; abstract(inner): check if this needs lifting
    ((eq? (sexp-tag expr) 'abstract)
     (let* ((inner (get-typed-op-expr expr))
            (type-name
             (if (> (length expr) 2)
                 (lower-resolve-type-name (get-typed-op-type expr))
                 (lower-lookup-repr-type inner repr-env))))
       (if (or (not type-name) (lower-enum-is-ordinal? type-name))
           ;; Ordinal encoding or unknown: no lifting needed
           (cons expr '())
           ;; Non-ordinal: check if inner is a constant
           (let ((lowered-inner (chp3-lower-expr inner repr-env)))
             (if (number? lowered-inner)
                 ;; Constant: fold inline, no lifting
                 (let ((ord (lower-enum-encoding-to-ordinal
                             type-name lowered-inner)))
                   (cons (if ord ord lowered-inner) '()))
                 ;; Runtime value: lift to temp variable
                 (let* ((tmp-sym (chp3-make-lift-temp!))
                        (tmp-id (make-id tmp-sym))
                        (table (lower-enum-encoding-table type-name))
                        ;; Build local-if that assigns ordinal to temp
                        (decode-stmt
                         (cons 'local-if
                           (append
                             (map (lambda (entry)
                                    (list (list '== lowered-inner (cdr entry))
                                          (make-assign tmp-id (car entry))))
                                  table)
                             (list (list 'else
                                     (make-assign tmp-id 0)))))))
                   (cons tmp-id (list decode-stmt))))))))
    ;; Recurse into subexpressions
    (else
     (let loop ((items (cdr expr))
                (new-items '())
                (all-prefixes '()))
       ;; Loop invariant: new-items holds already-processed children
       ;; in reverse order; all-prefixes holds prefix stmts collected
       ;; from all children processed so far.
       (if (null? items)
           (cons (cons (car expr) (reverse new-items)) all-prefixes)
           (let ((result (chp3-lift-abstract-in-expr (car items) repr-env)))
             (loop (cdr items)
                   (cons (car result) new-items)
                   (append all-prefixes (cdr result)))))))))

;; Extract the variable name from an LHS expression for type lookup.
;; Returns a symbol (simple or composite "var.field") or #f.
(define (lhs-var-name lhs)
  (cond
    ((id? lhs) (id-name lhs))
    ((and (pair? lhs) (eq? (sexp-tag lhs) 'member-access))
     (let ((base (member-access-base lhs))
           (field (member-access-field lhs)))
       (if (id? base)
           (string->symbol
            (string-append (symbol->string (id-name base))
                           "." (symbol->string (sexp-name field))))
           #f)))
    (else #f)))

;; Bit-width masking for unchecked integer types (bits[N], sbits[N]).
;; If lhs is an identifier whose declared type has a known width and
;; no range constraints, wrap rhs in (& rhs MASK) where MASK = 2^N - 1.
;; This implements wrapping arithmetic for bits[N].
(define (chp3-maybe-mask-rhs lhs rhs)
  (if (not (id? lhs)) rhs
      (let* ((name (id-name lhs))
             (ty (cast3c-lookup-proc-var-type name)))
        (if (and ty (integer-type? ty)
                 (number? (integer-type-width ty))
                 (null? (integer-type-interval ty)))
            ;; Unchecked type with known width — mask to N bits
            (let ((w (integer-type-width ty)))
              (if (integer-type-signed? ty)
                  ;; sbits[N]: cspc handles sign extension via sint(N),
                  ;; but we still need to mask to prevent overflow.
                  ;; The compiled codegen's sint assignment already masks;
                  ;; only wrap unsigned for now.
                  rhs
                  ;; bits[N]: mask to N bits
                  (list '& rhs (- (expt 2 w) 1))))
            rhs))))

;; Range check assertion for checked types (nat[lo..hi], unbounded nat).
;; If lhs is an identifier whose declared type is a checked integer,
;; emit (eval (call-intrinsic assert CONDITION)) that aborts on violation.
;; Returns the assert statement or #f if no check needed.
(define (chp3-maybe-range-assert lhs)
  (let* ((name (cond
                ((id? lhs) (id-name lhs))
                ;; member-access: look up "var.field" composite key
                ((and (pair? lhs) (eq? (sexp-tag lhs) 'member-access))
                 (let ((base (member-access-base lhs))
                       (field (member-access-field lhs)))
                   (if (id? base)
                       (string->symbol
                        (string-append (symbol->string (id-name base))
                                       "." (symbol->string (sexp-name field))))
                       #f)))
                (else #f)))
         (ty (if name (cast3c-lookup-proc-var-type name) #f)))
        (if (not (and ty (cast3c-checked-type? ty))) #f
            (let ((range (cast3c-type-range ty)))
              (if (not range) #f
                  (let ((lo (car range))
                        (hi (cadr range)))
                    (cond
                     ;; Bounded range: lo <= x <= hi
                     ((and (number? lo) (number? hi))
                      (list 'eval (list 'call-intrinsic 'assert
                                        (list '&& (list '>= lhs lo)
                                                  (list '<= lhs hi)))))
                     ;; Unbounded nat: x >= 0 (no upper bound)
                     ((and (number? lo) (not hi))
                      (list 'eval (list 'call-intrinsic 'assert
                                        (list '>= lhs lo))))
                     (else #f))))))))

;; Compute bit-width directly from a type expression (#124).
;; Handles both cspc-format and raw CHP-3 type expressions.
(define (lower-bitsize-of-type ty)
  (cond
    ((not (pair? ty)) #f)
    ;; cspc format: (integer CONST? SIGNED? WIDTH INTERVAL)
    ((integer-type? ty)
     (let ((w (integer-type-width ty)))
       (cond
         ;; Width is a number — use it directly
         ((number? w) w)
         ;; No width but has interval — compute from range bounds
         ((pair? (integer-type-interval ty))
          (let* ((interval (integer-type-interval ty))
                 (lo (lower-lit-value (car interval) #f))
                 (hi (lower-lit-value (cadr interval) #f)))
            (if (and (number? lo) (number? hi))
                (if (integer-type-signed? ty)
                    (cast3c-signed-width lo hi)
                    (cast3c-ceiling-log2 (+ (- hi lo) 1)))
                #f)))
         (else #f))))
    ;; bool
    ((eq? (car ty) 'boolean) 1)
    ;; cspc format: (string _)
    ((eq? (car ty) 'string) #f)
    ;; nil (sync-only)
    ((eq? (car ty) 'nil-type) 0)
    ;; enum-type: ceil(log2(count))
    ((enum-type? ty)
     (cast3c-ceiling-log2 (length (enum-type-vals ty))))
    ;; record-type: sum of field bitsizes
    ((eq? (car ty) 'record-type)
     (let loop ((fs (cdr ty)) (total 0))
       (cond ((null? fs) total)
             ((and (pair? (car fs)) (eq? (caar fs) 'field))
              (let ((fw (lower-bitsize-of-type (field-type (car fs)))))
                (if (number? fw) (loop (cdr fs) (+ total fw)) #f)))
             (else (loop (cdr fs) total)))))
    ;; array-type: (hi-lo+1) * elem_bitsize
    ((eq? (car ty) 'array)
     (let* ((bounds (array-type-bounds ty))
            (lo (car bounds)) (hi (cadr bounds))
            (ew (lower-bitsize-of-type (caddr bounds))))
       (if (and (number? lo) (number? hi) (number? ew))
           (* (+ 1 (- hi lo)) ew) #f)))
    ;; named-type / id: resolve through symtab
    ((memq (car ty) '(named-type id))
     (let* ((name (get-named-type-name ty))
            (w (lower-type-width name)))
       (or w (let ((td (lower-type-def name)))
               (if td (lower-bitsize-of-type td) #f)))))
    (else #f)))

;; Width extraction for sized-integer types.
(define (lower-type-width-of ty)
  (cond
    ((not (pair? ty)) #f)
    ((integer-type? ty)
     (let ((w (integer-type-width ty))) (if (number? w) w #f)))
    (else (let ((w (cadr ty))) (if (number? w) w #f)))))

;; Resolve a const expression to a number using the symtab.
;; Handles (id W) → lookup W in symtab, and simple arithmetic
;; on const references: (sub (id N) 1), (add (id A) (id B)), etc.
(define (lower-resolve-const-expr expr)
  (cond
    ((number? expr) expr)
    ((not (pair? expr)) expr)
    ;; (id Name): look up as const in symtab
    ((id? expr)
     (let ((v (symtab-const-value (id-name expr) *lower-scope-id*)))
       (if (and v (number? v)) v expr)))
    ;; Arithmetic on const expressions
    ((memq (car expr) '(add +))
     (let ((a (lower-resolve-const-expr (get-binop-lhs expr)))
           (b (lower-resolve-const-expr (get-binop-rhs expr))))
       (if (and (number? a) (number? b)) (+ a b) expr)))
    ((memq (car expr) '(sub -))
     (if (null? (cddr expr))
         ;; Unary: (- X)
         (let ((a (lower-resolve-const-expr (get-unop-arg expr))))
           (if (number? a) (- a) expr))
         ;; Binary: (- A B)
         (let ((a (lower-resolve-const-expr (get-binop-lhs expr)))
               (b (lower-resolve-const-expr (get-binop-rhs expr))))
           (if (and (number? a) (number? b)) (- a b) expr))))
    ((memq (car expr) '(mul *))
     (let ((a (lower-resolve-const-expr (get-binop-lhs expr)))
           (b (lower-resolve-const-expr (get-binop-rhs expr))))
       (if (and (number? a) (number? b)) (* a b) expr)))
    ;; number(EnumType): look up enum count
    ((eq? (car expr) 'number)
     (let ((tn (lower-resolve-type-name (get-typed-op-expr expr))))
       (if tn (let ((c (lower-enum-count tn)))
                (if (> c 0) c expr))
           ;; Try raw (enum-type ...) from generic substitution
           (or (raw-enum-type-count (get-typed-op-expr expr)) expr))))
    (else expr)))

;; Extract numeric value, evaluating simple arithmetic.
(define (lower-lit-value x default)
  (cond
    ((number? x) x)
    ;; Unary negation: (- N) or (neg N) with one operand
    ((and (pair? x) (memq (car x) '(sub - neg))
          (pair? (cdr x)) (null? (cddr x)))
     (let ((a (lower-lit-value (get-unop-arg x) #f)))
       (if a (- a) default)))
    ;; Binary subtraction: (- A B) or (sub A B)
    ((and (pair? x) (memq (car x) '(sub -)))
     (let ((a (lower-lit-value (get-binop-lhs x) #f))
           (b (lower-lit-value (get-binop-rhs x) #f)))
       (if (and a b) (- a b) default)))
    ((and (pair? x) (memq (car x) '(add +)))
     (let ((a (lower-lit-value (get-binop-lhs x) #f))
           (b (lower-lit-value (get-binop-rhs x) #f)))
       (if (and a b) (+ a b) default)))
    (else default)))

;; Find char index in string, or #f.
(define (lower-string-index-of s ch)
  (let loop ((i 0))
    (cond ((>= i (string-length s)) #f)
          ((char=? (string-ref s i) ch) i)
          (else (loop (+ i 1))))))

;; Substitute (id sym) matching name with value in an sexp tree.
;; name may be a symbol or string; compare via eq? on symbols.
(define (lower-subst-ident sexp name value)
  (let ((name-sym (if (string? name) (string->symbol name) name)))
    (cond
     ((not (pair? sexp)) sexp)
     ;; (id name) → value
     ((and (id? sexp) (pair? (cdr sexp))
           (eq? (sexp-name (id-name sexp)) name-sym))
      value)
     ;; (loop-var name) → value (elaboration-time loop variable)
     ((and (eq? (car sexp) 'loop-var) (pair? (cdr sexp))
           (eq? (sexp-name (cadr sexp)) name-sym))
      value)
     (else (map (lambda (c) (lower-subst-ident c name-sym value)) sexp)))))


;; --- Symbol table scope for the current lowering pass ---
;; Set by chp3-lower at the start of each process lowering.
;; Wrappers below use this for symtab lookups, falling back to
;; flat registries when the symtab returns #f.
(define *lower-scope-id* 0)

;; Counters for tracking symtab vs registry usage.
(define *lower-symtab-hits* 0)
(define *lower-registry-fallbacks* 0)

;; --- Symtab-first wrappers ---
;; Each tries the hierarchical symtab first, falls back to the
;; flat registry if not found.  Increments the appropriate counter.

(define (lower-enum-info name)
  (let* ((sym (if (string? name) (string->symbol name) name))
         (st (symtab-enum-info sym *lower-scope-id*)))
    (if st
        (begin (set! *lower-symtab-hits* (+ *lower-symtab-hits* 1)) st)
        #f)))

(define (lower-enum-encoding name)
  (let* ((sym (if (string? name) (string->symbol name) name))
         (st (symtab-enum-encoding sym *lower-scope-id*)))
    (if st
        (begin (set! *lower-symtab-hits* (+ *lower-symtab-hits* 1)) st)
        'ord)))

(define (lower-enum-is-ordinal? name)
  (eq? (lower-enum-encoding name) 'ord))

(define (lower-enum-count name)
  (let ((info (lower-enum-info name)))
    (if info (length info) 0)))

(define (lower-enum-lookup enum-name value-name)
  (let ((info (lower-enum-info enum-name)))
    (if info
        ;; enum-info keys are symbols (normalized in serialize-env.scm).
        (let* ((vsym (if (string? value-name) (string->symbol value-name) value-name))
               (pair (assoc vsym info)))
          (if pair (cdr pair) #f))
        #f)))

(define (lower-enum-encoding-table name)
  ;; Returns ((ordinal . encoded-value) ...) for non-ordinal encodings.
  ;; info is ((value-name . encoded-value) ...) in declaration order,
  ;; so ordinal is the position (0, 1, 2, ...).
  (let ((info (lower-enum-info name)))
    (if info
        (let loop ((pairs info) (i 0) (acc '()))
          (if (null? pairs)
              (reverse acc)
              (loop (cdr pairs) (+ i 1)
                    (cons (cons i (cdr (car pairs))) acc))))
        '())))

(define (lower-enum-encoding-to-ordinal name encoded-val)
  ;; Reverse lookup: encoded value → ordinal position.
  ;; info is ((value-name . encoded-value) ...) in declaration order.
  (let ((info (lower-enum-info name)))
    (if info
        (let loop ((pairs info) (i 0))
          (cond ((null? pairs) #f)
                ((= (cdr (car pairs)) encoded-val) i)
                (else (loop (cdr pairs) (+ i 1)))))
        #f)))

(define (lower-type-def name)
  (let* ((sym (if (string? name) (string->symbol name) name))
         (st (symtab-source-type sym *lower-scope-id*)))
    (if st
        (begin (set! *lower-symtab-hits* (+ *lower-symtab-hits* 1)) st)
        #f)))

(define (lower-type-width name)
  (let* ((sym (if (string? name) (string->symbol name) name))
         (st (symtab-type-width sym *lower-scope-id*)))
    (if st
        (begin (set! *lower-symtab-hits* (+ *lower-symtab-hits* 1)) st)
        #f)))

;; Resolve a represents-type expression to its enum type name.
;; Used when building the local repr-env from var1 declarations.
;; Returns the enum type name (symbol) or #f.
(define (lower-resolve-repr-type type-expr)
  (cond
    ;; Direct enum name with non-ordinal encoding
    ((let ((n (lower-resolve-type-name type-expr)))
       (and n (lower-enum-info n)
            (not (lower-enum-is-ordinal? n)) n))
     => (lambda (n) n))
    ;; Inline represents-type expression: find the base enum, then search
    ;; for a represents-type name that has non-ordinal encoding.
    ((represents-type? type-expr)
     (let* ((inner (represents-type-abs type-expr))
            (names (if (enum-type? inner)
                       (map (lambda (v) (if (string? v) (string->symbol v) v))
                            (enum-type-vals inner)) '()))
            ;; Find the base enum name
            (base-name (symtab-find-enum-by-values names)))
       ;; The base enum has ordinal encoding. Search for a type-def
       ;; whose enum-info has the same values but non-ordinal encoding.
       (if base-name
           (or (symtab-find-non-ordinal-enum-by-values names)
               base-name)
           #f)))
    ;; Named type alias that resolves to a represents-type (e.g., (id ch_oh))
    ;; Return the represents-type name itself — the encoding is stored under
    ;; that name in the symtab, not under the base enum name.
    ((let ((n (lower-resolve-type-name type-expr)))
       (and n (let ((td (lower-type-def n)))
                (and td (represents-type? td) n))))
     => (lambda (n) n))
    (else #f)))

;; Track set-typed variables for operator disambiguation.
;; When + is applied to set-typed variables, it means union (|),
;; not arithmetic addition.
(define *chp3-set-typed-vars* '())

(define (chp3-is-set-type? type-expr)
  ;; Check if type-expr is or resolves to a set type.
  (cond
    ((and (pair? type-expr) (eq? (car type-expr) 'set-type)) #t)
    (else
     (let ((n (lower-resolve-type-name type-expr)))
       (if n
           (let ((td (lower-type-def n)))
             (and td (pair? td) (eq? (car td) 'set-type)))
           #f)))))

(define (chp3-register-set-typed-var! var-name type-expr)
  ;; Register simple set-typed variable.
  (if (chp3-is-set-type? type-expr)
      (set! *chp3-set-typed-vars*
            (cons var-name *chp3-set-typed-vars*)))
  ;; Also register record fields that are set-typed.
  (if (and (pair? type-expr) (eq? (car type-expr) 'record-type))
      (for-each
       (lambda (f)
         (if (field? f)
             (let ((fty (field-type f)))
               (if (chp3-is-set-type? fty)
                   (set! *chp3-set-typed-vars*
                         (cons (string->symbol
                                (string-append (symbol->string var-name)
                                               "." (symbol->string (field-name f))))
                               *chp3-set-typed-vars*))))))
       (record-type-fields type-expr))))

(define (chp3-is-set-expr? expr)
  ;; Returns #t if expr is a set-typed variable or record field reference.
  (cond
   ((id? expr)
    (memq (id-name expr) *chp3-set-typed-vars*))
   ;; member-access: check "var.field" composite key
   ((and (pair? expr) (eq? (sexp-tag expr) 'member-access))
    (let ((base (member-access-base expr))
          (field (member-access-field expr)))
      (and (id? base)
           (memq (string->symbol
                  (string-append (symbol->string (id-name base))
                                 "." (symbol->string (sexp-name field))))
                 *chp3-set-typed-vars*))))
   (else #f)))

;; Look up a variable's represents-type in the local repr-env.
;; repr-env is an alist of (var-name . enum-type-name) built from
;; var1 declarations encountered in the current scope.
(define (lower-lookup-repr-type var-expr repr-env)
  (cond
   ((id? var-expr)
    (let* ((sym (id-name var-expr))
           (name (if (string? sym) (string->symbol sym) sym)))
      (let ((e (assoc name repr-env)))
        (if e (cdr e) #f))))
   ;; member-access: look up (var . field) key for record field types
   ((and (pair? var-expr) (eq? (sexp-tag var-expr) 'member-access))
    (let* ((base (member-access-base var-expr))
           (field (member-access-field var-expr))
           (base-sym (if (id? base) (sexp-name (id-name base)) #f))
           (field-sym (sexp-name field)))
      (if base-sym
          (let ((e (assoc (cons base-sym field-sym) repr-env)))
            (if e (cdr e) #f))
          #f)))
   (else #f)))

;; Emit an encoding chain: ordinal → encoded value.
(define (lower-encoding-chain val-expr table)
  ;; Encoding chain in expression context: use local-if.
  ;; Statement-level callers handle this; expression-level callers
  ;; should use the assign handler's abstract path instead.
  (cons 'local-if
    (append
      (map (lambda (e) (list (list '== val-expr (car e)) (cdr e))) table)
      (list (list 'else val-expr)))))

;; Emit a decoding chain: encoded value → ordinal.
(define (lower-decoding-chain val-expr table)
  (cons 'local-if
    (append
      (map (lambda (e) (list (list '== val-expr (cdr e)) (car e))) table)
      (list (list 'else 0)))))

;; ===================================================================
;; Type intrinsic helpers: first(T), last(T), val(n,T)
;; ===================================================================

(define (lower-type-first ty)
  (cond
    ((not (pair? ty)) 0)
    ((integer-type? ty)
     (let ((signed (integer-type-signed? ty)) (width (integer-type-width ty)))
       (if (and signed (number? width)) (- (expt 2 (- width 1))) 0)))
    ((eq? (car ty) 'boolean) #f)
    ((enum-type? ty)
     (let ((vals (enum-type-vals ty)))
       (if (null? vals) 0
           (let ((hit (symtab-lookup-enum-constant (car vals))))
             (if hit (cdr hit) 0)))))
    ((represents-type? ty) (lower-type-first (represents-type-abs ty)))
    ((memq (car ty) '(named-type id))
     (let ((name (get-named-type-name ty)))
       (let ((ud (lower-type-def name)))
         (if ud (lower-type-first ud)
             (let ((info (lower-enum-info name)))
               (if (and info (pair? info))
                   (cdr (car info)) 0))))))
    (else 0)))

(define (lower-type-last ty)
  (cond
    ((not (pair? ty)) 0)
    ((integer-type? ty)
     (let ((signed (integer-type-signed? ty)) (width (integer-type-width ty)))
       (if (number? width)
           (if signed (- (expt 2 (- width 1)) 1) (- (expt 2 width) 1))
           0)))
    ((eq? (car ty) 'boolean) #t)
    ((enum-type? ty)
     (let ((vals (enum-type-vals ty)))
       (if (null? vals) 0
           (let ((hit (symtab-lookup-enum-constant (car (reverse vals)))))
             (if hit (cdr hit) (- (length vals) 1))))))
    ((represents-type? ty) (lower-type-last (represents-type-abs ty)))
    ((memq (car ty) '(named-type id))
     (let ((name (get-named-type-name ty)))
       (let ((ud (lower-type-def name)))
         (if ud (lower-type-last ud)
             (let ((info (lower-enum-info name)))
               (if (and info (pair? info))
                   (let loop ((vs info) (last-v 0))
                     (if (null? vs) last-v (loop (cdr vs) (cdr (car vs)))))
                   0))))))
    (else 0)))

;; ===================================================================
;; Expression lowering
;; ===================================================================

;; Lower a CHP-3 expression to cspc format.
;; repr-env: alist of (var-name . enum-type-name) from enclosing var1 decls.
;;   Used to infer the type for abstract(expr) when no explicit type is given.
(define (chp3-lower-expr expr . env-args)
  (let* ((repr-env (if (null? env-args) '() (car env-args)))
         (lower (lambda (e) (chp3-lower-expr e repr-env))))
  (cond
    ((number? expr) expr)
    ((boolean? expr) expr)
    ((string? expr) expr)
    ((not (pair? expr)) expr)
    ((null? expr) expr)

    ;; --- Enum value: (enum-val TYPE VALUE) → bare integer ---
    ;; The elaborator wraps first()/last() results to preserve enum
    ;; type info; strip the wrapper — cspc needs the integer.
    ((eq? (car expr) 'enum-val)
     (lower (get-enum-val-value expr)))

    ;; --- Enum/constant member-access ---
    ((eq? (car expr) 'member-access)
     (let* ((base-raw (member-access-base expr))
            (field-sym (member-access-field expr))
            (field-key (if (string? field-sym) (string->symbol field-sym) field-sym))
            (base-name (if (id? base-raw)
                           (id-name base-raw)
                           #f))
            (enum-val (if base-name (lower-enum-lookup base-name field-key) #f)))
       (if enum-val enum-val
           (let* ((const-val (or (if base-name
                                     (symtab-qualified-const-value base-name field-key 0)
                                     #f)
                                 (symtab-const-value-strict field-key 0))))
             (if const-val
                 (if (number? const-val) const-val (lower const-val))
                 (list 'member-access (lower base-raw) field-sym))))))

    ;; --- apply: proc-tbl lookup and qualified calls ---
    ;; Handles (apply (id name) args) and (apply (member-access (id I) N) args).
    ;; Builtins (b2i, i2b, ord, val, succ, pred) pass through to cspc as-is.
    ((eq? (car expr) 'apply)
     (let* ((callee (apply-callee expr))
            (name (cond
                    ((id? callee)
                     (id-name callee))
                    ((and (pair? callee) (eq? (car callee) 'member-access))
                     (let ((field (member-access-field callee)))
                       (cond ((string? field) (string->symbol field))
                             ((symbol? field) field)
                             (else #f))))
                    (else #f)))
            (is-proc (and name *the-proc-tbl*
                          (not (eq? (*the-proc-tbl* 'retrieve name)
                                    '*hash-table-search-failed*)))))
       (cond
        ;; abort: convert to assert(false) since cspc codegen emits
        ;; Process.Halt which doesn't exist in CspCompiledProcess.
        ((eq? name 'abort) (list 'call-intrinsic 'assert #f))
        ;; ord on a plain identifier is identity: the variable
        ;; already holds the ordinal value.
        ((and (eq? name 'ord)
              (pair? (apply-args expr))
              (id? (lower (car (apply-args expr)))))
         (lower (car (apply-args expr))))
        ;; succ/pred: emit plain call-intrinsic.
        ;; Enum bounds checking is handled at statement level (see assign handler).
        ((and (memq name '(succ pred))
              (pair? (apply-args expr)))
         (list 'call-intrinsic name (lower (car (apply-args expr)))))
        ;; Ghost operations: erased at compile time.  Ghost expressions
        ;; that can fail (map_get, unwrap) compile to assert(false).
        ;; Ghost state has no runtime representation; the compiler
        ;; conservatively rejects ghost-expression use at runtime.
        ((memq name '(map_get map_has map_empty unwrap is_some is_none
                      ghost-seq-length ghost-set-card))
         (list 'call-intrinsic name))
        (is-proc
         (cons 'proc-call (cons name (map lower (apply-args expr)))))
        (else
         (cons 'apply (map lower (cdr expr)))))))

    ;; --- Pack/unpack intrinsics ---
    ((eq? (car expr) 'pack)
     (list 'call-intrinsic 'pack (lower (get-typed-op-expr expr))))
    ((unpack? expr)
     (list 'call-intrinsic 'unpack (lower (unpack-expr expr))))

    ;; --- Type intrinsics ---
    ((eq? (car expr) 'bitsize)
     (let ((tn (lower-resolve-type-name (get-typed-op-expr expr))))
       (or (and tn (lower-type-width tn))
           (lower-bitsize-of-type (get-typed-op-expr expr)))))
    ((eq? (car expr) 'bytesize)
     (let* ((tn (lower-resolve-type-name (get-typed-op-expr expr)))
            (bits (or (and tn (lower-type-width tn))
                      (lower-bitsize-of-type (get-typed-op-expr expr)))))
       (if (number? bits) (quotient (+ bits 7) 8) bits)))
    ((eq? (car expr) 'first)
     ;; Open-array formal: first(a) is always 0 (M3 reindexing).
     (let ((arg (get-typed-op-expr expr)))
       (if (and (id? arg) (cast3c-is-open-array-formal? (id-name arg)))
           0
           (lower-type-first arg))))
    ((eq? (car expr) 'last)
     ;; Open-array formal: last(a) = a__len - 1.
     (let ((arg (get-typed-op-expr expr)))
       (if (and (id? arg) (cast3c-is-open-array-formal? (id-name arg)))
           (list '- (list 'id (open-array-len-sym (id-name arg))) 1)
           (lower-type-last arg))))
    ((eq? (car expr) 'number)
     ;; Open-array formal: number(a) → (id a__len).
     (let ((arg (get-typed-op-expr expr)))
       (if (and (id? arg) (cast3c-is-open-array-formal? (id-name arg)))
           (list 'id (open-array-len-sym (id-name arg)))
           (let ((tn (lower-resolve-type-name arg)))
             (if tn (let ((c (lower-enum-count tn)))
                      (if (> c 0) c (lower arg)))
                 (lower arg))))))

    ;; --- succ/pred: emit call-intrinsic with enum bounds check ---
    ;; LRM §13.14: succ(last(T)) and pred(first(T)) are runtime errors.
    ;; When the argument has a known enum type, emit a bounds-checking
    ;; assertion before the operation.
    ((eq? (car expr) 'succ)
     (let* ((arg (get-typed-op-expr expr))
            (lowered (lower arg))
            ;; Check if arg is an enum-typed variable
            (var-type (and (id? arg)
                          (lower-type-def (id-name arg))))
            (enum-count (and var-type (enum-type? var-type)
                            (length (get-enum-type-vals var-type)))))
       (if (and enum-count (> enum-count 0))
           ;; Emit: assert(x < N-1) then x+1
           ;; The assert is lowered to a call-intrinsic assert which
           ;; generates CspIntrinsics.assert at codegen time.
           (list 'call-intrinsic 'succ-checked lowered (- enum-count 1))
           (list 'call-intrinsic 'succ lowered))))
    ((eq? (car expr) 'pred)
     (let* ((arg (get-typed-op-expr expr))
            (lowered (lower arg))
            (var-type (and (id? arg)
                          (lower-type-def (id-name arg))))
            (is-enum (and var-type (enum-type? var-type))))
       (if is-enum
           (list 'call-intrinsic 'pred-checked lowered 0)
           (list 'call-intrinsic 'pred lowered))))
    ((eq? (car expr) 'val)
     (if (pair? (cddr expr))
         (list 'call-intrinsic 'val (lower (get-typed-op-expr expr)) (get-typed-op-type expr))
         (list 'call-intrinsic 'val (lower (get-typed-op-expr expr)))))
    ((eq? (car expr) 'ord)
     (let ((lowered-arg (lower (get-typed-op-expr expr))))
       ;; ord on a plain identifier is identity: the variable already
       ;; holds the ordinal value. Wrapping in call-intrinsic ord would
       ;; generate a Mpz.set_ui which fails on DynamicInt operands.
       (if (id? lowered-arg) lowered-arg
           (list 'call-intrinsic 'ord lowered-arg))))

    ;; --- b2i/i2b (standalone, not via call) ---
    ((eq? (car expr) 'b2i)
     (list 'call-intrinsic 'b2i (lower (get-typed-op-expr expr))))
    ((eq? (car expr) 'i2b)
     (list 'call-intrinsic 'i2b (lower (get-typed-op-expr expr))))

    ;; --- rep/abstract/decode ---
    ;; rep(expr, T): T is the explicit type argument (3rd element).
    ((eq? (car expr) 'rep)
     (let* ((v (lower (get-typed-op-expr expr)))
            (tn (lower-resolve-type-name (get-typed-op-type expr))))
       (if (or (not tn) (lower-enum-is-ordinal? tn)) v
           (let ((table (lower-enum-encoding-table tn)))
             (if (number? v)
                 (let ((enc (assoc v table))) (if enc (cdr enc) v))
                 (lower-encoding-chain v table))))))
    ;; abstract(expr): infer type from expr's declaration via repr-env.
    ;; Maps encoding value → ordinal for non-ordinal encodings.
    ((eq? (car expr) 'abstract)
     (let ((v (lower (get-typed-op-expr expr))))
       (let ((tn (if (> (length expr) 2)
                     (lower-resolve-type-name (get-typed-op-type expr))
                     (lower-lookup-repr-type (get-typed-op-expr expr) repr-env))))
         (if (or (not tn) (lower-enum-is-ordinal? tn)) v
             (let ((table (lower-enum-encoding-table tn)))
               (if (number? v)
                   (let ((ord (lower-enum-encoding-to-ordinal tn v)))
                     (if ord ord v))
                   ;; Runtime value: return as-is. The statement-level
                   ;; handler lifts abstract() via chp3-lift-abstract-in-expr,
                   ;; emitting a local-if decoding chain as a prefix.
                   v))))))
    ;; decode(expr, T): validate bit pattern is a valid encoding value.
    ;; The result is the encoding value itself (stored in T-typed var).
    ((eq? (car expr) 'decode)
     (let* ((v (lower (get-typed-op-expr expr)))
            (tn (lower-resolve-type-name (get-typed-op-type expr))))
       (if (or (not tn) (lower-enum-is-ordinal? tn)) v
           (let ((table (lower-enum-encoding-table tn)))
             (if (number? v)
                 ;; Validate: check the bit pattern is a known encoding.
                 (let ((ord (lower-enum-encoding-to-ordinal tn v)))
                   (if ord v (list 'call-intrinsic 'assert #f)))
                 v)))))

    ;; --- some/nondet/none ---
    ((eq? (car expr) 'some) (lower (get-typed-op-expr expr)))
    ((memq (car expr) '(nondet none)) 0)

    ;; --- Set operations → bitwise ops ---
    ((eq? (car expr) 'set-union)
     (list '| (lower (get-binop-lhs expr)) (lower (get-binop-rhs expr))))
    ((eq? (car expr) 'set-intersect)
     (list '& (lower (get-binop-lhs expr)) (lower (get-binop-rhs expr))))
    ((eq? (car expr) 'set-diff)
     (list '& (lower (get-binop-lhs expr))
              (list 'not (lower (get-binop-rhs expr)))))
    ((eq? (car expr) 'set-eq)
     (list '== (lower (get-binop-lhs expr)) (lower (get-binop-rhs expr))))
    ((eq? (car expr) 'set-ne)
     (list '!= (lower (get-binop-lhs expr)) (lower (get-binop-rhs expr))))
    ((eq? (car expr) 'set-subset)
     (list '== (list '& (lower (get-binop-lhs expr))
                        (list 'not (lower (get-binop-rhs expr)))) 0))

    ;; --- Set-literal → bitmask constant ---
    ((eq? (car expr) 'set-literal)
     (let* ((members (cddr expr))
            (ordinals (map (lambda (m)
                            (cond
                              ((number? m) m)
                              ((or (string? m) (symbol? m))
                               (let ((ms (if (symbol? m) (symbol->string m) m)))
                                 (let ((dot (lower-string-index-of ms #\.)))
                                   (if dot
                                       (or (lower-enum-lookup
                                            (substring ms 0 dot)
                                            (substring ms (+ dot 1) (string-length ms))) 0)
                                       (let ((ms-sym (string->symbol ms)))
                                         ;; Try symtab lookup first: search current scope
                                         ;; for a const binding with this name
                                         (let ((sv (symtab-const-value ms-sym *lower-scope-id*)))
                                           (if (and sv (number? sv))
                                               (begin (set! *lower-symtab-hits*
                                                           (+ *lower-symtab-hits* 1))
                                                      sv)
                                               ;; Symtab didn't find it — error or default to 0
                                               0)))))))
                              (else (let ((v (lower m)))
                                      (if (number? v) v 0)))))
                          members)))
       (apply + (map (lambda (ord) (expt 2 ord)) ordinals))))

    ;; --- Set-member → bit test ---
    ((eq? (car expr) 'set-member)
     (let* ((test-expr (lower (get-binop-lhs expr)))
            (set-expr (get-binop-rhs expr))
            (resolved
             (if (id? set-expr)
                 (let ((name (id-name set-expr)))
                   (or (let ((c (symtab-const-value-strict name 0)))
                         (if (and c (pair? c) (eq? (car c) 'set-literal))
                             c #f))
                       (let ((td (lower-type-def name)))
                         (if (and td (pair? td) (eq? (car td) 'set-literal))
                             td #f))
                       set-expr))
                 set-expr))
            (runtime-var (or (id? resolved)
                            (and (pair? resolved)
                                 (eq? (car resolved) 'member-access)))))
       (cond
         (runtime-var
           ;; Runtime set variable or field: (s >> test) & 1
           (list '!= (list '& (list '>> (lower resolved) test-expr) 1) 0))
         ;; Constant set literal
         ((and (pair? resolved) (eq? (car resolved) 'set-literal))
           (let ((lowered (lower resolved)))
             (if (number? lowered)
                 (list '!= (list '& (list '>> lowered test-expr) 1) 0)
                 0)))
         ;; Runtime set EXPRESSION (e.g., s.pending * s.mask)
         ((pair? resolved)
           (let ((lowered-set (lower resolved)))
             (list '!= (list '& (list '>> lowered-set test-expr) 1) 0)))
         ;; Expanded member list (legacy)
         (else
           (let* ((members (if (pair? resolved) (cdr resolved) '()))
                  (eqs (map (lambda (m)
                              (list '== test-expr (lower m)))
                            members)))
                 (cond ((null? eqs) 0)
                       ((null? (cdr eqs)) (car eqs))
                       (else (let fold ((rest (cdr eqs)) (acc (car eqs)))
                               (if (null? rest) acc
                                   (fold (cdr rest) (list '| acc (car rest))))))))))))

    ;; --- Set operators: + * - <= >= on set-typed operands ---
    ;; The parser uses + for union, * for intersect, - for diff,
    ;; <= for subset, >= for superset.
    ;; Detect by checking if either operand is a set-typed variable.
    ((and (memq (car expr) '(+ * - <= >=))
          (= (length expr) 3)
          (or (chp3-is-set-expr? (get-binop-lhs expr))
              (chp3-is-set-expr? (get-binop-rhs expr))))
     (let ((a (lower (get-binop-lhs expr)))
           (b (lower (get-binop-rhs expr))))
       (case (car expr)
         ((+) (list '| a b))
         ((*) (list '& a b))
         ((-) (list '& a (list 'not b)))
         ;; subset: a <= b ⟺ (a & b) = a
         ((<=) (list '== (list '& a b) a))
         ;; superset: a >= b ⟺ (a & b) = b
         ((>=) (list '== (list '& a b) b)))))

    ;; cond-expr: (cond-expr COND THEN ELSE) — conditional expression.
    ;; cspc doesn't handle cond-expr; lower to boolean logic:
    ;; (C && T) || (!C && E) — valid since T and E are boolean guards.
    ((eq? (car expr) 'cond-expr)
     (let ((c (lower (get-cond-expr-cond expr)))
           (t (lower (get-cond-expr-then expr)))
           (e (lower (get-cond-expr-else expr))))
       (list '|| (list '&& c t) (list '&& (list 'not c) e))))

    ;; --- Reduce expressions: (loop-expression VAR (range LO HI) OP BODY) ---
    ;; Unroll to cspc reduce form, or return identity for empty range.
    ((eq? (car expr) 'loop-expression)
     (let* ((var (cadr expr))
            (rng (caddr expr))
            (op  (cadddr expr))
            (body (car (cddddr expr)))
            (lo (lower (cadr rng)))
            (hi (lower (caddr rng))))
       ;; Check for empty range at compile time
       (if (and (number? lo) (number? hi) (> lo hi))
           ;; Empty range: return identity element for the operator
           (cond ((eq? op '+) 0)
                 ((eq? op '*) 1)
                 ((eq? op '&) -1)   ;; all-ones (bitwise AND identity)
                 ((eq? op '|) 0)
                 ((eq? op '^) 0)
                 (else 0))
           ;; Non-empty: lower to cspc reduce form
           (let ((cspc-tag (cond ((eq? op '+) 'reduce-add)
                                 ((eq? op '*) 'reduce-mul)
                                 ((eq? op '&) 'reduce-and)
                                 ((eq? op '|) 'reduce-or)
                                 ((eq? op '^) 'reduce-xor)
                                 (else 'reduce-add))))
             (list cspc-tag var (list 'range lo hi) (lower body))))))

    ;; --- cspc-native expressions: recurse into children ---
    ((memq (car expr) '(
        ;; Identifiers and literals
        id int-lit bool-lit string-lit qualified
        ;; Arithmetic
        + - * / % ** pow div mod neg pos
        ;; Comparison
        == != < > <= >= eq ne lt gt le ge
        ;; Bitwise
        & | ^ ~ not bit-and bit-or bit-xor bit-not
        ;; Shift
        << >> shl shr
        ;; Logical
        && || and or
        ;; Channel ops
        probe recv-expr peek-expr
        ;; Conditional expression (if-expr passes through; cond-expr handled above)
        if-expr
        ;; Array/record access
        array-access array-slice
        ;; Bit range
        bits
        ;; Type intrinsics handled upstream
        log2 abs min max string
        ;; Post-inc/dec as expressions
        post-inc post-dec
        ;; Reduction expressions
        reduce-add reduce-mul reduce-or reduce-and reduce-xor
        ;; Other cspc nodes
        call-intrinsic eval ident
        ;; Elaborated nodes
        ForceRange nondet
        ))
     (cons (car expr) (map lower (cdr expr))))

    ;; --- Default: error on unknown expression type ---
    (else (compiler-error "lower" "unknown expression type"
            `((tag . ,(if (pair? expr) (car expr) expr))
              (module . ,*the-prog-name*)
              (expr . ,expr)))))))


;; ===================================================================
;; Statement lowering
;; ===================================================================

;; Convert a guard clause, lowering sub-expressions.
;; repr-env: alist of (var-name . enum-type-name) from enclosing scope.
(define (chp3-lower-guard g repr-env)
  (cond
    ((and (pair? g) (eq? (car g) 'else))
     (list 'else (chp3-lower-stmt (get-guard-body g) repr-env)))
    ((and (pair? g) (pair? (guard-expr g)))
     (list (chp3-lower-expr (guard-expr g) repr-env) (chp3-lower-stmt (get-guard-body g) repr-env)))
    ((and (pair? g) (pair? (cdr g))
          (or (boolean? (car g)) (symbol? (car g)) (number? (car g))))
     (list (guard-expr g) (chp3-lower-stmt (get-guard-body g) repr-env)))
    (else (list #t (chp3-lower-stmt g repr-env)))))

;; Insert re-initialization assignments for var1 declarations inside
;; a do/nondet-do guard body.  Each var1 in the guard body gets an
;; (assign id default-value) immediately after, so loop-scoped
;; variables reset to their type's default on each iteration.
;; Guard format: (guard-expr body-stmt).
(define (chp3-reinit-guard-vars guard)
  (if (not (and (pair? guard) (pair? (cdr guard))))
      guard
      (let ((gexpr (guard-expr guard))
            (body (get-guard-body guard)))
        (list gexpr (chp3-insert-var-reinits body)))))

;; Walk a statement and insert (assign id 0) after each var1 decl.
;; Only touches sequences; var1 at top level is wrapped in a sequence.
(define (chp3-insert-var-reinits stmt)
  (cond
    ((not (pair? stmt)) stmt)
    ((eq? (car stmt) 'sequence)
     (let loop ((items (cdr stmt)) (acc '()))
       (if (null? items)
           (cons 'sequence (reverse acc))
           (let ((item (car items)))
             (if (and (pair? item) (eq? (car item) 'var1))
                 ;; After var1, insert assign to default (0 for integer/bool)
                 (let* ((decl (cadr item))
                        (id-node (cadr decl))
                        (ty (caddr decl))
                        (init (if (> (length decl) 3) (cadddr decl) 'none))
                        (default (cond
                                   ((and (not (eq? init 'none)) (number? init)) init)
                                   ((integer-type? ty) 0)
                                   ((and (pair? ty) (eq? (car ty) 'boolean)) 0)
                                   (else #f))))
                   (if default
                       (loop (cdr items)
                             (cons (make-assign id-node default)
                                   (cons item acc)))
                       (loop (cdr items) (cons item acc))))
                 (loop (cdr items) (cons item acc)))))))
    (else stmt)))

;; Resolve (else body) guards in a guard list.
;; Replace each (else body) with ((not expr) body) where expr is
;; the disjunction of all non-else guard expressions.
;; The cspc pipeline does not handle 'else as a guard keyword.
(define (chp3-resolve-else-guards guards)
  (let ((has-else (let check ((gs guards))
                    (cond ((null? gs) #f)
                          ((and (pair? (car gs)) (eq? (car (car gs)) 'else)) #t)
                          (else (check (cdr gs)))))))
    (if (not has-else)
        guards
        (let* ((other-exprs
                (let collect ((gs guards) (acc '()))
                  (if (null? gs) (reverse acc)
                      (let ((g (car gs)))
                        (if (and (pair? g) (not (eq? (car g) 'else)))
                            (collect (cdr gs) (cons (guard-expr g) acc))
                            (collect (cdr gs) acc))))))
               (neg-expr
                (cond ((null? other-exprs) #t)
                      ((null? (cdr other-exprs))
                       (list 'not (car other-exprs)))
                      (else
                       (list 'not
                         (let fold ((rest (cdr other-exprs))
                                    (acc (car other-exprs)))
                           (if (null? rest) acc
                               (fold (cdr rest) (list '| acc (car rest))))))))))
          (map (lambda (g)
                 (if (and (pair? g) (eq? (car g) 'else))
                     (list neg-expr (get-guard-body g))
                     g))
               guards)))))

;; Expand replicated guards, lowering each instance.
(define (chp3-expand-and-lower-guards guard-list repr-env)
  (let loop ((gs guard-list) (acc '()))
    (if (null? gs) (reverse acc)
        (let ((g (car gs)))
          (if (and (pair? g) (memq (car g) '(repl-det-guard repl-nondet-guard
                                              repl-if repl-nondet-if)))
              (let* ((idx (cadr g)) (rng (caddr g)) (tmpl (cadddr g))
                     (lo (lower-lit-value (range-lo rng) 0))
                     (hi (lower-lit-value (range-hi rng) 0))
                     (expanded
                      (let il ((i lo) (ea '()))
                        (if (> i hi) (reverse ea)
                            (il (+ i 1)
                                (cons (chp3-lower-guard
                                       (lower-subst-ident tmpl idx i) repr-env) ea))))))
                (loop (cdr gs) (append (reverse expanded) acc)))
              (loop (cdr gs) (cons (chp3-lower-guard g repr-env) acc)))))))

;; Check for runtime (non-constant bounds) replicated guard.
(define (chp3-check-runtime-repl guard-list)
  (and (= (length guard-list) 1)
       (pair? (car guard-list))
       (memq (car (car guard-list))
             '(repl-det-guard repl-nondet-guard repl-if repl-nondet-if))
       (let* ((g (car guard-list))
              (rng (caddr g))
              (lo (lower-lit-value (range-lo rng) #f))
              (hi (lower-lit-value (range-hi rng) #f)))
         (if (and lo hi) #f g))))

;; Emit a runtime replicated selection IR node.
(define (chp3-emit-runtime-repl idx-name range-node guard-template repr-env)
  (let* ((idx-sym (sexp-name idx-name))
         (lo (chp3-lower-expr (range-lo range-node) repr-env))
         (hi (chp3-lower-expr (range-hi range-node) repr-env))
         (converted (chp3-lower-guard guard-template repr-env)))
    (list 'runtime-repl-if idx-sym (list 'range lo hi)
          (guard-expr converted) (get-guard-body converted))))

;; Unroll a replicated selection to individual guards.
(define (chp3-unroll-repl-sel idx-name range-node guard-template result-tag repr-env)
  (let* ((lo (lower-lit-value (range-lo range-node) #f))
         (hi (lower-lit-value (range-hi range-node) #f)))
    (if (and lo hi)
        (if (> lo hi)
            (list 'eval (list 'call-intrinsic 'assert #f))
            (let ((guards
                   (let loop ((i lo) (acc '()))
                     (if (> i hi) (reverse acc)
                         (loop (+ i 1)
                               (cons (chp3-lower-guard
                                      (lower-subst-ident guard-template idx-name i)
                                      repr-env)
                                     acc))))))
              (cons result-tag guards)))
        (chp3-emit-runtime-repl idx-name range-node guard-template repr-env))))

;; Lower a CHP-3 statement to cspc format.
;; repr-env: alist of (var-name . enum-type-name) from enclosing var1 decls.
;;   Built up as var1 nodes are encountered in sequences; passed down to
;;   chp3-lower-expr for abstract() type inference.
(define (chp3-lower-stmt stmt repr-env)
  (let ((lower-e (lambda (e) (chp3-lower-expr e repr-env))))
  (cond
    ((not (pair? stmt)) stmt)
    ((null? stmt) 'skip)

    ;; --- Ghost nodes → lower as regular statements for simulation ---
    ;; Ghost variables exist only for verification but must be
    ;; materialized at runtime for simulation (e.g., set membership tests).
    ;; Ghost variable declarations are specification-only — compile away.
    ;; Ghost state is stripped before synthesis; the interpreter handles
    ;; ghost-var-decl and ghost-var-decl-init directly.
    ((eq? (car stmt) 'ghost-var-decl) 'skip)
    ((eq? (car stmt) 'ghost-var-decl-init) 'skip)
    ;; Ghost assignments are specification-only — compile away to skip.
    ;; Ghost state is stripped before synthesis; for simulation, the
    ;; interpreter handles ghost-assign directly.
    ((ghost-assign? stmt) 'skip)
    ((eq? (car stmt) 'pragma) 'skip)

    ;; --- Post-increment/decrement: pass through to cspc ---
    ;; cspc's convert.scm handles (increment LV) and (decrement LV).
    ;; CHP-3 uses post-inc/post-dec tags; map to cspc's tags.
    ;; The previous rewrite to (assign lv (+ lv 1)) was a semantic bug:
    ;; it evaluated the lvalue twice (#85).
    ((eq? (car stmt) 'post-inc)
     (list 'increment (lower-e (get-post-op-lvalue stmt))))
    ((eq? (car stmt) 'post-dec)
     (list 'decrement (lower-e (get-post-op-lvalue stmt))))

    ;; --- Assign with unpack/pack/abstract/decode special cases ---
    ((assign? stmt)
     (let ((rhs (assign-rhs stmt)))
       (cond
         ;; unpack
         ((unpack? rhs)
          (list 'eval (list 'call-intrinsic 'unpack
                            (lower-e (assign-lhs stmt))
                            (lower-e (unpack-expr rhs)))))
         ;; pack
         ((and (pair? rhs) (eq? (car rhs) 'pack))
          (make-assign (lower-e (assign-lhs stmt))
                (list 'call-intrinsic 'pack (lower-e (get-typed-op-expr rhs)))))
         ;; abstract with non-ordinal encoding → decoding chain
         ;; Converts encoding value → ordinal.
         ((and (pair? rhs) (eq? (car rhs) 'abstract)
               (let ((tn (if (> (length rhs) 2)
                             (lower-resolve-type-name (get-typed-op-type rhs))
                             (lower-lookup-repr-type (get-typed-op-expr rhs) repr-env))))
                 (and tn (not (lower-enum-is-ordinal? tn)) tn)))
          => (lambda (tn)
               (let* ((v (lower-e (get-typed-op-expr rhs)))
                      (lhs (lower-e (assign-lhs stmt)))
                      (table (lower-enum-encoding-table tn)))
                 (if (number? v)
                     (let ((ord (lower-enum-encoding-to-ordinal tn v)))
                       (if ord (make-assign lhs ord)
                           (list 'eval (list 'call-intrinsic 'assert #f))))
                     (cons 'local-if
                           (append
                            (map (lambda (e)
                                   (list (list '== v (cdr e))
                                         (make-assign lhs (car e)))) table)
                            (list (list 'else (make-assign lhs 0)))))))))
         ;; decode with non-ordinal encoding → validate and pass through.
         ;; The bit pattern is stored as-is (it IS the encoding value).
         ((and (pair? rhs) (eq? (car rhs) 'decode)
               (let ((tn (lower-resolve-type-name (get-typed-op-type rhs))))
                 (and tn (not (lower-enum-is-ordinal? tn)) tn)))
          => (lambda (tn)
               (let* ((v (lower-e (get-typed-op-expr rhs)))
                      (lhs (lower-e (assign-lhs stmt))))
                 (if (number? v)
                     ;; Validate constant bit pattern
                     (let ((ord (lower-enum-encoding-to-ordinal tn v)))
                       (if ord (make-assign lhs v)
                           (list 'eval (list 'call-intrinsic 'assert #f))))
                     ;; Runtime value: pass through (validation at runtime)
                     (make-assign lhs v)))))
         ;; succ/pred on enum-typed variable: bounds check per LRM §13.14.
         ;; Emits: assert(x < N-1); lhs := x + 1  (for succ)
         ;; Emits: assert(x > 0); lhs := x - 1    (for pred)
         ((and (pair? rhs) (eq? (car rhs) 'apply)
               (pair? (cdr rhs)) (id? (cadr rhs))
               (memq (id-name (cadr rhs)) '(succ pred))
               (pair? (cddr rhs)) (id? (caddr rhs))
               (lookup-enum-var-count (id-name (caddr rhs))))
          (let* ((op (id-name (cadr rhs)))
                 (arg (caddr rhs))
                 (lowered-arg (lower-e arg))
                 (lowered-lhs (lower-e (assign-lhs stmt)))
                 (count (lookup-enum-var-count (id-name arg)))
                 (check (if (eq? op 'succ)
                            (list '< lowered-arg (- count 1))
                            (list '> lowered-arg 0)))
                 (incr (if (eq? op 'succ)
                           (list '+ lowered-arg 1)
                           (list '- lowered-arg 1))))
            (list 'sequence
                  (list 'eval (list 'call-intrinsic 'assert check))
                  (make-assign lowered-lhs incr))))
         ;; Floored div/mod by zero: LRM §13.2 — checked runtime error.
         ;; Emit assert(divisor != 0) before the division.
         ((and (pair? rhs)
               (memq (car rhs) '(div mod))
               (pair? (cddr rhs)))
          (let* ((lowered-lhs (lower-e (assign-lhs stmt)))
                 (lowered-rhs (lower-e rhs))
                 (divisor (caddr lowered-rhs)))
            (list 'sequence
                  (list 'eval (list 'call-intrinsic 'assert
                                    (list '!= divisor 0)))
                  (make-assign lowered-lhs lowered-rhs))))
         ;; Normal assign — recurse.
         ;; For CHECKED types (nat[lo..hi]): pre-assignment range check.
         ;;   Compute RHS into temp → assert temp in range → assign temp.
         ;;   No mask — the assert enforces the range.
         ;; For UNCHECKED types (bits[N]): bit-width masking (existing).
         (else
          (let* ((lowered-lhs (lower-e (assign-lhs stmt)))
                 (lowered-rhs (lower-e (assign-rhs stmt)))
                 (name (lhs-var-name lowered-lhs))
                 (ty (if name (cast3c-lookup-proc-var-type name) #f)))
            (cond
              ;; CHECKED type: pre-assign range check via temp
              ((and ty (cast3c-checked-type? ty))
               (let ((range (cast3c-type-range ty)))
                 (if (not range)
                     (make-assign lowered-lhs lowered-rhs)
                     (let* ((lo (car range))
                            (hi (cadr range))
                            (tmp-sym (chp3-make-range-tmp!))
                            (tmp-id (make-id tmp-sym))
                            (assert-cond
                             (cond
                               ((and (number? lo) (number? hi))
                                (list '&& (list '>= tmp-id lo)
                                          (list '<= tmp-id hi)))
                               ((and (number? lo) (not hi))
                                (list '>= tmp-id lo))
                               (else #f))))
                       (if assert-cond
                           (list 'sequence
                                 (make-assign tmp-id lowered-rhs)
                                 (list 'eval (list 'call-intrinsic
                                                   'assert assert-cond))
                                 (make-assign lowered-lhs tmp-id))
                           (make-assign lowered-lhs lowered-rhs))))))
              ;; UNCHECKED type: bit-width masking
              (else
               (let ((masked-rhs (chp3-maybe-mask-rhs lowered-lhs lowered-rhs)))
                 (make-assign lowered-lhs masked-rhs)))))))))

    ;; --- var1: track set-type, register checked ranges, convert type ---
    ;; Note: repr-env is extended in the sequence handler (below),
    ;; not here. This handler just emits the converted var1 node.
    ((eq? (car stmt) 'var1)
     (let* ((decl (cadr stmt)) (id-node (cadr decl))
            (raw-ty (caddr decl))
            ;; Resolve const references in integer type width/range fields.
            ;; Parser emits (integer #f #f (id W) ()) when W is a const;
            ;; substitute to (integer #f #f 16 ()) using symtab lookup.
            (ty (if (and (integer-type? raw-ty) (>= (length raw-ty) 5))
                    (let* ((w (integer-type-width raw-ty))
                           (rng (integer-type-interval raw-ty))
                           (resolved-w
                            (if (number? w) w
                                (if (null? w) w
                                    (let ((v (lower-resolve-const-expr w)))
                                      (if (number? v) v w)))))
                           (resolved-rng
                            (if (null? rng) rng
                                (map (lambda (r)
                                       (if (number? r) r
                                           (let ((v (lower-resolve-const-expr r)))
                                             (if (number? v) v r))))
                                     rng))))
                      (make-integer (integer-type-const? raw-ty)
                                    (integer-type-signed? raw-ty)
                                    resolved-w resolved-rng))
                    raw-ty))
            (name-sym (id-name id-node))
            (init (if (> (length decl) 3) (cadddr decl) 'none)))
       (chp3-register-set-typed-var! name-sym ty)
       ;; Register enum-typed variables for succ/pred bounds checking.
       ;; Register enum-typed variables for succ/pred bounds checking.
       ;; ty may be (id EnumName), (enum-type ...), or a resolved type.
       (let ((tn (lower-resolve-type-name ty)))
         (cond
          ;; Named type: look up in symtab
          ((and tn (let ((td (lower-type-def tn)))
                     (and td (enum-type? td) td)))
           => (lambda (td)
                (register-enum-typed-var! name-sym
                  (length (get-enum-type-vals td)))))
          ;; Inline enum type: already resolved
          ((enum-type? ty)
           (register-enum-typed-var! name-sym
             (length (get-enum-type-vals ty))))))
       ;; Register type info for runtime range checks and bit-width masking.
       (cond
        ;; Checked type (has explicit ranges or unbounded nat):
        ;; register for range checks.
        ((cast3c-checked-type? ty)
         (let ((range (cast3c-type-range ty)))
           (cond
            ;; Bounded range: both lo and hi are numbers
            ((and range (number? (car range)) (number? (cadr range)))
             (let* ((lo (car range))
                    (hi (cadr range))
                    (signed? (and (integer-type? ty) (integer-type-signed? ty)))
                    (width (or (lower-bitsize-of-type ty) 32)))
               (cast3c-range-types-register! name-sym
                 (make-integer #f signed? width (list lo hi)))))
            ;; Unbounded nat: lo=0, hi=#f — register with the original type
            ;; so range check emits non-negative check only
            ((and range (number? (car range)) (not (cadr range)))
             (cast3c-range-types-register! name-sym ty)))))
        ;; Unchecked integer with known width (bits[N], sbits[N]):
        ;; register so assignments can mask to width.
        ((and (integer-type? ty)
              (number? (integer-type-width ty))
              (null? (integer-type-interval ty)))
         (cast3c-range-types-register! name-sym ty))
        ;; Record type: register checked field types for field-level range checks.
        ((and (pair? ty) (eq? (car ty) 'record-type))
         (for-each
          (lambda (f)
            (if (field? f)
                (let ((fty (field-type f)))
                  (if (cast3c-checked-type? fty)
                      (let ((range (cast3c-type-range fty)))
                        (if range
                            (cast3c-range-types-register!
                             (string->symbol (string-append (symbol->string name-sym)
                                                            "." (symbol->string (field-name f))))
                             fty)))))))
          (record-type-fields ty))))
       (let ((cspc-ty (convert-type-to-csp ty)))
         (validate-cspc-type cspc-ty
           (string-append "var1 " (symbol->string name-sym)))
         ;; If no explicit init and the type has a non-zero lower bound,
         ;; emit (sequence (var1 ...) (assign id lo)) so the variable
         ;; starts at the LRM-specified default instead of cspc's default 0.
         ;; LRM §Default Initializers: 0 if type includes 0, else first(T).
         (if (and (eq? init 'none)
                  (integer-type? ty)
                  (pair? (integer-type-interval ty)))
             (let* ((interval (integer-type-interval ty))
                    (lo (lower-lit-value (car interval) #f))
                    (hi (if (pair? (cdr interval))
                            (lower-lit-value (cadr interval) #f)
                            #f))
                    (includes-zero (and (number? lo) (number? hi)
                                        (<= lo 0) (>= hi 0))))
               (if (or (not (number? lo)) (= lo 0) includes-zero)
                   ;; 0 is in the range (or lo=0): cspc's default is correct
                   (list 'var1 (list 'decl1 id-node cspc-ty init))
                   ;; 0 is NOT in the range: default to first(T) = lo
                   (list 'sequence
                         (list 'var1 (list 'decl1 id-node cspc-ty 'none))
                         (make-assign id-node lo))))
             (list 'var1 (list 'decl1 id-node cspc-ty init))))))

    ;; --- Replicated selections ---
    ((memq (car stmt) '(repl-sel repl-if))
     (chp3-unroll-repl-sel (cadr stmt) (caddr stmt) (cadddr stmt) 'if repr-env))
    ((eq? (car stmt) 'repl-det-sel)
     (chp3-unroll-repl-sel (cadr stmt) (caddr stmt) (cadddr stmt) 'if repr-env))
    ((memq (car stmt) '(repl-nondet-sel repl-nondet-if))
     (chp3-unroll-repl-sel (cadr stmt) (caddr stmt) (cadddr stmt) 'nondet-if repr-env))
    ((memq (car stmt) '(repl-det-guard repl-nondet-guard))
     (chp3-unroll-repl-sel (cadr stmt) (caddr stmt) (cadddr stmt) 'if repr-env))

    ;; --- if/nondet-if: check for replicated guards, expand ---
    ;; After lowering, resolve (else body) guards to (not-expr body)
    ;; where not-expr is the negation of all other guard expressions.
    ;; The cspc pipeline does not handle 'else as a guard keyword.
    ((eq? (car stmt) 'if)
     (let ((rt (chp3-check-runtime-repl (cdr stmt))))
       (if rt (chp3-emit-runtime-repl (cadr rt) (caddr rt) (cadddr rt) repr-env)
           (let ((guards (chp3-resolve-else-guards
                          (chp3-expand-and-lower-guards (cdr stmt) repr-env))))
             (if (null? guards)
                 (list 'eval (list 'call-intrinsic 'assert #f))
                 (cons 'if guards))))))
    ((eq? (car stmt) 'nondet-if)
     (let ((rt (chp3-check-runtime-repl (cdr stmt))))
       (if rt (chp3-emit-runtime-repl (cadr rt) (caddr rt) (cadddr rt) repr-env)
           (let ((guards (chp3-resolve-else-guards
                          (chp3-expand-and-lower-guards (cdr stmt) repr-env))))
             (if (null? guards)
                 (list 'eval (list 'call-intrinsic 'assert #f))
                 (cons 'nondet-if guards))))))

    ;; --- Structural: recurse into sub-statements ---
    ;; Sequence: fold over items, extending repr-env when var1 is seen.
    ;; This threads the type information down through the sequence,
    ;; so abstract(x) can find x's represents-type from its declaration.
    ((eq? (car stmt) 'sequence)
     (let seq-loop ((items (cdr stmt)) (env repr-env) (acc '()))
       (if (null? items) (cons 'sequence (reverse acc))
           (let* ((item (car items))
                  (new-env
                   (if (and (pair? item) (eq? (car item) 'var1))
                       (let* ((decl (cadr item))
                              (name-sym (cadr (cadr decl)))
                              (ty (caddr decl))
                              (tname (lower-resolve-repr-type ty))
                              ;; Also register record fields with represents-types
                              (field-entries
                               (if (and (pair? ty) (eq? (car ty) 'record-type))
                                   (let loop ((fs (cdr ty)) (acc '()))
                                     (if (null? fs) acc
                                         (let* ((f (car fs))
                                                (fname (if (field? f) (field-name f) #f))
                                                (ftype (if (field? f) (field-type f) #f))
                                                (ftname (if ftype (lower-resolve-repr-type ftype) #f)))
                                           (loop (cdr fs)
                                                 (if (and fname ftname)
                                                     (cons (cons (cons name-sym fname) ftname) acc)
                                                     acc)))))
                                   '())))
                         (let ((e1 (if tname (cons (cons name-sym tname) env) env)))
                           (append field-entries e1)))
                       env)))
             (seq-loop (cdr items) new-env
                       (cons (chp3-lower-stmt item new-env) acc))))))
    ((eq? (car stmt) 'parallel)
     (cons 'parallel (map (lambda (s) (chp3-lower-stmt s repr-env)) (cdr stmt))))

    ;; do/nondet-do: expand replicated guards, then lower all guards.
    ;; Insert re-initialization assignments for var1 declarations in
    ;; guard bodies so loop-scoped variables reset each iteration.
    ((memq (car stmt) '(do nondet-do))
     (let ((guards (chp3-resolve-else-guards
                    (chp3-expand-and-lower-guards (do-guards stmt) repr-env))))
       (if (null? guards)
           'skip   ;; empty guard list → exit immediately
           (cons (car stmt) (map chp3-reinit-guard-vars guards)))))

    ;; Sequential loop: idx string→symbol, recurse
    ((memq (car stmt) '(elab-loop sequential-loop))
     (let ((idx (elab-loop-var stmt))
           (rng (elab-loop-range stmt)))
       (list 'sequential-loop idx
             (list 'range (lower-e (range-lo rng)) (lower-e (range-hi rng)))
             (chp3-lower-stmt (elab-loop-body stmt) repr-env))))

    ;; Parallel loop: same
    ((memq (car stmt) '(elab-par-loop parallel-loop))
     (let ((idx (elab-loop-var stmt))
           (rng (elab-loop-range stmt)))
       (list 'parallel-loop idx
             (list 'range (lower-e (range-lo rng)) (lower-e (range-hi rng)))
             (chp3-lower-stmt (elab-loop-body stmt) repr-env))))

    ;; Send/recv
    ((send? stmt)
     (make-send (lower-e (send-port stmt)) (lower-e (send-val stmt))))
    ((recv? stmt)
     (make-recv (lower-e (recv-port stmt)) (lower-e (recv-var stmt))))

    ;; Eval: lift abstract() decoding chains out of expression context.
    ;; abstract() with non-ordinal encoding produces local-if, which
    ;; cspc can only handle at statement level, not in expressions.
    ((eq? (car stmt) 'eval)
     (let ((lifted (chp3-lift-abstract-in-expr (get-typed-op-expr stmt) repr-env)))
       (let ((lowered-eval (list 'eval (lower-e (car lifted)))))
         (if (null? (cdr lifted))
             lowered-eval
             (cons 'sequence
                   (append (cdr lifted) (list lowered-eval)))))))

    ;; Discard-assign: _ := expr → (eval expr)
    ((eq? (car stmt) 'discard-assign)
     (list 'eval (lower-e (get-typed-op-expr stmt))))

    ;; Receive-discard: port? → (recv port (id _discard))
    ((recv-discard? stmt)
     (make-recv (lower-e (recv-discard-port stmt)) (make-id '_discard)))

    ;; Skip
    ((eq? (car stmt) 'skip) 'skip)

    ;; Declarations that produce no runtime code but must register
    ;; their information so subsequent statements can reference them.
    ((const-def? stmt)
     (let* ((raw-name (const-def-name stmt))
            (name (cond ((id? raw-name) (id-name raw-name))
                        ((string? raw-name) (string->symbol raw-name))
                        ((symbol? raw-name) raw-name)
                        (else raw-name)))
            (val (const-def-expr stmt)))
       (symtab-set! name 0 'const-def
                    (if (number? val) val
                        (if (and (pair? val) (memq (car val) '(int-lit hex-lit)))
                            (cadr val) val)))
       'skip))
    ((type-def? stmt)
     ;; Type aliases inside CHP blocks: register in symtab so
     ;; subsequent var-decl type references can resolve the name.
     (let* ((raw-name (type-def-name stmt))
            (name (cond ((id? raw-name) (id-name raw-name))
                        ((string? raw-name) (string->symbol raw-name))
                        ((symbol? raw-name) raw-name)
                        (else raw-name)))
            (ty (type-def-type stmt)))
       (symtab-set! name *lower-scope-id* 'type-def
                    `((source ,ty) (cspc #f) (width #f)))
       'skip))

    ;; Dead declarations: skip
    ((memq (car stmt) '(procedure-skeleton func-def func-forward task-def
                        chp-proc-def chp-task-def))
     'skip)

    ;; CHP block: unwrap (wrap multiple children in a sequence)
    ((eq? (car stmt) 'chp)
     (chp3-lower-stmt (if (null? (cddr stmt)) (cadr stmt) (cons 'sequence (cdr stmt))) repr-env))

    ;; Block (M3-style): flatten to sequence
    ((eq? (car stmt) 'block)
     (let ((decls-node (assq 'decls (cdr stmt)))
           (body-node  (assq 'body  (cdr stmt))))
       (cons 'sequence
             (append (if decls-node
                         (map (lambda (s) (chp3-lower-stmt s repr-env))
                              (cdr decls-node)) '())
                     (if body-node
                         (map (lambda (s) (chp3-lower-stmt s repr-env))
                              (cdr body-node)) '())))))

    ;; Statement-level call → (eval (apply ...))
    ((memq (car stmt) '(call call-lvalue apply))
     (list 'eval (lower-e stmt)))

    ;; abort: convert to assert(false) since cspc codegen emits
    ;; Process.Halt which doesn't exist in CspCompiledProcess.
    ((eq? (car stmt) 'abort)
     (list 'eval (list 'call-intrinsic 'assert #f)))

    ;; cspc-native statements: recurse into children
    ((memq (car stmt) '(wait assert print simple-if
                        counted-loop var-decl var-decl-init var1
                        ghost-seq-push ghost-seq-pop
                        ghost-map-put ghost-set-add))
     (cons (car stmt) (map (lambda (child)
                             (if (pair? child) (lower-e child) child))
                           (cdr stmt))))

    ;; Default: error on unknown statement type
    (else (compiler-error "lower" "unknown statement type"
            `((tag . ,(if (pair? stmt) (car stmt) stmt))
              (module . ,*the-prog-name*)
              (stmt . ,stmt)))))))

;; ===================================================================
;; Alpha-renaming for nested block scopes (#65)
;; ===================================================================
;;
;; CHP-3 allows variable shadowing (M3 rule): a nested block can
;; declare a variable with the same name as an ancestor scope.
;; FCSP/cspc does NOT allow shadowing.  This pre-pass renames
;; variables declared in inner scopes that collide with outer
;; names by appending a unique suffix.

(define *alpha-rename-counter* 0)

;; Generate a unique suffix for renamed variables.
(define (alpha-rename-fresh-suffix)
  (set! *alpha-rename-counter* (+ *alpha-rename-counter* 1))
  (string->symbol (string-append "_s" (number->string *alpha-rename-counter*))))

;; Rename all occurrences of old-sym to new-sym in a sexp tree.
;; Handles (id SYM) references and (var1 (decl1 (id SYM) ...))
;; declarations.  Does NOT recurse into chp-proc-def or
;; chp-task-def bodies (separate compilation units).
(define (alpha-rename-refs sexp old-sym new-sym)
  (cond
    ((not (pair? sexp)) sexp)
    ;; (id SYM) → (id NEW-SYM)
    ((and (id? sexp)
          (eq? (id-name sexp) old-sym))
     (make-id new-sym))
    ;; Do not recurse into procedure/task definitions
    ((memq (car sexp) '(chp-proc-def chp-task-def func-def))
     sexp)
    ;; Recurse
    (else (map (lambda (s) (alpha-rename-refs s old-sym new-sym))
               sexp))))

;; Walk a CHP statement tree and rename shadowed variables.
;; outer-names: list of symbols declared in ancestor scopes.
;; Returns the renamed sexp.
(define (alpha-rename-block sexp outer-names)
  (cond
    ((not (pair? sexp)) sexp)

    ;; Sequence: scan for var1 declarations and process the body.
    ;; When a var1 is found, check if the name shadows an outer
    ;; name.  If so, rename it and all references in the rest.
    ((eq? (car sexp) 'sequence)
     (let rename-seq ((items (cdr sexp))
                      (current-names outer-names)
                      (acc '()))
       (if (null? items)
           (cons 'sequence (reverse acc))
           (let ((item (car items)))
             (cond
               ;; var1 declaration: check for shadowing
               ((and (pair? item)
                     (eq? (car item) 'var1)
                     (pair? (cadr item))
                     (eq? (car (cadr item)) 'decl1)
                     (pair? (cadr (cadr item)))
                     (id? (cadr (cadr item))))
                (let* ((old-sym (id-name (cadr (cadr item))))
                       (shadows? (memq old-sym outer-names)))
                  (if shadows?
                      ;; Rename this variable
                      (let* ((sfx (alpha-rename-fresh-suffix))
                             (new-sym (symbol-append old-sym sfx))
                             ;; Rename the declaration
                             (new-decl
                              (list 'var1
                                    (cons 'decl1
                                          (cons (make-id new-sym)
                                                (cddr (cadr item))))))
                             ;; Rename references in the rest of this sequence
                             (rest-renamed
                              (map (lambda (s)
                                     (alpha-rename-refs s old-sym new-sym))
                                   (cdr items))))
                        ;; Continue with renamed rest, new name in scope
                        (rename-seq rest-renamed
                                    (cons new-sym current-names)
                                    (cons new-decl acc)))
                      ;; No shadowing: add name to scope, continue
                      (rename-seq (cdr items)
                                  (cons old-sym current-names)
                                  (cons item acc)))))

               ;; var-decl-init with same pattern
               ((and (pair? item)
                     (eq? (car item) 'var-decl-init))
                (let* ((old-sym (cadr item))
                       (shadows? (memq old-sym outer-names)))
                  (if shadows?
                      (let* ((sfx (alpha-rename-fresh-suffix))
                             (new-sym (symbol-append old-sym sfx))
                             (new-decl
                              (cons 'var-decl-init
                                    (cons new-sym
                                          (cddr item))))
                             (rest-renamed
                              (map (lambda (s)
                                     (alpha-rename-refs s old-sym new-sym))
                                   (cdr items))))
                        (rename-seq rest-renamed
                                    (cons new-sym current-names)
                                    (cons new-decl acc)))
                      (rename-seq (cdr items)
                                  (cons old-sym current-names)
                                  (cons item acc)))))

               ;; Any other item: recurse into it for nested blocks
               (else
                (rename-seq (cdr items)
                            current-names
                            (cons (alpha-rename-block item current-names)
                                  acc))))))))

    ;; Other compound forms: recurse
    (else
     (map (lambda (s) (alpha-rename-block s outer-names))
          sexp))))

;; ===================================================================
;; Main entry point
;; ===================================================================

;; Lower all CHP-3 constructs in a statement tree.
;; Alpha-renames shadowed variables, then lowers CHP-3 → cspc format.
;; ===================================================================
;; Type validation: reject CHP-3 types that should have been lowered.
;; Called after convert-type-to-csp to catch lowering bugs early.
;; ===================================================================

;; Valid cspc types:
;;   (integer CONST? SIGNED? WIDTH RANGES)
;;   (boolean CONST?)
;;   (string CONST?)
;;   (structure CONST? NAME)
;;   (array (range LO HI) ELEM-TYPE)
;;   (open-array-type ELEM-TYPE)
;;   ()  — void/empty
;; Invalid (CHP-3 types that must be lowered):
;;   enum-type, set-type, represents-type, named-type,
;;   nat-type, int-type, bits-type, sbits-type, nat-sugar-type,
;;   int-sugar-type, bool-type, nil-type, record-type,
;;   channel-type, process-type, shared-type, port-type
(define (validate-cspc-type ty context)
  (if (not (pair? ty))
      ;; Atoms: numbers, booleans, symbols, empty list — all OK
      #t
      (let ((tag (car ty)))
        (cond
          ;; Valid cspc types
          ((memq tag '(integer boolean string structure array
                       open-array-type))
           #t)
          ;; CHP-3 types that should have been lowered
          ((memq tag '(enum-type set-type represents-type named-type
                       boolean
                       nil-type record-type channel-type process-type
                       shared-type port-type subrange-type option-type
                       map-type seq-type))
           (compiler-error "lower" "CHP-3 type not lowered before reaching cspc"
             `((type-tag . ,tag)
               (context . ,context)
               (module . ,*the-prog-name*)
               (type . ,ty))))
          ;; Unknown — pass through (may be a valid extension)
          (else #t)))))

(define (chp3-lower sexp . opt-process-name)
  (set! *chp3-set-typed-vars* '())
  (set! *alpha-rename-counter* 0)
  (set! *chp3-lift-temp-counter* 0)
  (set! *enum-typed-vars* '())
  (cast3c-range-types-reset!)
  ;; Set up symtab scope for this process.
  (let ((pname (if (null? opt-process-name) #f (car opt-process-name))))
    (let ((str-name (cond ((not pname) #f)
                          ((symbol? pname) (symbol->string pname))
                          (else pname))))
      (set! *lower-scope-id*
            (if str-name
                (or (symtab-scope-for str-name)
                    (symtab-scope-for (if (symbol? pname) pname
                                          (string->symbol pname)))
                    ;; Procedure names may not be in scope-map; use the
                    ;; first available scope (module scope) as fallback.
                    ;; Type definitions are at module scope anyway.
                    (if (pair? *symtab-scope-map*)
                        (cdr (car *symtab-scope-map*))
                        0)
                    )
                0)))
    (set! *lower-symtab-hits* 0)
    (set! *lower-registry-fallbacks* 0))
  (let ((result (chp3-lower-stmt (alpha-rename-block sexp '()) '())))
    (display (string-append "symtab: "
               (number->string *lower-symtab-hits*) " lookups, "
               (number->string *lower-registry-fallbacks*) " fallbacks to registry"))
    (newline)
    result))

(display "cast3c-lower.scm loaded.")
(newline)
