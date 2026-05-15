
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

;; Resolve a type name from various formats.
;; Names from the parser are always symbols.
(define (lower-resolve-type-name ty-expr)
  (cond
    ((symbol? ty-expr) ty-expr)
    ((not (pair? ty-expr)) #f)
    ((memq (car ty-expr) '(named-type id))
     (cadr ty-expr))
    ((eq? (car ty-expr) 'field-access)
     (caddr ty-expr))
    (else #f)))

;; Normalize array type bounds.  The parser emits two formats:
;;   NEW: (array-type (subrange-type lo hi) elem-type) — 2 children
;;   OLD: (array-type lo hi elem-type) — 3 children (elaborated output)
;; Returns (lo hi elem) regardless of format.
(define (array-type-bounds ty)
  (let ((first-child (cadr ty)))
    (if (and (pair? first-child) (eq? (car first-child) 'subrange-type))
        (list (cadr first-child) (caddr first-child) (caddr ty))
        (list (cadr ty) (caddr ty) (cadddr ty)))))

;; Compute bit-width directly from a type expression (#124).
;; Handles both cspc-format and raw CHP-3 type expressions.
(define (lower-bitsize-of-type ty)
  (cond
    ((not (pair? ty)) #f)
    ;; cspc format: (integer CONST? SIGNED? WIDTH INTERVAL)
    ((eq? (car ty) 'integer)
     (let ((w (cadddr ty))) (if (number? w) w #f)))
    ;; cspc format: (boolean _)
    ((eq? (car ty) 'boolean) 1)
    ;; cspc format: (string _)
    ((eq? (car ty) 'string) #f)
    ;; bits[N] / sbits[N]
    ((memq (car ty) '(bits-type sbits-type))
     (let ((w (cadr ty))) (if (number? w) w #f)))
    ;; bool
    ((eq? (car ty) 'bool-type) 1)
    ;; nil (sync-only)
    ((eq? (car ty) 'nil-type) 0)
    ;; nat[N] / int[N] sugar
    ((memq (car ty) '(nat-sugar-type int-sugar-type))
     (let ((w (cadr ty))) (if (number? w) w #f)))
    ;; nat[lo..hi]
    ((eq? (car ty) 'nat-type)
     (let ((hi (caddr ty)))
       (if (number? hi) (cast3c-ceiling-log2 (+ hi 1)) #f)))
    ;; int[lo..hi]
    ((eq? (car ty) 'int-type)
     (let ((lo (cadr ty)) (hi (caddr ty)))
       (if (and (number? lo) (number? hi))
           (cast3c-signed-width lo hi) #f)))
    ;; enum-type: ceil(log2(count))
    ((eq? (car ty) 'enum-type)
     (cast3c-ceiling-log2 (length (cdr ty))))
    ;; record-type: sum of field bitsizes
    ((eq? (car ty) 'record-type)
     (let loop ((fs (cdr ty)) (total 0))
       (cond ((null? fs) total)
             ((and (pair? (car fs)) (eq? (caar fs) 'field))
              (let ((fw (lower-bitsize-of-type (caddar fs))))
                (if (number? fw) (loop (cdr fs) (+ total fw)) #f)))
             (else (loop (cdr fs) total)))))
    ;; array-type: (hi-lo+1) * elem_bitsize
    ((eq? (car ty) 'array-type)
     (let* ((bounds (array-type-bounds ty))
            (lo (car bounds)) (hi (cadr bounds))
            (ew (lower-bitsize-of-type (caddr bounds))))
       (if (and (number? lo) (number? hi) (number? ew))
           (* (+ 1 (- hi lo)) ew) #f)))
    ;; named-type / id: resolve through symtab
    ((memq (car ty) '(named-type id))
     (let* ((name (cadr ty))
            (w (lower-type-width name)))
       (or w (let ((td (lower-type-def name)))
               (if td (lower-bitsize-of-type td) #f)))))
    ;; unbounded
    ((memq (car ty) '(nat-unbounded int-unbounded)) #f)
    (else #f)))

;; Width extraction for sized-integer types.
(define (lower-type-width-of ty)
  (cond
    ((not (pair? ty)) #f)
    ((eq? (car ty) 'integer)
     (let ((w (cadddr ty))) (if (number? w) w #f)))
    (else (let ((w (cadr ty))) (if (number? w) w #f)))))

;; Extract numeric value, evaluating simple arithmetic.
(define (lower-lit-value x default)
  (cond
    ((number? x) x)
    ((and (pair? x) (memq (car x) '(sub -)))
     (let ((a (lower-lit-value (cadr x) #f))
           (b (lower-lit-value (caddr x) #f)))
       (if (and a b) (- a b) default)))
    ((and (pair? x) (memq (car x) '(add +)))
     (let ((a (lower-lit-value (cadr x) #f))
           (b (lower-lit-value (caddr x) #f)))
       (if (and a b) (+ a b) default)))
    (else default)))

;; Find char index in string, or #f.
(define (lower-string-index-of s ch)
  (let loop ((i 0))
    (cond ((>= i (string-length s)) #f)
          ((char=? (string-ref s i) ch) i)
          (else (loop (+ i 1))))))

;; Substitute (id sym) matching name with value in an sexp tree.
(define (lower-subst-ident sexp name value)
  (cond
   ((not (pair? sexp)) sexp)
   ((and (eq? (car sexp) 'id) (pair? (cdr sexp))
         (symbol? (cadr sexp))
         (string=? (symbol->string (cadr sexp)) name))
    value)
   (else (map (lambda (c) (lower-subst-ident c name value)) sexp))))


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
        ;; enum-info keys may be strings (from symtab/serialize-env) or
        ;; symbols (from flat registry). Try both forms.
        (let* ((vstr (if (symbol? value-name) (symbol->string value-name) value-name))
               (vsym (if (string? value-name) (string->symbol value-name) value-name))
               (pair (or (assoc vstr info) (assoc vsym info))))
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
    ((let ((n (lower-resolve-type-name type-expr)))
       (and n (lower-enum-info n)
            (not (lower-enum-is-ordinal? n)) n))
     => (lambda (n) n))
    ((and (pair? type-expr) (eq? (car type-expr) 'represents-type))
     (let* ((inner (cadr type-expr))
            (names (if (and (pair? inner) (eq? (car inner) 'enum-type))
                       (map (lambda (v) (if (string? v) (string->symbol v) v))
                            (cdr inner)) '())))
       ;; Search all symtab frames for an enum type with matching value names
       (symtab-find-enum-by-values names)))
    (else #f)))

;; Track set-typed variables for operator disambiguation.
;; When + is applied to set-typed variables, it means union (|),
;; not arithmetic addition.
(define *chp3-set-typed-vars* '())

(define (chp3-register-set-typed-var! var-name type-expr)
  ;; Check if type-expr resolves to a set type (set-type ...)
  ;; or a named type that is a set type.
  (let ((is-set
         (cond
           ((and (pair? type-expr) (eq? (car type-expr) 'set-type)) #t)
           (else
            (let ((n (lower-resolve-type-name type-expr)))
              (if n
                  (let ((td (lower-type-def n)))
                    (and td (pair? td) (eq? (car td) 'set-type)))
                  #f))))))
    (if is-set
        (set! *chp3-set-typed-vars*
              (cons var-name *chp3-set-typed-vars*)))))

(define (chp3-is-set-expr? expr)
  ;; Returns #t if expr is a set-typed variable reference.
  (and (pair? expr) (eq? (car expr) 'id)
       (let ((name (cadr expr)))
         (memq (if (string? name) (string->symbol name) name)
               *chp3-set-typed-vars*))))

;; Look up a variable's represents-type in the local repr-env.
;; repr-env is an alist of (var-name . enum-type-name) built from
;; var1 declarations encountered in the current scope.
(define (lower-lookup-repr-type var-expr repr-env)
  (if (and (pair? var-expr) (eq? (car var-expr) 'id))
      (let* ((sym (cadr var-expr))
             (name (if (string? sym) (string->symbol sym) sym)))
        (let ((e (assoc name repr-env)))
          (if e (cdr e) #f)))
      #f))

;; Emit an encoding chain: ordinal → encoded value.
(define (lower-encoding-chain val-expr table)
  (cons 'if
    (append
      (map (lambda (e) (list (list '== val-expr (car e)) (cdr e))) table)
      (list (list 'else val-expr)))))

;; Emit a decoding chain: encoded value → ordinal.
(define (lower-decoding-chain val-expr table)
  (cons 'if
    (append
      (map (lambda (e) (list (list '== val-expr (cdr e)) (car e))) table)
      (list (list 'else 0)))))

;; ===================================================================
;; Type intrinsic helpers: first(T), last(T), val(n,T)
;; ===================================================================

(define (lower-type-first ty)
  (cond
    ((not (pair? ty)) 0)
    ((eq? (car ty) 'integer)
     (let ((signed (caddr ty)) (width (cadddr ty)))
       (if (and signed (number? width)) (- (expt 2 (- width 1))) 0)))
    ((eq? (car ty) 'boolean) #f)
    ((eq? (car ty) 'bool-type) #f)
    ((memq (car ty) '(nat-sugar-type bits-type)) 0)
    ((eq? (car ty) 'sbits-type)
     (let ((w (lower-type-width-of ty)))
       (if (number? w) (- (expt 2 (- w 1))) 0)))
    ((memq (car ty) '(nat-type int-type))
     (lower-lit-value (cadr ty) 0))
    ((eq? (car ty) 'enum-type)
     (let ((vals (cdr ty)))
       (if (null? vals) 0
           (let ((hit (symtab-lookup-enum-constant (car vals))))
             (if hit (cdr hit) 0)))))
    ((eq? (car ty) 'represents-type) (lower-type-first (cadr ty)))
    ((memq (car ty) '(named-type id))
     (let* ((raw (cadr ty))
            (name (if (string? raw) (string->symbol raw) raw)))
       (let ((ud (lower-type-def name)))
         (if ud (lower-type-first ud)
             (let ((info (lower-enum-info name)))
               (if (and info (pair? info))
                   (cdr (car info)) 0))))))
    (else 0)))

(define (lower-type-last ty)
  (cond
    ((not (pair? ty)) 0)
    ((eq? (car ty) 'integer)
     (let ((signed (caddr ty)) (width (cadddr ty)))
       (if (number? width)
           (if signed (- (expt 2 (- width 1)) 1) (- (expt 2 width) 1))
           0)))
    ((eq? (car ty) 'boolean) #t)
    ((eq? (car ty) 'bool-type) #t)
    ((memq (car ty) '(nat-sugar-type bits-type))
     (let ((w (lower-type-width-of ty)))
       (if (number? w) (- (expt 2 w) 1) 0)))
    ((eq? (car ty) 'sbits-type)
     (let ((w (lower-type-width-of ty)))
       (if (number? w) (- (expt 2 (- w 1)) 1) 0)))
    ((memq (car ty) '(nat-type int-type))
     (lower-lit-value (caddr ty) 0))
    ((eq? (car ty) 'enum-type)
     (let ((vals (cdr ty)))
       (if (null? vals) 0
           (let ((hit (symtab-lookup-enum-constant (car (reverse vals)))))
             (if hit (cdr hit) (- (length vals) 1))))))
    ((eq? (car ty) 'represents-type) (lower-type-last (cadr ty)))
    ((memq (car ty) '(named-type id))
     (let* ((raw (cadr ty))
            (name (if (string? raw) (string->symbol raw) raw)))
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
     (lower (caddr expr)))

    ;; --- Enum/constant member-access ---
    ((eq? (car expr) 'member-access)
     (let* ((base-raw (cadr expr))
            (field-sym (caddr expr))
            (field-key (if (string? field-sym) (string->symbol field-sym) field-sym))
            (base-name (if (and (pair? base-raw) (eq? (car base-raw) 'id))
                           (let ((n (cadr base-raw)))
                             n)
                           #f))
            (enum-val (if base-name (lower-enum-lookup base-name field-key) #f)))
       (if enum-val enum-val
           (let* ((iface-entry (if base-name
                                   (assoc base-name *cast3c-iface-constants*) #f))
                  (const-val (or (if iface-entry
                                    (let ((cv (assoc field-key (cdr iface-entry))))
                                      (if cv (cdr cv) #f)) #f)
                                 (let ((cv (assoc field-key *cast3c-constants*)))
                                   (if cv (cdr cv) #f)))))
             (if const-val
                 (if (number? const-val) const-val (lower const-val))
                 (list 'member-access (lower base-raw) field-sym))))))

    ;; --- call builtins: b2i, i2b, ord, val, succ, pred ---
    ((eq? (car expr) 'call)
     (let* ((callee (cadr expr))
            (name (cond ((string? callee) callee)
                        ((symbol? callee) (symbol->string callee))
                        ((and (pair? callee) (eq? (car callee) 'id))
                         (let ((n (cadr callee)))
                           (symbol->string n)))
                        (else #f))))
       (cond
         ((and name (string=? name "b2i"))
          (list 'call-intrinsic 'b2i (lower (caddr expr))))
         ((and name (string=? name "i2b"))
          (list 'call-intrinsic 'i2b (lower (caddr expr))))
         ((and name (string=? name "ord"))
          (list 'call-intrinsic 'ord (lower (caddr expr))))
         ((and name (string=? name "val"))
          (if (pair? (cdddr expr))
              (list 'call-intrinsic 'val (lower (caddr expr)) (cadddr expr))
              (list 'call-intrinsic 'val (lower (caddr expr)))))
         ((and name (string=? name "succ"))
          (list 'call-intrinsic 'succ (lower (caddr expr))))
         ((and name (string=? name "pred"))
          (list 'call-intrinsic 'pred (lower (caddr expr))))
         ;; Not a lowering builtin — check proc-tbl for proc-call vs apply
         (else
          (let* ((sym-name (if name (string->symbol name) #f))
                 (is-proc (and sym-name *the-proc-tbl*
                               (not (eq? (*the-proc-tbl* 'retrieve sym-name)
                                         '*hash-table-search-failed*))))
                 (tag (if is-proc 'proc-call 'apply))
                 (callee-node (if is-proc
                                  sym-name
                                  (cond ((string? callee) (list 'id (string->symbol callee)))
                                        ((symbol? callee) (list 'id callee))
                                        ((and (pair? callee) (eq? (car callee) 'id)) callee)
                                        (else (lower callee))))))
            (cons tag (cons callee-node (map lower (cddr expr)))))))))

    ;; --- apply: check proc-tbl for calls ---
    ;; Handles (apply (id name) args) and (apply (member-access (id I) N) args).
    ;; The parser emits member-access for qualified calls (Intf.proc);
    ;; we extract the bare function name and look it up in proc-tbl.
    ((eq? (car expr) 'apply)
     (let* ((callee (cadr expr))
            (name (cond
                    ((and (pair? callee) (eq? (car callee) 'id))
                     (cadr callee))
                    ((and (pair? callee) (eq? (car callee) 'member-access))
                     (let ((field (caddr callee)))
                       (cond ((string? field) (string->symbol field))
                             ((symbol? field) field)
                             (else #f))))
                    (else #f)))
            (is-proc (and name *the-proc-tbl*
                          (not (eq? (*the-proc-tbl* 'retrieve name)
                                    '*hash-table-search-failed*)))))
       (if is-proc
           (cons 'proc-call (cons name (map lower (cddr expr))))
           (cons 'apply (map lower (cdr expr))))))

    ;; --- Pack/unpack intrinsics ---
    ((eq? (car expr) 'pack)
     (list 'call-intrinsic 'pack (lower (cadr expr))))
    ((eq? (car expr) 'unpack)
     (list 'call-intrinsic 'unpack (lower (cadr expr))))

    ;; --- Type intrinsics ---
    ((eq? (car expr) 'bitsize)
     (let ((tn (lower-resolve-type-name (cadr expr))))
       (or (and tn (lower-type-width tn))
           (lower-bitsize-of-type (cadr expr)))))
    ((eq? (car expr) 'bytesize)
     (let* ((tn (lower-resolve-type-name (cadr expr)))
            (bits (or (and tn (lower-type-width tn))
                      (lower-bitsize-of-type (cadr expr)))))
       (if (number? bits) (quotient (+ bits 7) 8) bits)))
    ((eq? (car expr) 'first)  (lower-type-first (cadr expr)))
    ((eq? (car expr) 'last)   (lower-type-last (cadr expr)))
    ((eq? (car expr) 'number)
     (let ((tn (lower-resolve-type-name (cadr expr))))
       (if tn (let ((c (lower-enum-count tn)))
                (if (> c 0) c (lower (cadr expr))))
           (lower (cadr expr)))))

    ;; --- succ/pred/ord/val: emit call-intrinsic ---
    ;; Codegen (codegen-m3.scm m3-compile-intrinsic) handles semantics.
    ((eq? (car expr) 'succ)
     (list 'call-intrinsic 'succ (lower (cadr expr))))
    ((eq? (car expr) 'pred)
     (list 'call-intrinsic 'pred (lower (cadr expr))))
    ((eq? (car expr) 'val)
     (if (pair? (cddr expr))
         (list 'call-intrinsic 'val (lower (cadr expr)) (caddr expr))
         (list 'call-intrinsic 'val (lower (cadr expr)))))
    ((eq? (car expr) 'ord)
     (list 'call-intrinsic 'ord (lower (cadr expr))))

    ;; --- b2i/i2b (standalone, not via call) ---
    ((eq? (car expr) 'b2i)
     (list 'call-intrinsic 'b2i (lower (cadr expr))))
    ((eq? (car expr) 'i2b)
     (list 'call-intrinsic 'i2b (lower (cadr expr))))

    ;; --- rep/abstract/decode ---
    ;; rep(expr, T): T is the explicit type argument (3rd element).
    ((eq? (car expr) 'rep)
     (let* ((v (lower (cadr expr)))
            (tn (lower-resolve-type-name (caddr expr))))
       (if (or (not tn) (lower-enum-is-ordinal? tn)) v
           (let ((table (lower-enum-encoding-table tn)))
             (if (number? v)
                 (let ((enc (assoc v table))) (if enc (cdr enc) v))
                 (lower-encoding-chain v table))))))
    ;; abstract(expr): infer type from expr's declaration via repr-env.
    ((eq? (car expr) 'abstract)
     (let ((v (lower (cadr expr))))
       (let ((tn (if (> (length expr) 2)
                     (lower-resolve-type-name (caddr expr))
                     (lower-lookup-repr-type (cadr expr) repr-env))))
         (if (or (not tn) (lower-enum-is-ordinal? tn)) v
             (let ((table (lower-enum-encoding-table tn)))
               (if (number? v)
                   (let ((ord (lower-enum-encoding-to-ordinal tn v)))
                     (if ord ord v))
                   v))))))
    ;; decode(expr, T): validate bit pattern is a valid encoding value.
    ;; The result is the encoding value itself (stored in T-typed var).
    ((eq? (car expr) 'decode)
     (let* ((v (lower (cadr expr)))
            (tn (lower-resolve-type-name (caddr expr))))
       (if (or (not tn) (lower-enum-is-ordinal? tn)) v
           (let ((table (lower-enum-encoding-table tn)))
             (if (number? v)
                 ;; Validate: check the bit pattern is a known encoding.
                 (let ((ord (lower-enum-encoding-to-ordinal tn v)))
                   (if ord v (list 'call-intrinsic 'assert #f)))
                 v)))))

    ;; --- some/nondet/none ---
    ((eq? (car expr) 'some) (lower (cadr expr)))
    ((memq (car expr) '(nondet none)) 0)

    ;; --- Set operations → bitwise ops ---
    ((eq? (car expr) 'set-union)
     (list '| (lower (cadr expr)) (lower (caddr expr))))
    ((eq? (car expr) 'set-intersect)
     (list '& (lower (cadr expr)) (lower (caddr expr))))
    ((eq? (car expr) 'set-diff)
     (list '& (lower (cadr expr))
              (list 'not (lower (caddr expr)))))
    ((eq? (car expr) 'set-eq)
     (list '== (lower (cadr expr)) (lower (caddr expr))))
    ((eq? (car expr) 'set-ne)
     (list '!= (lower (cadr expr)) (lower (caddr expr))))
    ((eq? (car expr) 'set-subset)
     (list '== (list '& (lower (cadr expr))
                        (list 'not (lower (caddr expr)))) 0))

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
     (let* ((test-expr (lower (cadr expr)))
            (set-expr (caddr expr))
            (resolved
             (if (and (pair? set-expr) (eq? (car set-expr) 'id))
                 (let ((name (let ((n (cadr set-expr)))
                               n)))
                   (or (let ((c (assoc name *cast3c-constants*)))
                         (if (and c (pair? (cdr c)) (eq? (car (cdr c)) 'set-literal))
                             (cdr c) #f))
                       (let ((td (lower-type-def name)))
                         (if (and td (pair? td) (eq? (car td) 'set-literal))
                             td #f))
                       set-expr))
                 set-expr))
            (runtime-var (and (pair? resolved) (eq? (car resolved) 'id))))
       (if runtime-var
           ;; Runtime set: (s >> test) & 1
           (list '!= (list '& (list '>> (lower resolved) test-expr) 1) 0)
           ;; Constant set
           (if (and (pair? resolved) (eq? (car resolved) 'set-literal))
               (let ((lowered (lower resolved)))
                 (if (number? lowered)
                     (list '!= (list '& (list '>> lowered test-expr) 1) 0)
                     0))
               ;; Expanded member list
               (let* ((members (if (pair? resolved) (cdr resolved) '()))
                      (eqs (map (lambda (m)
                                  (list '== test-expr (lower m)))
                                members)))
                 (cond ((null? eqs) 0)
                       ((null? (cdr eqs)) (car eqs))
                       (else (let fold ((rest (cdr eqs)) (acc (car eqs)))
                               (if (null? rest) acc
                                   (fold (cdr rest) (list '| acc (car rest))))))))))))

    ;; --- Set operators: + * - on set-typed operands → | & (& ~) ---
    ;; The parser uses + for union, * for intersect, - for diff.
    ;; Detect by checking if either operand is a set-typed variable.
    ((and (memq (car expr) '(+ * -))
          (= (length expr) 3)
          (or (chp3-is-set-expr? (cadr expr))
              (chp3-is-set-expr? (caddr expr))))
     (let ((a (lower (cadr expr)))
           (b (lower (caddr expr))))
       (case (car expr)
         ((+) (list '| a b))
         ((*) (list '& a b))
         ((-) (list '& a (list 'not b))))))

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
        ;; Conditional expression
        cond-expr if-expr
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
        call-intrinsic eval field-access ident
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
     (list 'else (chp3-lower-stmt (cadr g) repr-env)))
    ((and (pair? g) (pair? (car g)))
     (list (chp3-lower-expr (car g) repr-env) (chp3-lower-stmt (cadr g) repr-env)))
    ((and (pair? g) (pair? (cdr g))
          (or (boolean? (car g)) (symbol? (car g)) (number? (car g))))
     (list (car g) (chp3-lower-stmt (cadr g) repr-env)))
    (else (list #t (chp3-lower-stmt g repr-env)))))

;; Expand replicated guards, lowering each instance.
(define (chp3-expand-and-lower-guards guard-list repr-env)
  (let loop ((gs guard-list) (acc '()))
    (if (null? gs) (reverse acc)
        (let ((g (car gs)))
          (if (and (pair? g) (memq (car g) '(repl-det-guard repl-nondet-guard
                                              repl-if repl-nondet-if)))
              (let* ((idx (cadr g)) (rng (caddr g)) (tmpl (cadddr g))
                     (lo (lower-lit-value (cadr rng) 0))
                     (hi (lower-lit-value (caddr rng) 0))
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
              (lo (lower-lit-value (cadr rng) #f))
              (hi (lower-lit-value (caddr rng) #f)))
         (if (and lo hi) #f g))))

;; Emit a runtime replicated selection IR node.
(define (chp3-emit-runtime-repl idx-name range-node guard-template repr-env)
  (let* ((idx-sym (string->symbol idx-name))
         (lo (chp3-lower-expr (cadr range-node) repr-env))
         (hi (chp3-lower-expr (caddr range-node) repr-env))
         (converted (chp3-lower-guard guard-template repr-env)))
    (list 'runtime-repl-if idx-sym (list 'range lo hi)
          (car converted) (cadr converted))))

;; Unroll a replicated selection to individual guards.
(define (chp3-unroll-repl-sel idx-name range-node guard-template result-tag repr-env)
  (let* ((lo (lower-lit-value (cadr range-node) #f))
         (hi (lower-lit-value (caddr range-node) #f)))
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
    ((eq? (car stmt) 'ghost-var-decl)
     (let ((name (let ((n (cadr stmt)))
                   (if (string? n) (string->symbol n) n))))
       (chp3-lower-stmt
        (list 'var1 (list 'decl1 (list 'id name) (caddr stmt) 'none)))))
    ((eq? (car stmt) 'ghost-var-decl-init)
     (let ((name (let ((n (cadr stmt)))
                   (if (string? n) (string->symbol n) n)))
           (ty (caddr stmt)) (init (cadddr stmt)))
       (chp3-lower-stmt
        (list 'sequence
              (list 'var1 (list 'decl1 (list 'id name) ty 'none))
              (list 'assign (list 'id name) init)))))
    ((eq? (car stmt) 'ghost-assign)
     (chp3-lower-stmt (cons 'assign (cdr stmt))))
    ((eq? (car stmt) 'pragma) 'skip)

    ;; --- Post-increment/decrement: pass through to cspc ---
    ;; cspc's convert.scm handles (increment LV) and (decrement LV).
    ;; CHP-3 uses post-inc/post-dec tags; map to cspc's tags.
    ;; The previous rewrite to (assign lv (+ lv 1)) was a semantic bug:
    ;; it evaluated the lvalue twice (#85).
    ((eq? (car stmt) 'post-inc)
     (list 'increment (lower-e (cadr stmt))))
    ((eq? (car stmt) 'post-dec)
     (list 'decrement (lower-e (cadr stmt))))

    ;; --- Assign with unpack/pack/abstract/decode special cases ---
    ((eq? (car stmt) 'assign)
     (let ((rhs (caddr stmt)))
       (cond
         ;; unpack
         ((and (pair? rhs) (eq? (car rhs) 'unpack))
          (list 'eval (list 'call-intrinsic 'unpack
                            (lower-e (cadr stmt))
                            (lower-e (cadr rhs)))))
         ;; pack
         ((and (pair? rhs) (eq? (car rhs) 'pack))
          (list 'assign (lower-e (cadr stmt))
                (list 'call-intrinsic 'pack (lower-e (cadr rhs)))))
         ;; abstract with non-ordinal encoding → decoding chain
         ;; Converts encoding value → ordinal.
         ((and (pair? rhs) (eq? (car rhs) 'abstract)
               (let ((tn (if (> (length rhs) 2)
                             (lower-resolve-type-name (caddr rhs))
                             (lower-lookup-repr-type (cadr rhs) repr-env))))
                 (and tn (not (lower-enum-is-ordinal? tn)) tn)))
          => (lambda (tn)
               (let* ((v (lower-e (cadr rhs)))
                      (lhs (lower-e (cadr stmt)))
                      (table (lower-enum-encoding-table tn)))
                 (if (number? v)
                     (let ((ord (lower-enum-encoding-to-ordinal tn v)))
                       (if ord (list 'assign lhs ord)
                           (list 'eval (list 'call-intrinsic 'assert #f))))
                     (cons 'local-if
                           (append
                            (map (lambda (e)
                                   (list (list '== v (cdr e))
                                         (list 'assign lhs (car e)))) table)
                            (list (list 'else (list 'assign lhs 0)))))))))
         ;; decode with non-ordinal encoding → validate and pass through.
         ;; The bit pattern is stored as-is (it IS the encoding value).
         ((and (pair? rhs) (eq? (car rhs) 'decode)
               (let ((tn (lower-resolve-type-name (caddr rhs))))
                 (and tn (not (lower-enum-is-ordinal? tn)) tn)))
          => (lambda (tn)
               (let* ((v (lower-e (cadr rhs)))
                      (lhs (lower-e (cadr stmt))))
                 (if (number? v)
                     ;; Validate constant bit pattern
                     (let ((ord (lower-enum-encoding-to-ordinal tn v)))
                       (if ord (list 'assign lhs v)
                           (list 'eval (list 'call-intrinsic 'assert #f))))
                     ;; Runtime value: pass through (validation at runtime)
                     (list 'assign lhs v)))))
         ;; Normal assign — recurse
         (else (list 'assign (lower-e (cadr stmt))
                     (lower-e (caddr stmt)))))))

    ;; --- var1: track set-type, register checked ranges, convert type ---
    ;; Note: repr-env is extended in the sequence handler (below),
    ;; not here. This handler just emits the converted var1 node.
    ((eq? (car stmt) 'var1)
     (let* ((decl (cadr stmt)) (id-node (cadr decl))
            (name-sym (cadr id-node)) (ty (caddr decl))
            (init (if (> (length decl) 3) (cadddr decl) 'none)))
       (chp3-register-set-typed-var! name-sym ty)
       ;; Register checked-type range for runtime range checks.
       ;; Types with explicit ranges (0 255) are checked; empty () are unchecked.
       (if (and (pair? ty) (eq? (car ty) 'integer)
                (>= (length ty) 5)
                (pair? (car (cddddr ty))))
           (let ((ranges (car (cddddr ty))))
             (if (and (number? (car ranges)) (number? (cadr ranges)))
                 (cast3c-register-proc-var-type!
                  (symbol->string name-sym)
                  ty))))
       (let ((cspc-ty (convert-type-to-csp ty)))
         (validate-cspc-type cspc-ty
           (string-append "var1 " (symbol->string name-sym)))
         (list 'var1 (list 'decl1 id-node cspc-ty init)))))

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
    ((eq? (car stmt) 'if)
     (let ((rt (chp3-check-runtime-repl (cdr stmt))))
       (if rt (chp3-emit-runtime-repl (cadr rt) (caddr rt) (cadddr rt) repr-env)
           (let ((guards (chp3-expand-and-lower-guards (cdr stmt) repr-env)))
             (if (null? guards)
                 (list 'eval (list 'call-intrinsic 'assert #f))
                 (cons 'if guards))))))
    ((eq? (car stmt) 'nondet-if)
     (let ((rt (chp3-check-runtime-repl (cdr stmt))))
       (if rt (chp3-emit-runtime-repl (cadr rt) (caddr rt) (cadddr rt) repr-env)
           (let ((guards (chp3-expand-and-lower-guards (cdr stmt) repr-env)))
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
                              (tname (lower-resolve-repr-type ty)))
                         (if tname (cons (cons name-sym tname) env) env))
                       env)))
             (seq-loop (cdr items) new-env
                       (cons (chp3-lower-stmt item new-env) acc))))))
    ((eq? (car stmt) 'parallel)
     (cons 'parallel (map (lambda (s) (chp3-lower-stmt s repr-env)) (cdr stmt))))

    ;; do/nondet-do: expand replicated guards, then lower all guards.
    ((memq (car stmt) '(do nondet-do))
     (cons (car stmt) (chp3-expand-and-lower-guards (cdr stmt) repr-env)))

    ;; Sequential loop: idx string→symbol, recurse
    ((memq (car stmt) '(elab-loop sequential-loop))
     (let ((idx (if (string? (cadr stmt)) (string->symbol (cadr stmt)) (cadr stmt)))
           (rng (caddr stmt)))
       (list 'sequential-loop idx
             (list 'range (lower-e (cadr rng)) (lower-e (caddr rng)))
             (chp3-lower-stmt (cadddr stmt) repr-env))))

    ;; Parallel loop: same
    ((memq (car stmt) '(elab-par-loop parallel-loop))
     (let ((idx (if (string? (cadr stmt)) (string->symbol (cadr stmt)) (cadr stmt)))
           (rng (caddr stmt)))
       (list 'parallel-loop idx
             (list 'range (lower-e (cadr rng)) (lower-e (caddr rng)))
             (chp3-lower-stmt (cadddr stmt) repr-env))))

    ;; Send/recv
    ((eq? (car stmt) 'send)
     (list 'send (lower-e (cadr stmt)) (lower-e (caddr stmt))))
    ((eq? (car stmt) 'recv)
     (list 'recv (lower-e (cadr stmt)) (lower-e (caddr stmt))))

    ;; Eval
    ((eq? (car stmt) 'eval)
     (list 'eval (lower-e (cadr stmt))))

    ;; Discard-assign: _ := expr → (eval expr)
    ((eq? (car stmt) 'discard-assign)
     (list 'eval (lower-e (cadr stmt))))

    ;; Receive-discard: port? → (recv port (id _discard))
    ((eq? (car stmt) 'recv-discard)
     (list 'recv (lower-e (cadr stmt)) (list 'id '_discard)))

    ;; Skip
    ((eq? (car stmt) 'skip) 'skip)

    ;; Dead declarations: skip
    ((memq (car stmt) '(procedure-skeleton func-def func-forward
                        type-def const-def task-def))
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

    ;; cspc-native statements: recurse into children
    ((memq (car stmt) '(wait assert print abort simple-if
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
  (string-append "_s" (number->string *alpha-rename-counter*)))

;; Rename all occurrences of old-sym to new-sym in a sexp tree.
;; Handles (id SYM) references and (var1 (decl1 (id SYM) ...))
;; declarations.  Does NOT recurse into chp-proc-def or
;; chp-task-def bodies (separate compilation units).
(define (alpha-rename-refs sexp old-sym new-sym)
  (cond
    ((not (pair? sexp)) sexp)
    ;; (id SYM) → (id NEW-SYM)
    ((and (eq? (car sexp) 'id)
          (eq? (cadr sexp) old-sym))
     (list 'id new-sym))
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
                     (eq? (car (cadr (cadr item))) 'id))
                (let* ((old-sym (cadr (cadr (cadr item))))
                       (shadows? (memq old-sym outer-names)))
                  (if shadows?
                      ;; Rename this variable
                      (let* ((sfx (alpha-rename-fresh-suffix))
                             (new-sym (string->symbol
                                       (string-append
                                        (symbol->string old-sym)
                                        sfx)))
                             ;; Rename the declaration
                             (new-decl
                              (list 'var1
                                    (cons 'decl1
                                          (cons (list 'id new-sym)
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
                (let* ((vname (cadr item))
                       (old-sym (if (string? vname)
                                    (string->symbol vname) vname))
                       (shadows? (memq old-sym outer-names)))
                  (if shadows?
                      (let* ((sfx (alpha-rename-fresh-suffix))
                             (new-sym (string->symbol
                                       (string-append
                                        (symbol->string old-sym) sfx)))
                             (new-decl
                              (cons 'var-decl-init
                                    (cons (symbol->string new-sym)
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
                       nat-type int-type bits-type sbits-type
                       nat-sugar-type int-sugar-type bool-type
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
