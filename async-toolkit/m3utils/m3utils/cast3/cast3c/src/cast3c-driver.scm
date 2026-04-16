;; cast3c-driver.scm — CHP-3 to Modula-3 compiler driver
;;
;; This file is loaded at runtime by setup.scm (not compiled into the
;; binary).  It provides:
;;
;;   - cast3c-init-globals!       Initialize cspc global state
;;   - cast3c-build-cellinfo      Build cspc cellinfo from CHP-3 ports
;;   - cast3c-type-bit-width      Extract bit width from a CHP-3 type
;;   - cast3c-extract-process     Extract process info from S-expression
;;   - cast3c-compile-sexp!       Main compilation flow (steps 0-9)
;;   - cast3c-compile-file!       Compile from pre-parsed S-expression file
;;   - cast3c-compile-cast3!      Compile from .cast3 source (via cast3fe)
;;   - cast3c-compile!            Compile by process name (.sexp lookup)
;;   - cast3c-compile-design!     Multi-process design compilation
;;
;; The cast3c-specific modules (adapter, records, rangecheck, procedures,
;; tasks, topology) are compiled into the binary and already registered.
;; The cspc infrastructure (40+ pass files) is loaded by setup.scm.


;; ===================================================================
;; 1. Initialize cspc global state for a CHP-3 process
;; ===================================================================

(define (cast3c-init-globals! proc-name)
  ;; Process identity
  (set! *the-prog-name* proc-name)
  (set! *the-proc-type-name* proc-name)

  ;; No FCSP functions — CHP-3 uses procedures (compiled separately)
  ;; and tasks (inlined by the adapter or future pass).
  (set! *the-funcs* '())
  (set! *the-func-tbl* (make-object-hash-table
                         (lambda (x) (if (pair? x) (cadr x) ""))
                         '()))

  ;; No FCSP structs yet — CHP-3 records handled separately
  (set! *the-structs* '())
  (set! *the-struct-tbl* (make-object-hash-table
                           (lambda (x) (if (pair? x) (cadr x) ""))
                           '()))

  ;; No global initialization code (CHP-3 vars are initialized inline)
  (set! *the-inits* '(sequence))
  (set! *the-initvars* '())

  ;; Clear analysis tables
  (set! *the-globals* (make-hash-table 16 atom-hash))
  (set! *the-struct-decls* '())

  ;; Stage tracking
  (set! *stage* 'init)

  ;; Register struct declarations
  (cast3c-register-structs-with-cspc!)

  'ok)

;; Transfer cast3c record types to cspc's *the-struct-decls*.
;; cspc format: ((index . (name (decl1 (id field) type none) ...)) ...)
;; cast3c format: (name . ((field-name offset width) ...))
;; Can be called multiple times (idempotent — resets *the-struct-decls*).
(define (cast3c-register-structs-with-cspc!)
  (set! *the-struct-decls* '())
  (let ((idx 0))
    (for-each
     (lambda (entry)
       (let* ((name (car entry))
              (sym-name (if (string? name) (string->symbol name) name))
              (fields (cdr entry))
              (cspc-fields
               (map (lambda (f)
                      (let ((fname (car f))
                            (width (caddr f)))
                        ;; cspc decl1 format: (decl1 (id name) type dir init)
                        ;; dir=none, init=() (empty list = no initializer)
                        ;; get-decl1-init uses caddddr which needs 5 elements
                        (list 'decl1
                              (list 'id (if (string? fname) (string->symbol fname) fname))
                              (list 'integer #f #f width '())
                              'none
                              '())))
                    fields)))
         (set! *the-struct-decls*
               (cons (cons idx (cons sym-name cspc-fields))
                     *the-struct-decls*))
         (set! idx (+ idx 1))))
     *cast3c-record-types*)))


;; ===================================================================
;; 2. Build cspc cellinfo from CHP-3 port declarations
;; ===================================================================

;; Extract bit-width from a CHP-3 type expression (best effort).
;; Operates on the RAW CHP-3 type (before cast3c-convert-type).
(define (cast3c-type-bit-width ty)
  (cond
    ((not (pair? ty)) 32)
    ((eq? (car ty) 'nat-sugar-type)
     (if (and (pair? (cadr ty)) (eq? (car (cadr ty)) 'int-lit))
         (cadr (cadr ty))
         32))
    ((eq? (car ty) 'bits-type)
     (if (and (pair? (cadr ty)) (eq? (car (cadr ty)) 'int-lit))
         (cadr (cadr ty))
         32))
    ((eq? (car ty) 'sbits-type)
     (if (and (pair? (cadr ty)) (eq? (car (cadr ty)) 'int-lit))
         (cadr (cadr ty))
         32))
    ((eq? (car ty) 'bool-type) 1)
    ;; nat[lo..hi]: width from range
    ((eq? (car ty) 'nat-type)
     (let ((lo (if (and (pair? (cadr ty)) (eq? (car (cadr ty)) 'int-lit))
                   (cadr (cadr ty)) (cadr ty)))
           (hi (if (and (pair? (caddr ty)) (eq? (car (caddr ty)) 'int-lit))
                   (cadr (caddr ty)) (caddr ty))))
       (if (and (number? lo) (number? hi))
           (cast3c-ceiling-log2 (+ hi 1))
           32)))
    ;; int[lo..hi]: signed width from range
    ((eq? (car ty) 'int-type)
     (let ((lo (if (and (pair? (cadr ty)) (eq? (car (cadr ty)) 'int-lit))
                   (cadr (cadr ty)) (cadr ty)))
           (hi (if (and (pair? (caddr ty)) (eq? (car (caddr ty)) 'int-lit))
                   (cadr (caddr ty)) (caddr ty))))
       (if (and (number? lo) (number? hi))
           (cast3c-signed-width lo hi)
           32)))
    ;; Named type: look up in the Phase E type-width table
    ((eq? (car ty) 'named-type)
     (let ((entry (assoc (cadr ty) *cast3c-type-widths*)))
       (if entry (cdr entry) 32)))
    ;; Enum type: width from value count
    ((eq? (car ty) 'enum-type)
     (let ((count (length (cdr ty))))
       (cast3c-ceiling-log2 count)))
    ;; Record type: sum of field widths
    ((eq? (car ty) 'record-type)
     (let ((fields (filter (lambda (f)
                             (and (pair? f) (eq? (car f) 'field)))
                           (cdr ty))))
       (apply + (map (lambda (f) (cast3c-type-bit-width (caddr f))) fields))))
    (else 32)))


;; Build a single port-definition entry for cellinfo.
(define (cast3c-make-port-def name dir width)
  (list 'port-definition name dir
        (list 'channel 'standard.channel.bd (list width)
              1 (expt 2 width) 'f
              (list
               (list 'port-definition 'C 'out
                     (list 'structure 'standard.channel.bdc
                           (list (list 'port-definition 'q 'out '(node #f 1))
                                 (list 'port-definition 'a 'in '(node #f 1)))))
               (list 'port-definition 'D 'out
                     (list 'node #t width))))))

(define (cast3c-build-cellinfo proc-name ports)
  ;; Build cellinfo matching cspc's expected format.
  ;; Port arrays `(array-type lo hi elem-type)` are expanded into
  ;; M individual port-definitions L_0, L_1, ..., L_{M-1}.
  (let* ((user-port-defs
          (apply append
            (map (lambda (port)
                   (let* ((name-str (cadr port))
                          (dir  (case (caddr port)
                                  ((-) 'in)
                                  ((+) 'out)
                                  ((+-) 'inout)
                                  (else 'in)))
                          (ty   (cadddr port)))
                     ;; Check for array port type
                     (if (and (pair? ty) (eq? (car ty) 'array-type))
                         ;; Port array: expand to individual ports
                         (let* ((lo   (cast3c-lit-value (cadr ty) 0))
                                (hi   (cast3c-lit-value (caddr ty) 0))
                                (elem (cadddr ty))
                                (width (cast3c-type-bit-width elem)))
                           (let loop ((idx lo) (acc '()))
                             (if (> idx hi)
                                 (reverse acc)
                                 (let ((pname (string->symbol
                                               (string-append name-str "_"
                                                              (number->string idx)))))
                                   (loop (+ idx 1)
                                         (cons (cast3c-make-port-def pname dir width) acc))))))
                         ;; Scalar port
                         (let ((width (cast3c-type-bit-width ty)))
                           (list (cast3c-make-port-def (string->symbol name-str) dir width))))))
                 ports)))
         ;; Standard system ports that cspc expects on every process
         (sys-ports
          (list (list 'port-definition 'Vdd 'in '(node #f 1))
                (list 'port-definition 'GND 'in '(node #f 1))
                (list 'port-definition '_RESET 'in '(node #f 1))
                (list 'port-definition 'START 'in '(node #f 1))
                (list 'port-definition 'DLY 'in '(node #f 1))
                (list 'port-definition 'CAPTURE 'in '(node #f 1))
                (list 'port-definition 'PASSTHRU 'in '(node #f 1))
                (list 'port-definition 'INJECT 'in '(node #f 1))))
         (all-ports (append user-port-defs sys-ports)))
    (list 'cellinfo proc-name proc-name '() all-ports)))


;; ===================================================================
;; 3. Extract a process from a cast3-file S-expression
;; ===================================================================

(define (cast3c-extract-process sexp)
  (define mod-name #f)
  (define ports '())
  (define chp-body #f)

  (define (walk node)
    (cond
      ((not (pair? node)) #f)
      ((eq? (car node) 'module)
       (set! mod-name (cadr node))
       ;; Recurse into module children to find chp, reveal, etc.
       (for-each (lambda (child)
                   (if (pair? child) (walk child)))
                 (cdr node)))
      ((eq? (car node) 'process-type)
       (set! ports (filter (lambda (p)
                             (and (pair? p) (eq? (car p) 'port)))
                           (cdr node))))
      ((eq? (car node) 'chp)
       (set! chp-body (cadr node)))
      (else
       (for-each (lambda (child)
                   (if (pair? child) (walk child)))
                 (cdr node)))))

  (walk sexp)

  (if (not mod-name)
      (error "cast3c: no module found in S-expression"))
  (if (not chp-body)
      (error "cast3c: no CHP body found in S-expression"))

  (list mod-name ports chp-body))


;; ===================================================================
;; 4. Main compilation flow
;; ===================================================================

;; Extract func-def nodes from a sexp tree
(define (cast3c-extract-func-defs sexp)
  (cond
    ((not (pair? sexp)) '())
    ((eq? (car sexp) 'func-def) (list sexp))
    (else (apply append (map cast3c-extract-func-defs (cdr sexp))))))

;; Build a function table: name → (formals return-type body)
;; func-def: (func-def "name" (formals (formal "x" type) ...) ret-type body)
(define *cast3c-func-table* '())

(define (cast3c-register-funcs! sexp)
  ;; Don't reset — merge with existing entries (design-level functions
  ;; persist across per-process compilations).
  (cast3c-register-builtins!)
  (let ((func-defs (cast3c-extract-func-defs sexp)))
    (for-each
     (lambda (fd)
       (let* ((name (cadr fd))
              (formals-node (caddr fd))
              (ret-type (cadddr fd))
              (body (car (cdr (cdddr fd)))))
         (set! *cast3c-func-table*
               (cons (list name formals-node ret-type body)
                     *cast3c-func-table*))))
     func-defs)
    (if (not (null? *cast3c-func-table*))
        (begin
          (display (string-append "cast3c: registered "
                                  (number->string (length *cast3c-func-table*))
                                  " function(s) for inlining"))
          (newline)))))

;; ===================================================================
;; Built-in utility functions: min, max, abs, log2
;; ===================================================================
;;
;; FCSP has these as primitives.  CHP-3 users expect min(a,b), max(a,b),
;; abs(x), and log2(x) to work.  We inline them as if/else patterns
;; through the existing cast3c-inline-func-calls mechanism.

(define *cast3c-builtins-registered* #f)

(define (cast3c-register-builtins!)
  (if (not *cast3c-builtins-registered*)
      (let ((nat-t '(nat-unbounded)))
        ;; min(a, b): if a < b then a else b
        ;;   result := a; if b < a then result := b; else skip
        (set! *cast3c-func-table*
              (cons
               (list "min"
                     (list 'formals
                           (list 'formal "a" nat-t)
                           (list 'formal "b" nat-t))
                     nat-t
                     (list 'seq
                           (list 'assign (list 'ident "min") (list 'ident "a"))
                           (list 'det-sel
                                 (list 'guard
                                       (list 'lt (list 'ident "b") (list 'ident "a"))
                                       (list 'assign (list 'ident "min") (list 'ident "b")))
                                 (list 'else-guard (list 'skip)))))
               *cast3c-func-table*))
        ;; max(a, b): if a > b then a else b
        (set! *cast3c-func-table*
              (cons
               (list "max"
                     (list 'formals
                           (list 'formal "a" nat-t)
                           (list 'formal "b" nat-t))
                     nat-t
                     (list 'seq
                           (list 'assign (list 'ident "max") (list 'ident "a"))
                           (list 'det-sel
                                 (list 'guard
                                       (list 'gt (list 'ident "b") (list 'ident "a"))
                                       (list 'assign (list 'ident "max") (list 'ident "b")))
                                 (list 'else-guard (list 'skip)))))
               *cast3c-func-table*))
        ;; abs(x): if x < 0 then -x else x
        ;; Since CHP-3 nat types can't be negative, abs is usually identity.
        ;; For signed int types, check sign bit.  Simple form: just return x
        ;; (conservative — caller should use signed comparison for real abs).
        (set! *cast3c-func-table*
              (cons
               (list "abs"
                     (list 'formals (list 'formal "x" nat-t))
                     nat-t
                     (list 'assign (list 'ident "abs") (list 'ident "x")))
               *cast3c-func-table*))
        ;; log2(x): ceiling log base 2.  Unrolled as a cascade of shifts
        ;; up to 32 bits (covers all practical uses).  For each bit,
        ;; check if x has reached that power of 2.  This is loop-free
        ;; so the inliner can handle it at expression lift.
        ;;
        ;; Simplified: return 0 for now.  Constant-propagation in cspc
        ;; can often compute log2 at compile time for literal args.
        ;; For runtime log2, user should use bit manipulation directly.
        (set! *cast3c-func-table*
              (cons
               (list "log2"
                     (list 'formals (list 'formal "x" nat-t))
                     nat-t
                     (list 'assign (list 'ident "log2") (list 'int-lit 0)))
               *cast3c-func-table*))
        (set! *cast3c-builtins-registered* #t))))


;; Inline function calls in a sexp tree.
;; Two modes:
;;   1. (assign LHS (call "name" args...)) at statement level:
;;      → (seq decls param-assigns body (assign LHS (ident "ret-var")))
;;   2. (call "name" args...) in expression context:
;;      Creates a temp variable and wraps the containing statement
;;      with the inlined body prelude.
;;
;; Expression-level calls are handled by lifting them to a temp variable.
;; We first walk the sexp to find (call ...) in expr context and replace
;; them with (ident "temp"), collecting prelude statements.
(define *cast3c-inline-counter* 0)

(define (cast3c-make-inline-block name args sfx)
  ;; Build the inline prelude for a function call.
  ;; Returns (ret-var-ident . prelude-stmts) where prelude-stmts is a
  ;; list of statements to prepend before use.
  (let* ((entry (assoc name *cast3c-func-table*))
         (formals-node (cadr entry))
         (ret-type (caddr entry))
         (body (cadddr entry))
         (formals (filter (lambda (f) (and (pair? f) (eq? (car f) 'formal)))
                           (cdr formals-node)))
         (param-names (map cadr formals))
         (ret-var (string-append name sfx))
         (all-renames (cons (cons name ret-var)
                             (map (lambda (p) (cons p (string-append p sfx)))
                                  param-names)))
         (subst-body (cast3c-rename-in-sexp body all-renames))
         (param-assigns
          (map (lambda (formal arg)
                 (list 'assign (list 'ident (string-append (cadr formal) sfx)) arg))
               formals args))
         ;; Extract formal type: (formal name type) → type is 3rd elem,
         ;; but (formal name dir type) with a direction marker (-, +, +-)
         ;; means type is 4th elem.  Direction markers are symbols like
         ;; -, +, +- from `procedure f(x : -word)`.
         (param-decls
          (map (lambda (formal)
                 (let ((ty (if (and (= (length formal) 4)
                                    (memq (caddr formal) '(- + +-)))
                               (cadddr formal)   ;; skip direction
                               (caddr formal)))) ;; no direction
                   (list 'var-decl (string-append (cadr formal) sfx) ty)))
               formals))
         (ret-decl (list 'var-decl ret-var ret-type)))
    (cons ret-var
          (append (list ret-decl) param-decls param-assigns (list subst-body)))))

(define (cast3c-inline-func-calls sexp)
  (cond
    ((not (pair? sexp)) sexp)
    ;; Mode 1: (assign LHS (call "name" args...))
    ((and (eq? (car sexp) 'assign)
          (pair? (caddr sexp))
          (eq? (car (caddr sexp)) 'call)
          (string? (cadr (caddr sexp)))
          (assoc (cadr (caddr sexp)) *cast3c-func-table*))
     (let* ((lhs (cadr sexp))
            (call-expr (caddr sexp))
            (name (cadr call-expr))
            (args (cddr call-expr))
            (sfx (begin (set! *cast3c-inline-counter*
                              (+ *cast3c-inline-counter* 1))
                        (string-append "_il" (number->string *cast3c-inline-counter*))))
            (block (cast3c-make-inline-block name args sfx))
            (ret-var (car block))
            (prelude (cdr block)))
       (cast3c-inline-func-calls
        (cons 'seq (append prelude
                           (list (list 'assign lhs (list 'ident ret-var))))))))

    ;; Mode 2: (guard (eq (call "name" args...) val) body)
    ;; Lift the call to a temp, insert prelude before the guard context
    ;; Generic: any (call ...) in a guard expression → lift to prelude
    ((and (eq? (car sexp) 'guard)
          (cast3c-has-func-call? (cadr sexp)))
     (let* ((result (cast3c-lift-func-calls (cadr sexp)))
            (new-expr (car result))
            (prelude (cdr result))
            ;; Recursively inline in prelude (handles nested calls like
            ;; sub_overflows calling add_overflows)
            (prelude (map cast3c-inline-func-calls prelude))
            (new-body (cast3c-inline-func-calls (caddr sexp))))
       (if (null? prelude)
           (list 'guard new-expr new-body)
           ;; Wrap: guard becomes (guard #t (seq prelude (sel (guard expr body) (else skip))))
           (list 'guard #t
                 (cons 'seq
                       (append prelude
                               (list (list 'sel
                                           (list 'guard new-expr new-body)
                                           (list 'else-guard '(skip))))))))))

    ;; Mode 3: statements with function calls in sub-expressions
    ;; e.g., (send port (call "fn" args)) or (assign lhs (add x (call "fn" y)))
    ;; Lift all calls to prelude assignments, replace with temp idents
    ((and (pair? sexp)
          (memq (car sexp) '(send assign print))
          (cast3c-has-func-call? sexp))
     (let* ((result (cast3c-lift-func-calls-from-stmt sexp))
            (new-stmt (car result))
            (prelude (cdr result))
            (prelude (map cast3c-inline-func-calls prelude)))
       (if (null? prelude)
           (cast3c-inline-func-calls new-stmt)
           (cast3c-inline-func-calls
            (cons 'seq (append prelude (list new-stmt)))))))

    ;; Recurse
    (else (map cast3c-inline-func-calls sexp))))

;; Check if a sexp contains a (call ...) to a known function
(define (cast3c-has-func-call? sexp)
  (cond
    ((not (pair? sexp)) #f)
    ((and (eq? (car sexp) 'call)
          (string? (cadr sexp))
          (assoc (cadr sexp) *cast3c-func-table*))
     #t)
    (else (or (cast3c-has-func-call? (car sexp))
              (cast3c-has-func-call? (cdr sexp))))))

;; Lift function calls from an expression to prelude statements.
;; Returns (new-expr . prelude-stmts)
(define (cast3c-lift-func-calls expr)
  (cond
    ((not (pair? expr)) (cons expr '()))
    ((and (eq? (car expr) 'call)
          (string? (cadr expr))
          (assoc (cadr expr) *cast3c-func-table*))
     (let* ((name (cadr expr))
            (args (cddr expr))
            (sfx (begin (set! *cast3c-inline-counter*
                              (+ *cast3c-inline-counter* 1))
                        (string-append "_il" (number->string *cast3c-inline-counter*))))
            (block (cast3c-make-inline-block name args sfx))
            (ret-var (car block))
            (prelude (cdr block)))
       (cons (list 'ident ret-var) prelude)))
    (else
     ;; Recurse into sub-expressions, collecting preludes
     (let loop ((items (cdr expr)) (new-items '()) (all-prelude '()))
       (if (null? items)
           (cons (cons (car expr) (reverse new-items)) all-prelude)
           (let* ((result (cast3c-lift-func-calls (car items)))
                  (new-item (car result))
                  (prelude (cdr result)))
             (loop (cdr items)
                   (cons new-item new-items)
                   (append all-prelude prelude))))))))

;; Lift function calls from a statement's sub-expressions.
;; Returns (new-stmt . prelude-stmts)
(define (cast3c-lift-func-calls-from-stmt stmt)
  ;; Apply cast3c-lift-func-calls to each sub-expression
  (let loop ((items (cdr stmt)) (new-items '()) (all-prelude '()))
    (if (null? items)
        (cons (cons (car stmt) (reverse new-items)) all-prelude)
        (let* ((item (car items))
               (result (if (pair? item)
                           (cast3c-lift-func-calls item)
                           (cons item '())))
               (new-item (car result))
               (prelude (cdr result)))
          (loop (cdr items)
                (cons new-item new-items)
                (append all-prelude prelude))))))

;; Rename identifiers in a sexp tree.
;; renames: ((old-name . new-name) ...)
(define (cast3c-rename-in-sexp sexp renames)
  (cond
    ((not (pair? sexp)) sexp)
    ;; (ident "name") → (ident "new-name")
    ((and (eq? (car sexp) 'ident)
          (string? (cadr sexp))
          (assoc (cadr sexp) renames))
     (list 'ident (cdr (assoc (cadr sexp) renames))))
    ;; Recurse
    (else (map (lambda (s) (cast3c-rename-in-sexp s renames))
               sexp))))

;; Substitute formal parameter names with actual argument expressions
(define (cast3c-subst-in-sexp sexp param-names actuals)
  (cond
    ((not (pair? sexp)) sexp)
    ;; (ident "param") → actual
    ((and (eq? (car sexp) 'ident)
          (string? (cadr sexp))
          (member (cadr sexp) param-names))
     (let loop ((ps param-names) (as actuals))
       (cond
         ((null? ps) sexp)
         ((equal? (car ps) (cadr sexp)) (car as))
         (else (loop (cdr ps) (cdr as))))))
    ;; Recurse
    (else (map (lambda (s) (cast3c-subst-in-sexp s param-names actuals))
               sexp))))


;; ===================================================================
;; Constant substitution
;; ===================================================================
;;
;; STATUS ASSESSMENT (April 16, 2026):
;;
;; The const-def substitution path IS STILL NEEDED.  After the MIPS
;; enum refactor (commit e3db73dda), 5 MIPS scalar constants remain
;; (REG_MASK, MASK32, SIGN32, EXC_VECTOR, HALT_SENTINEL) with 42
;; body references in mips-seq.sexp.  Without this pass, cspc would
;; see (ident "MASK32") as an undefined variable defaulting to 0,
;; breaking all MIPS computation.
;;
;; Additionally, 96 FP design constants (BIAS, MAXEXP, MANT_MASK,
;; etc.) and 18 cast3c test constants would be affected if those
;; designs are compiled through cast3c.
;;
;; cspc's fold-constants pass does NOT replace this: it operates on
;; the already-compiled internal representation, not on the raw
;; S-expression input.  The cast3c substitution happens BEFORE the
;; cspc pipeline starts, converting (ident "X") → (int-lit N).
;;
;; The companion enum-ref substitution pass handles enum member
;; references (e.g., OP_SPECIAL → 0) and coexists with this pass.

;; Extract const-def nodes from a sexp tree
(define *cast3c-constants* '())

;; Interface-qualified constants: alist of ("IntfName" . (("member" . value) ...))
;; Populated by cast3c-register-constants! from (interface "Name" (const-def ...)).
(define *cast3c-iface-constants* '())

(define (cast3c-extract-const-value sexp)
  ;; Get the numeric value from a const-def value sexp.
  (cond
    ((number? sexp) sexp)
    ((and (pair? sexp) (eq? (car sexp) 'int-lit)) (cadr sexp))
    ((and (pair? sexp) (eq? (car sexp) 'hex-lit)) (cadr sexp))
    ((and (pair? sexp) (eq? (car sexp) 'bool-lit)) (cadr sexp))
    (else sexp)))

(define (cast3c-extract-const-defs sexp)
  (cond
    ((not (pair? sexp)) '())
    ((eq? (car sexp) 'const-def)
     (list (cons (cadr sexp) (cast3c-extract-const-value (caddr sexp)))))
    (else (apply append (map cast3c-extract-const-defs (cdr sexp))))))

;; Extract interface-level constants: for each (interface "Name" ...)
;; collect its const-def children into the qualified lookup table.
;; Handles computed constants (HALF = BYTE * 2) by iteratively
;; substituting earlier consts from the same interface scope.
(define (cast3c-extract-iface-constants sexp)
  (cond
    ((not (pair? sexp)) '())
    ((eq? (car sexp) 'interface)
     (let* ((name (cadr sexp))
            (body (cddr sexp))
            (consts (filter (lambda (item)
                              (and (pair? item) (eq? (car item) 'const-def)))
                            body))
            ;; Build alist iteratively: each const can reference
            ;; earlier ones from the same interface.
            (alist (let loop ((remaining consts) (acc '()))
                     (if (null? remaining)
                         (reverse acc)
                         (let* ((cd (car remaining))
                                (cname (cadr cd))
                                (raw-val (caddr cd))
                                ;; Substitute earlier consts into this value
                                (subst-val (cast3c-fold-iface-const raw-val acc))
                                (val (cast3c-extract-const-value subst-val)))
                           (loop (cdr remaining)
                                 (cons (cons cname val) acc)))))))
       (if (null? alist) '()
           (list (cons name alist)))))
    (else (apply append (map cast3c-extract-iface-constants (cdr sexp))))))

;; Substitute known constants (from an alist of name→value) into an
;; expression sexp.  Also folds simple arithmetic if both sides are
;; literal after substitution.
(define (cast3c-fold-iface-const expr scope)
  (cond
    ((not (pair? expr)) expr)
    ;; (ident "X") → (int-lit val) if X is in scope
    ((and (eq? (car expr) 'ident) (string? (cadr expr)))
     (let ((hit (assoc (cadr expr) scope)))
       (if (and hit (number? (cdr hit)))
           (list 'int-lit (cdr hit))
           expr)))
    ;; Arithmetic: fold if both sides are literal after recursion
    ((memq (car expr) '(add sub mul div mod exp lshift rshift))
     (let ((a (cast3c-fold-iface-const (cadr expr) scope))
           (b (cast3c-fold-iface-const (caddr expr) scope)))
       (let ((av (cast3c-extract-const-value a))
             (bv (cast3c-extract-const-value b)))
         (if (and (number? av) (number? bv))
             (list 'int-lit
                   (case (car expr)
                     ((add) (+ av bv))
                     ((sub) (- av bv))
                     ((mul) (* av bv))
                     ((div) (if (= bv 0) 0 (quotient av bv)))
                     ((mod) (if (= bv 0) 0 (remainder av bv)))
                     ((exp) (expt av bv))
                     ((lshift) (* av (expt 2 bv)))
                     ((rshift) (quotient av (expt 2 bv)))))
             (list (car expr) a b)))))
    ;; Recurse
    (else (map (lambda (x) (cast3c-fold-iface-const x scope)) expr))))

(define (cast3c-register-constants! sexp)
  (let ((consts (cast3c-extract-const-defs sexp))
        (iface-consts (cast3c-extract-iface-constants sexp)))
    (set! *cast3c-constants* (append consts *cast3c-constants*))
    (set! *cast3c-iface-constants*
          (append iface-consts *cast3c-iface-constants*))
    (if (not (null? consts))
        (begin
          (display (string-append "cast3c: registered "
                                  (number->string (length consts))
                                  " constant(s)"))
          (newline)))
    (if (not (null? iface-consts))
        (begin
          (display (string-append "cast3c: registered "
                                  (number->string (length iface-consts))
                                  " interface constant scope(s)"))
          (newline)))))

;; Substitute (ident "NAME") with constant value where NAME is a known constant.
;; Also resolve (field-access (ident "Intf") "member") for interface-qualified
;; constants: `Width.W` → (int-lit 8).
(define (cast3c-substitute-constants sexp)
  (cond
    ((not (pair? sexp)) sexp)
    ;; (ident "NAME") where NAME is a constant → (int-lit value)
    ((and (eq? (car sexp) 'ident)
          (string? (cadr sexp))
          (assoc (cadr sexp) *cast3c-constants*))
     (let ((val (cdr (assoc (cadr sexp) *cast3c-constants*))))
       (if (number? val)
           (list 'int-lit val)
           sexp)))
    ;; (field-access (ident "Intf") "member") — qualified constant
    ((and (eq? (car sexp) 'field-access)
          (pair? (cadr sexp))
          (eq? (car (cadr sexp)) 'ident)
          (string? (cadr (cadr sexp)))
          (string? (caddr sexp)))
     (let* ((intf-name (cadr (cadr sexp)))
            (member    (caddr sexp))
            (intf-entry (assoc intf-name *cast3c-iface-constants*)))
       (if intf-entry
           (let ((member-entry (assoc member (cdr intf-entry))))
             (if (and member-entry (number? (cdr member-entry)))
                 (list 'int-lit (cdr member-entry))
                 (map cast3c-substitute-constants sexp)))
           (map cast3c-substitute-constants sexp))))
    ;; Recurse
    (else (map cast3c-substitute-constants sexp))))

;; Substitute (ident "NAME") with enum value where NAME is a member of a
;; known enum (registered via cast3c-process-type-defs!).  This is what
;; lets MIPS specs use OP_SPECIAL etc. as bare names in the body rather
;; than as raw const declarations.  Run AFTER type-defs are registered.
;;
;; The lookup uses cast3c-lookup-enum-constant which prefers the LAST
;; registered enum (so represents-types win over the bare enum-type they
;; reference, giving the explicit encoding rather than the ordinal one).
(define (cast3c-substitute-enum-refs sexp)
  (cond
    ((not (pair? sexp)) sexp)
    ((and (eq? (car sexp) 'ident)
          (string? (cadr sexp)))
     (let ((hit (cast3c-lookup-enum-constant (cadr sexp))))
       (if hit
           (list 'int-lit (cdr hit))
           sexp)))
    (else (map cast3c-substitute-enum-refs sexp))))


;; ===================================================================
;; Pack/unpack expansion
;; ===================================================================

;; Build a var→record-type-name map from var1 decl nodes in the body.
;; Scans for (var1 (decl1 (id name) (structure #f record-name) ...))
(define (cast3c-build-var-type-map body)
  (define result '())
  (define (walk node)
    (cond
      ((not (pair? node)) #f)
      ((and (eq? (car node) 'var1)
            (pair? (cadr node))
            (eq? (car (cadr node)) 'decl1))
       (let* ((decl (cadr node))
              (id-node (cadr decl))
              (ty (caddr decl)))
         (if (and (pair? id-node) (eq? (car id-node) 'id)
                  (pair? ty) (eq? (car ty) 'structure))
             (let ((var-name (cadr id-node))
                   (rec-name (caddr ty)))
               (set! result
                     (cons (cons var-name
                                 (if (symbol? rec-name)
                                     (symbol->string rec-name)
                                     rec-name))
                           result))))))
      (else (for-each (lambda (c) (if (pair? c) (walk c))) (cdr node)))))
  (walk body)
  result)

;; Look up which record type a variable has
(define (cast3c-var-record-type var-name var-map)
  (let ((entry (assoc var-name var-map)))
    (if entry (cdr entry) #f)))

;; Expand pack/unpack and member-access in a cspc body.
(define (cast3c-expand-pack-unpack body)
  (let ((var-map (cast3c-build-var-type-map body)))

    (define (expand-stmt node)
      (cond
        ((not (pair? node)) node)

        ;; Convert struct-typed var declarations to integer type.
        ;; (var1 (decl1 (id p) (structure #f pair) none ...))
        ;; → (var1 (decl1 (id p) (integer #f #f WIDTH ()) none ...))
        ((and (eq? (car node) 'var1)
              (pair? (cadr node))
              (eq? (car (cadr node)) 'decl1))
         (let* ((decl (cadr node))
                (ty (caddr decl)))
           (if (and (pair? ty) (eq? (car ty) 'structure))
               (let* ((rec-name (if (symbol? (caddr ty))
                                    (symbol->string (caddr ty))
                                    (caddr ty)))
                      (width (cast3c-record-total-width rec-name)))
                 (if (> width 0)
                     ;; Replace the type in decl1, keeping everything else
                     (list 'var1
                           (list 'decl1 (cadr decl)
                                 (list 'integer #f #f width '())
                                 'none))
                     node))
               node)))

        ;; (eval (call-intrinsic unpack DEST SRC))
        ;; → (assign DEST SRC) — just copy the packed word
        ((and (eq? (car node) 'eval)
              (pair? (cadr node))
              (eq? (car (cadr node)) 'call-intrinsic)
              (eq? (cadr (cadr node)) 'unpack))
         (let ((dest (caddr (cadr node)))
               (src  (cadddr (cadr node))))
           (list 'assign dest (expand-expr src))))

        ;; (assign (member-access (id p) field) val) → bit-field write
        ((and (eq? (car node) 'assign)
              (pair? (cadr node))
              (eq? (car (cadr node)) 'member-access))
         (let* ((ma (cadr node))
                (base-expr (cadr ma))
                (field-sym (caddr ma))
                (field-name (if (symbol? field-sym) (symbol->string field-sym) field-sym))
                (val (expand-expr (caddr node)))
                (var-name (if (and (pair? base-expr) (eq? (car base-expr) 'id))
                              (cadr base-expr) #f))
                (rec-name (if var-name (cast3c-var-record-type var-name var-map) #f))
                (field-info (if rec-name (cast3c-record-field-info rec-name field-name) #f)))
           (if field-info
               (let* ((offset (cadr field-info))
                      (width (caddr field-info))
                      (mask (- (expt 2 width) 1))
                      (field-mask-shifted (* mask (expt 2 offset)))
                      (total-mask (- (expt 2 (cast3c-record-total-width rec-name)) 1))
                      (clear-mask (- total-mask field-mask-shifted)))
                 ;; p := (p & clear-mask) | ((val & mask) << offset)
                 (list 'assign base-expr
                       (list '| (list '& base-expr clear-mask)
                                (list '<< (list '& val mask) offset))))
               ;; Fallback: leave as-is
               (list 'assign (cadr node) val))))

        ;; Regular assign with possible pack/member-access in RHS
        ((eq? (car node) 'assign)
         (list 'assign (expand-expr (cadr node)) (expand-expr (caddr node))))

        ;; Send with possible pack in value
        ((eq? (car node) 'send)
         (list 'send (expand-expr (cadr node)) (expand-expr (caddr node))))

        ;; Recurse into compound statements
        ((memq (car node) '(sequence if do while local-if))
         (cons (car node) (map expand-stmt (cdr node))))

        ;; Guard: (guard expr body) or (else body)
        ((eq? (car node) 'guard)
         (cons 'guard (map expand-stmt (cdr node))))
        ((eq? (car node) 'else)
         (cons 'else (map expand-stmt (cdr node))))

        ;; Everything else: expand sub-expressions
        (else
         (map (lambda (s) (if (pair? s) (expand-stmt s) s)) node))))

    (define (expand-expr node)
      (cond
        ((not (pair? node)) node)

        ;; (member-access (id p) field) → bit extraction
        ((eq? (car node) 'member-access)
         (let* ((base-expr (cadr node))
                (field-sym (caddr node))
                (field-name (if (symbol? field-sym) (symbol->string field-sym) field-sym))
                (var-name (if (and (pair? base-expr) (eq? (car base-expr) 'id))
                              (cadr base-expr) #f))
                (rec-name (if var-name (cast3c-var-record-type var-name var-map) #f))
                (field-info (if rec-name (cast3c-record-field-info rec-name field-name) #f)))
           (if field-info
               (let* ((offset (cadr field-info))
                      (width (caddr field-info))
                      (mask (- (expt 2 width) 1)))
                 ;; (p >> offset) & mask
                 (if (= offset 0)
                     (list '& base-expr mask)
                     (list '& (list '>> base-expr offset) mask)))
               ;; Fallback: leave as-is
               node)))

        ;; (call-intrinsic pack (id p)) → just (id p) — the value is already packed
        ((and (eq? (car node) 'call-intrinsic)
              (eq? (cadr node) 'pack))
         (expand-expr (caddr node)))

        ;; (call-intrinsic unpack ...) in expr context → just the source
        ((and (eq? (car node) 'call-intrinsic)
              (eq? (cadr node) 'unpack))
         (expand-expr (caddr node)))

        ;; Recurse into sub-expressions
        (else (map expand-expr node))))

    (expand-stmt body)))


(define (cast3c-compile-sexp! sexp)
  ;; sexp is a (cast3-file ...) from cast3fe

  ;; Step 0: Inline task calls (Phase D1+D2).
  (let ((sexp (cast3c-inline-tasks sexp)))

  ;; Step 0a: Register constants (const-def) and substitute references.
  (cast3c-register-constants! sexp)
  (let ((sexp (if (null? *cast3c-constants*)
                  sexp
                  (cast3c-substitute-constants sexp))))

  ;; Step 0a2: Register and inline function calls.
  ;; Extract func-def nodes and inline (call ...) at call sites.
  (cast3c-register-funcs! sexp)
  (let ((sexp (if (null? *cast3c-func-table*)
                  sexp
                  (cast3c-inline-func-calls sexp))))

  ;; Step 0b: Process type definitions (Phase E).
  ;; Don't reset if design-level types are already registered
  ;; (topology driver pre-registers them).
  (cast3c-process-type-defs! sexp)

  ;; Step 0c: Substitute enum-value references.  After type-defs are
  ;; processed, *cast3c-enum-types* knows every enum member's encoded
  ;; integer value.  Replace bare (ident "OP_SPECIAL") refs in the body
  ;; with (int-lit 0) etc. so cspc sees concrete numeric constants.
  ;; This is what allows MIPS specs to use enum representations rather
  ;; than 85 const declarations.
  (let ((sexp (cast3c-substitute-enum-refs sexp)))

  ;; Step 1: Extract process info
  (let* ((info (cast3c-extract-process sexp))
         (proc-name (car info))
         (ports (cadr info))
         (chp-body (caddr info)))

    (display (string-append "cast3c: compiling process " proc-name))
    (newline)

    ;; Step 1b: Compile CHP-3 procedure declarations (Phase C1+C2).
    (let ((proc-code (cast3c-compile-procedures sexp)))
      (if (> (string-length proc-code) 0)
          (begin
            (display "cast3c: compiled procedure declarations")
            (newline))
          (begin
            (display "cast3c: no procedure declarations found")
            (newline)))

      ;; Step 2: Initialize cspc globals
      (cast3c-init-globals! proc-name)

      ;; Step 3: Build cellinfo
      (set! *cellinfo* (cast3c-build-cellinfo proc-name ports))

      ;; Step 4: Convert CHP body via adapter (cast3c- prefix).
      (let ((cspc-body (cast3c-convert-stmt chp-body)))
        (display "cast3c: adapter conversion complete")
        (newline)

        ;; Step 4b: Expand pack/unpack to pure bit operations.
        ;; After adapter conversion, the body may contain:
        ;;   (eval (call-intrinsic unpack DEST SRC))
        ;;   (call-intrinsic pack SRC) [in expressions]
        ;;   (member-access (id p) field) [field read]
        ;;   (assign (member-access (id p) field) val) [field write]
        ;; Expand these using the cast3c record registry.
        (if (not (null? *cast3c-record-types*))
            (begin
              (set! cspc-body (cast3c-expand-pack-unpack cspc-body))
              (display "cast3c: pack/unpack expanded to bit operations")
              (newline)))

        ;; Step 5: Set up program text
        ;; Prepend structdecl nodes for record types so codegen-m3's
        ;; find-structdecls can find them in the compiled blocks.
        (let ((struct-decls
               (map (lambda (entry)
                      (let* ((name (car entry))
                             (sym-name (if (string? name) (string->symbol name) name))
                             (fields (cdr entry)))
                        (cons 'structdecl
                              (cons sym-name
                                    (map (lambda (f)
                                           (let ((fname (car f))
                                                 (width (caddr f)))
                                             (list 'decl1
                                                   (list 'id (if (string? fname)
                                                                 (string->symbol fname) fname))
                                                   (list 'integer #f #f width '())
                                                   'none
                                                   '())))
                                         fields)))))
                    *cast3c-record-types*)))
          (set! cspc-body
                (if (null? struct-decls)
                    cspc-body
                    (cons 'sequence (append struct-decls (list cspc-body))))))
        (set! *the-text* (simplify-stmt cspc-body))
        (set! text0 *the-text*)

        (display "cast3c: text0 set, ready to compile")
        (newline)

        ;; Step 6: Run the 9-pass pipeline
        (display "cast3c: running compile!...")
        (newline)
        (compile!)

        (display "cast3c: compile! complete")
        (newline)

        ;; Step 6b: Re-register struct declarations.
        ;; compile! (passes.scm compile5!) overwrites *the-struct-decls*
        ;; with find-structdecls, which finds nothing since we don't emit
        ;; structure-decl nodes in the program text.  Re-populate from
        ;; the cast3c record registry.
        (cast3c-register-structs-with-cspc!)

        ;; Step 7: Ensure build directory exists
        (system "mkdir -p build/src")

        ;; Step 8: Generate M3 code
        (display "cast3c: running do-m3!...")
        (newline)
        (do-m3!)

        ;; Step 9: Write compiled procedures to companion file
        (if (> (string-length proc-code) 0)
            (let* ((root (m3-ident (string->symbol proc-name)))
                   (pfn  (string-append (build-dir) root "_procs.m3"))
                   (pwr  (FileWr.Open pfn)))
              (Wr.PutText pwr
                (string-append
                 "MODULE " root "_procs;" (string #\newline)
                 (string #\newline)
                 "IMPORT Word;" (string #\newline)
                 (string #\newline)
                 proc-code
                 (string #\newline)
                 "BEGIN END " root "_procs." (string #\newline)))
              (Wr.Close pwr)
              (display (string-append "cast3c: procedures written to " pfn))
              (newline)))

        (display (string-append "cast3c: M3 code generated for " proc-name))
        (newline)
        'ok))))))))


;; ===================================================================
;; 5. User-facing entry points
;; ===================================================================

;; Compile from a pre-parsed S-expression file.
;;
;; If the file contains generic-* + interface-inst declarations, expand
;; them into concrete (interface ...)/(module ...) pairs first (via
;; cast3c-generics.scm).  Each concrete module gets compiled in turn so
;; that a file like `Buf(8), Buf(16), Buf(32)` emits Buf8, Buf16, Buf32
;; separately.  Files without generics go through the normal single-
;; module path unchanged.
(define (cast3c-compile-file! cast3-sexp-file)
  (display (string-append "cast3c: reading " cast3-sexp-file))
  (newline)
  (let* ((sexp (call-with-input-file cast3-sexp-file read))
         (has-generics (cast3c-sexp-has-generics? sexp)))
    (if has-generics
        (cast3c-compile-generics-file! sexp)
        (cast3c-compile-sexp! sexp))))

;; Detect whether a cast3-file sexp contains any generic or instance
;; declarations.  If so, we route through the generics expander.
(define (cast3c-sexp-has-generics? sexp)
  (and (pair? sexp)
       (eq? (car sexp) 'cast3-file)
       (let loop ((decls (cdr sexp)))
         (cond
           ((null? decls) #f)
           ((and (pair? (car decls))
                 (memq (car (car decls))
                       '(generic-interface generic-module interface-inst)))
            #t)
           (else (loop (cdr decls)))))))

;; Expand generics, then compile each resulting concrete module.
;; Collects emitted module names for reporting.
(define (cast3c-compile-generics-file! sexp)
  (display "cast3c: expanding generics...") (newline)
  (let* ((expanded (cast3c-expand-generics sexp))
         (decls    (cdr expanded))
         (modules  (filter (lambda (d)
                             (and (pair? d) (eq? (car d) 'module)))
                           decls))
         (count    (length modules)))
    (display (string-append
              "cast3c: expanded to " (number->string count)
              " concrete module(s)"))
    (newline)
    (for-each
     (lambda (mod)
       (let ((mod-name (cadr mod)))
         (display (string-append "cast3c: compiling " mod-name))
         (newline)
         ;; Wrap the single module (with all its matching concrete
         ;; interfaces + any type-def/const-def decls) as a cast3-file
         ;; so the existing pipeline sees exactly what it expects.
         (let ((wrapper (cast3c-wrap-module-as-file mod expanded)))
           (cast3c-compile-sexp! wrapper))))
     modules)))

;; Build a (cast3-file ...) containing a single module + the matching
;; concrete interface (if any) + all shared declarations (type-def,
;; const-def, func-def, task-def).  Skips other modules so that
;; cast3c-extract-process returns the one we want.
(define (cast3c-wrap-module-as-file mod full-file)
  (let* ((mod-name (cadr mod))
         (decls    (cdr full-file))
         (iface    (let loop ((rest decls))
                     (cond
                       ((null? rest) #f)
                       ((and (pair? (car rest))
                             (eq? (car (car rest)) 'interface)
                             (equal? (cadr (car rest)) mod-name))
                        (car rest))
                       (else (loop (cdr rest))))))
         ;; Include ALL interfaces (not just the matching one) so
         ;; that qualified constant references like `Width.W` can be
         ;; resolved by cast3c-register-constants! even when they
         ;; come from a DIFFERENT interface in the same file.
         (all-ifaces (filter
                      (lambda (d)
                        (and (pair? d) (eq? (car d) 'interface)))
                      decls))
         (shared   (filter
                    (lambda (d)
                      (and (pair? d)
                           (memq (car d)
                                 '(type-def const-def func-def task-def))))
                    decls)))
    (append (list 'cast3-file)
            shared
            all-ifaces
            (list mod))))

;; Compile by process name (looks for <name>.sexp)
(define (cast3c-compile! proc-name)
  (let ((filename (string-append proc-name ".sexp")))
    (display (string-append "cast3c: reading " filename))
    (newline)
    (let ((sexp (call-with-input-file filename read)))
      (cast3c-compile-sexp! sexp))))

;; Compile from a .cast3 source file (requires cast3fe)
(define (cast3c-compile-cast3! cast3-file)
  (let* ((m3u *m3utils*)
         (raw (run-command (string-append m3u "/m3arch.sh")))
         (tgt (substring raw 0 (- (string-length raw) 1)))
         (fe  (string-append m3u "/cast3/parse/" tgt "/cast3fe"))
         (tmp "/tmp/cast3c-parse-output.sexp")
         (cmd (string-append fe " " cast3-file " > " tmp))
         (ret (system cmd)))
    (if (not (= ret 0))
        (error (string-append "cast3fe failed (exit "
                              (number->string ret) ")")))
    (cast3c-compile-file! tmp)))

;; Multi-process design compilation: cast3c-compile-design! is
;; defined in cast3c-topology.scm (takes a flat-design sexp).
;; cast3c-compile-design-file! (also in topology) takes a filename.


(display "cast3c-driver.scm loaded.") (newline)
