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
;;   - Variable declaration conversion (var-decl→var)
;;
;; Depends on: cast3c-types.scm (type mapping)
;;
;; April 15, 2026 — Agent D

;; Load the type mapping module
;; (load "cast3c-types.scm")  ;; loaded by cast3c.scm driver

;; ===================================================================
;; 1. Expression conversion: CHP-3 expressions → cspc expressions
;; ===================================================================

;; CHP-3 expressions use named operators (add, sub, eq, etc.)
;; cspc expressions use symbolic operators (+, -, ==, etc.)

(define (convert-expr expr)
  (cond
    ;; Atoms
    ((not (pair? expr)) expr)
    ((null? expr) expr)

    ;; Identifiers: (ident "x") → (id x)
    ((eq? (car expr) 'ident)
     (list 'id (string->symbol (cadr expr))))

    ;; Qualified identifiers: (qualified "Mod" "name") → (id Mod.name)
    ((eq? (car expr) 'qualified)
     (list 'id (string->symbol
                (string-append (cadr expr) "." (caddr expr)))))

    ;; Integer literals: (int-lit N) → N
    ;; cspc uses raw numbers with radix prefix (10_N), but in
    ;; S-expression form they're just Scheme numbers.
    ((eq? (car expr) 'int-lit)
     (cadr expr))

    ;; Hex literals: (hex-lit N) → N
    ((eq? (car expr) 'hex-lit)
     (cadr expr))

    ;; Boolean literals: (bool-lit #t) → #t
    ((eq? (car expr) 'bool-lit)
     (cadr expr))

    ;; String literals: (string-lit "s") → "s"
    ((eq? (car expr) 'string-lit)
     (cadr expr))

    ;; Binary arithmetic operators
    ((eq? (car expr) 'add)
     (list '+ (convert-expr (cadr expr)) (convert-expr (caddr expr))))
    ((eq? (car expr) 'sub)
     (list '- (convert-expr (cadr expr)) (convert-expr (caddr expr))))
    ((eq? (car expr) 'mul)
     (list '* (convert-expr (cadr expr)) (convert-expr (caddr expr))))
    ((eq? (car expr) 'div)
     (list '/ (convert-expr (cadr expr)) (convert-expr (caddr expr))))
    ((eq? (car expr) 'mod)
     (list '% (convert-expr (cadr expr)) (convert-expr (caddr expr))))
    ((eq? (car expr) 'exp)
     (list '** (convert-expr (cadr expr)) (convert-expr (caddr expr))))

    ;; Comparison operators
    ((eq? (car expr) 'eq)
     (list '== (convert-expr (cadr expr)) (convert-expr (caddr expr))))
    ((eq? (car expr) 'ne)
     (list '!= (convert-expr (cadr expr)) (convert-expr (caddr expr))))
    ((eq? (car expr) 'gt)
     (list '> (convert-expr (cadr expr)) (convert-expr (caddr expr))))
    ((eq? (car expr) 'lt)
     (list '< (convert-expr (cadr expr)) (convert-expr (caddr expr))))
    ((eq? (car expr) 'ge)
     (list '>= (convert-expr (cadr expr)) (convert-expr (caddr expr))))
    ((eq? (car expr) 'le)
     (list '<= (convert-expr (cadr expr)) (convert-expr (caddr expr))))

    ;; Bitwise operators
    ;; CHP-3 'and' is bitwise AND; cspc uses '&' for bitwise, '&&' for logical.
    ;; In CHP-3, 'and'/'or' are overloaded (bitwise on bits, logical on bool).
    ;; For compilation, we use bitwise forms; the type system resolves semantics.
    ((eq? (car expr) 'and)
     (list '& (convert-expr (cadr expr)) (convert-expr (caddr expr))))
    ((eq? (car expr) 'or)
     (list '| (convert-expr (cadr expr)) (convert-expr (caddr expr))))
    ((eq? (car expr) 'xor)
     (list '^ (convert-expr (cadr expr)) (convert-expr (caddr expr))))
    ((eq? (car expr) 'bit-and)
     (list '& (convert-expr (cadr expr)) (convert-expr (caddr expr))))
    ((eq? (car expr) 'bit-or)
     (list '| (convert-expr (cadr expr)) (convert-expr (caddr expr))))

    ;; Shift operators
    ((eq? (car expr) 'lshift)
     (list '<< (convert-expr (cadr expr)) (convert-expr (caddr expr))))
    ((eq? (car expr) 'rshift)
     (list '>> (convert-expr (cadr expr)) (convert-expr (caddr expr))))

    ;; Unary operators
    ((eq? (car expr) 'not)
     (list 'not (convert-expr (cadr expr))))
    ((eq? (car expr) 'neg)
     (list '- (convert-expr (cadr expr))))
    ((eq? (car expr) 'pos)
     (convert-expr (cadr expr)))

    ;; Bit-range extraction: (bit-range expr hi lo) → (bits expr lo hi)
    ;; NOTE: CHP-3 uses {hi:lo} order; cspc uses (bits expr lo hi) order.
    ((eq? (car expr) 'bit-range)
     (let ((base (convert-expr (cadr expr)))
           (hi   (convert-expr (caddr expr)))
           (lo   (convert-expr (cadddr expr))))
       (list 'bits base lo hi)))

    ;; Field access: (field-access expr "name") → (member-access expr name)
    ((eq? (car expr) 'field-access)
     (let ((base (convert-expr (cadr expr)))
           (field (string->symbol (caddr expr))))
       (list 'member-access base field)))

    ;; Array access: (array-access expr idx) → (array-access expr idx)
    ((eq? (car expr) 'array-access)
     (list 'array-access
           (convert-expr (cadr expr))
           (convert-expr (caddr expr))))

    ;; Channel probe: (probe port) → (probe port)
    ((eq? (car expr) 'probe)
     (list 'probe (convert-expr (cadr expr))))

    ;; Conditional expression: (if-expr cond then else) → (apply choose cond then else)
    ;; cspc uses the 'choose' intrinsic for conditional expressions.
    ((eq? (car expr) 'if-expr)
     (list 'apply (list 'id 'choose)
           (convert-expr (cadr expr))
           (convert-expr (caddr expr))
           (convert-expr (cadddr expr))))

    ;; Function call: (call "name" arg...) → (apply (id name) arg...)
    ((eq? (car expr) 'call)
     (cons 'apply
           (cons (list 'id (string->symbol (cadr expr)))
                 (map convert-expr (cddr expr)))))

    ;; Pack/unpack: pass through as intrinsic calls
    ;; The compiler will need to handle these specially, but for now
    ;; convert to function-call form so the pipeline doesn't choke.
    ((eq? (car expr) 'pack)
     (list 'apply (list 'id 'pack) (convert-expr (cadr expr))))
    ((eq? (car expr) 'unpack)
     (list 'apply (list 'id 'unpack) (convert-expr (cadr expr))))

    ;; Reduction expressions
    ((eq? (car expr) 'reduce-add)
     (list 'loop-expression
           (convert-expr (cadr expr))
           (convert-expr (caddr expr))
           '+
           (convert-expr (cadddr expr))))
    ((eq? (car expr) 'reduce-and)
     (list 'loop-expression
           (convert-expr (cadr expr))
           (convert-expr (caddr expr))
           '&
           (convert-expr (cadddr expr))))

    ;; Default: try to convert children
    (else
     (cons (car expr) (map convert-expr (cdr expr))))))


;; ===================================================================
;; 2. Type conversion: CHP-3 types → cspc types
;; ===================================================================

;; Type conversion: delegates to cast3c-types.scm when loaded,
;; otherwise falls back to inline implementation.
;;
;; This is the adapter's type conversion entry point.  When running
;; under mscheme with cast3c-types.scm loaded, it calls chp3-type-to-cspc.
;; When running standalone (e.g., in test-adapter.py), this function
;; provides the same mapping.
(define (convert-type ty)
  ;; Delegate to cast3c-types if available
  ;; (For standalone use, chp3-type-to-cspc may not be defined)
  (convert-type-inline ty))

(define (convert-type-inline ty)
  (cond
    ((not (pair? ty)) ty)

    ;; nat[N] sugar: (nat-sugar-type (int-lit N))
    ;; → (integer #f #f N (0 2^N-1 #t))  — checked, full-width range
    ((eq? (car ty) 'nat-sugar-type)
     (let ((width (extract-int-lit-val (cadr ty))))
       (if width
           (list 'integer #f #f width (list 0 (- (expt 2 width) 1) #t))
           '(integer #f #f () ()))))

    ;; bits[N]: (bits-type (int-lit N))
    ;; → (integer #f #f N ())  — unchecked, wrapping
    ((eq? (car ty) 'bits-type)
     (let ((width (extract-int-lit-val (cadr ty))))
       (if width
           (list 'integer #f #f width '())
           '(integer #f #f () ()))))

    ;; sbits[N]: (sbits-type (int-lit N))
    ;; → (integer #f #t N ())  — unchecked signed, wrapping
    ((eq? (car ty) 'sbits-type)
     (let ((width (extract-int-lit-val (cadr ty))))
       (if width
           (list 'integer #f #t width '())
           '(integer #f #t () ()))))

    ;; nat[lo..hi]: (nat-type lo hi)
    ;; → (integer #f #f W (lo hi #t))  — checked subrange
    ((eq? (car ty) 'nat-type)
     (let* ((lo (extract-int-lit-val (cadr ty)))
            (hi (extract-int-lit-val (caddr ty)))
            (width (if (and (number? lo) (number? hi))
                       (max 1 (ceiling-log2-inline (+ hi 1)))
                       '())))
       (list 'integer #f #f width
             (if (and (number? lo) (number? hi))
                 (list lo hi #t)
                 '()))))

    ;; int[lo..hi]: (int-type lo hi)
    ;; → (integer #f #t W (lo hi #t))  — checked signed subrange
    ((eq? (car ty) 'int-type)
     (let* ((lo (extract-int-lit-val (cadr ty)))
            (hi (extract-int-lit-val (caddr ty)))
            (width (if (and (number? lo) (number? hi))
                       (max 1 (+ 1 (ceiling-log2-inline
                                     (+ 1 (max (abs lo) (abs hi))))))
                       '())))
       (list 'integer #f #t width
             (if (and (number? lo) (number? hi))
                 (list lo hi #t)
                 '()))))

    ;; bool: (bool-type) → (boolean #f)
    ((eq? (car ty) 'bool-type) '(boolean #f))

    ;; Unbounded nat/int → infinite precision
    ((eq? (car ty) 'nat-unbounded) '(integer #f #f () ()))
    ((eq? (car ty) 'int-unbounded) '(integer #f #t () ()))

    ;; Named/qualified types: resolved by elaborator, fallback
    ((eq? (car ty) 'named-type) '(integer #f #f () ()))
    ((eq? (car ty) 'qualified-type) '(integer #f #f () ()))

    ;; Record → structure
    ((eq? (car ty) 'record-type)
     (let ((fields (map (lambda (f)
                          (if (and (pair? f) (eq? (car f) 'field))
                              (list 'decl1
                                    (list 'id (string->symbol (cadr f)))
                                    (convert-type-inline (caddr f))
                                    'none
                                    '())
                              f))
                        (cdr ty))))
       (list 'structure #f 'anon fields)))

    ;; Array
    ((eq? (car ty) 'array-type)
     (list 'array
           (list 'range
                 (or (extract-int-lit-val (cadr ty)) (cadr ty))
                 (or (extract-int-lit-val (caddr ty)) (caddr ty)))
           (convert-type-inline (cadddr ty))))

    ;; Default
    (else ty)))

;; Helper: extract integer value from (int-lit N) or bare number
(define (extract-int-lit-val expr)
  (cond
    ((number? expr) expr)
    ((and (pair? expr) (eq? (car expr) 'int-lit) (> (length expr) 1))
     (cadr expr))
    (else #f)))

;; Helper: ceiling of log2(n), minimum 1
(define (ceiling-log2-inline n)
  (if (<= n 1) 1
      (let loop ((bits 0) (val 1))
        (if (>= val n) bits
            (loop (+ bits 1) (* val 2))))))


;; ===================================================================
;; 3. Statement conversion: CHP-3 statements → cspc statements
;; ===================================================================

(define (convert-stmt stmt)
  (cond
    ((not (pair? stmt)) 'skip)
    ((null? stmt) 'skip)

    ;; Sequential composition: (seq s1 s2 ...) → (sequence s1' s2' ...)
    ((eq? (car stmt) 'seq)
     (cons 'sequence (map convert-stmt (cdr stmt))))

    ;; Parallel composition: (par s1 s2 ...) → (parallel s1' s2' ...)
    ((eq? (car stmt) 'par)
     (cons 'parallel (map convert-stmt (cdr stmt))))

    ;; Repetition: (loop body) → (do (-1 body'))
    ;; CHP-3's *[body] is an infinite loop with exit via guards.
    ;; cspc's (do (guard body)...) with guard=-1 (true) is the same.
    ((eq? (car stmt) 'loop)
     (let ((body (convert-stmt (cadr stmt))))
       ;; If the body is a selection (if, local-if, nondet-if), lift
       ;; the guards into a do/nondet-do.
       ;; *[g1 -> s1 : g2 -> s2] → (do (g1 s1) (g2 s2))
       ;; *[body] → (do (-1 body))
       (cond
         ((and (pair? body) (eq? (car body) 'if))
          (cons 'do (cdr body)))
         ((and (pair? body) (eq? (car body) 'local-if))
          ;; local-if inside a loop → do with the same guards
          (cons 'do (cdr body)))
         ((and (pair? body) (eq? (car body) 'nondet-if))
          (cons 'nondet-do (cdr body)))
         (else
          (list 'do (list -1 body))))))

    ;; Deterministic selection: (sel (guard cond body) ...)
    ;; If any guard contains a probe, use 'if (blocking selection).
    ;; Otherwise use 'local-if (non-blocking deterministic selection).
    ((eq? (car stmt) 'sel)
     (let ((guards (map convert-guard (cdr stmt)))
           (tag (if (any-guard-has-probe? (cdr stmt)) 'if 'local-if)))
       (cons tag guards)))

    ;; det-sel: same classification as sel
    ((eq? (car stmt) 'det-sel)
     (let ((guards (map convert-guard (cdr stmt)))
           (tag (if (any-guard-has-probe? (cdr stmt)) 'if 'local-if)))
       (cons tag guards)))

    ;; Nondeterministic selection: (nondet-sel ...) → (nondet-if ...)
    ((eq? (car stmt) 'nondet-sel)
     (let ((guards (map convert-guard (cdr stmt))))
       (cons 'nondet-if guards)))

    ;; Send: (send port-expr val-expr) → (send port' val')
    ((eq? (car stmt) 'send)
     (list 'send
           (convert-expr (cadr stmt))
           (convert-expr (caddr stmt))))

    ;; Receive: (recv port-expr var-expr) → (recv port' var')
    ((eq? (car stmt) 'recv)
     (list 'recv
           (convert-expr (cadr stmt))
           (convert-expr (caddr stmt))))

    ;; Assignment: (assign lhs rhs) → (assign lhs' rhs')
    ((eq? (car stmt) 'assign)
     (list 'assign
           (convert-expr (cadr stmt))
           (convert-expr (caddr stmt))))

    ;; Variable declaration: (var-decl "name" type)
    ;;   → (var1 (decl1 (id name) type' none ()))
    ;; cspc uses var1/decl1, not var/decl.
    ((eq? (car stmt) 'var-decl)
     (let ((name (string->symbol (cadr stmt)))
           (ty   (convert-type (caddr stmt))))
       (list 'var1 (list 'decl1 (list 'id name) ty 'none '()))))

    ;; Variable declaration with init: (var-decl-init "name" type val)
    ;;   → (var1 (decl1 (id name) type' none val'))
    ((eq? (car stmt) 'var-decl-init)
     (let ((name (string->symbol (cadr stmt)))
           (ty   (convert-type (caddr stmt)))
           (val  (convert-expr (cadddr stmt))))
       (list 'var1 (list 'decl1 (list 'id name) ty 'none val))))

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

    ;; Assert: (assert expr) → (eval (apply (id assert) expr'))
    ((eq? (car stmt) 'assert)
     (list 'eval (list 'apply (list 'id 'assert)
                       (convert-expr (cadr stmt)))))

    ;; Print: (print expr) → (eval (apply (id print) expr'))
    ((eq? (car stmt) 'print)
     (list 'eval (list 'apply (list 'id 'print)
                       (convert-expr (cadr stmt)))))

    ;; CHP block: (chp body) → convert body
    ((eq? (car stmt) 'chp)
     (convert-stmt (cadr stmt)))

    ;; Block (M3-style): (block (decls ...) (body ...))
    ;; Convert decls + body into a flat sequence.
    ((eq? (car stmt) 'block)
     (let ((decls-node (assq-from-list stmt 'decls))
           (body-node  (assq-from-list stmt 'body)))
       (let ((decl-stmts (if decls-node
                              (map convert-stmt (cdr decls-node))
                              '()))
             (body-stmts (if body-node
                              (map convert-stmt (cdr body-node))
                              '())))
         (cons 'sequence (append decl-stmts body-stmts)))))

    ;; chp-block: (chp-block stmt) → convert stmt
    ((eq? (car stmt) 'chp-block)
     (convert-stmt (cadr stmt)))

    ;; Procedure/task call as statement:
    ;; (call "name" arg...) → (eval (apply (id name) arg...))
    ((eq? (car stmt) 'call)
     (list 'eval
           (cons 'apply
                 (cons (list 'id (string->symbol (cadr stmt)))
                       (map convert-expr (cddr stmt))))))

    ;; Default: try to convert as expression wrapped in eval
    (else
     (list 'eval (convert-expr stmt)))))

;; Convert a guard clause from CHP-3 to cspc format.
;; CHP-3: (guard cond-expr body-stmt) or (else-guard body-stmt)
;; cspc:  (cond-expr' body-stmt') or (else body-stmt')
(define (convert-guard g)
  (cond
    ((and (pair? g) (eq? (car g) 'guard))
     (list (convert-expr (cadr g))
           (convert-stmt (caddr g))))
    ((and (pair? g) (eq? (car g) 'else-guard))
     (list 'else (convert-stmt (cadr g))))
    (else
     (list -1 (convert-stmt g)))))

;; Check if any guard in a selection contains a probe expression.
;; A probe means the selection may block → use 'if instead of 'local-if.
(define (any-guard-has-probe? guards)
  (define (has-probe? sexp)
    (cond
      ((not (pair? sexp)) #f)
      ((eq? (car sexp) 'probe) #t)
      (else (let loop ((children (cdr sexp)))
              (cond
                ((null? children) #f)
                ((has-probe? (car children)) #t)
                (else (loop (cdr children))))))))
  (let loop ((gs guards))
    (cond
      ((null? gs) #f)
      ((and (pair? (car gs))
            (eq? (caar gs) 'guard)
            (> (length (car gs)) 1)
            (has-probe? (cadr (car gs))))
       #t)
      (else (loop (cdr gs))))))

;; Helper: find the first element in a list whose car matches tag
(define (assq-from-list lst tag)
  (cond
    ((null? lst) #f)
    ((not (pair? lst)) #f)
    ((and (pair? (car lst)) (eq? (caar lst) tag))
     (car lst))
    (else (assq-from-list (cdr lst) tag))))


;; ===================================================================
;; 4. Port conversion: CHP-3 ports → cspc port info
;; ===================================================================

;; Convert a CHP-3 port to cspc variable declaration format.
;; CHP-3: (port "Name" direction type)
;; cspc:  (decl1 (id Name) type' direction ())
(define (convert-port port)
  (if (and (pair? port) (eq? (car port) 'port))
      (let ((name (string->symbol (cadr port)))
            (dir  (case (caddr port)
                    ((-) 'in)
                    ((+) 'out)
                    ((+-) 'inout)
                    (else 'none)))
            (ty   (convert-type (cadddr port))))
        (list 'decl1 (list 'id name) ty dir '()))
      port))


;; ===================================================================
;; 5. Top-level: convert a flat-design process to cspc format
;; ===================================================================

;; Convert a single process from the flat-design.
;; Input:  (process "ModName" "TypeName" (ports ...) (chp body))
;; Output: ("ModName" . cspc-body)
;;   where cspc-body is in cspc's (sequence ...) format
(define (convert-process proc)
  (if (and (pair? proc) (eq? (car proc) 'process))
      (let* ((mod-name (cadr proc))
             (type-name (caddr proc))
             (ports-node (cadddr proc))
             (chp-body (let find ((items (cddddr proc)))
                         (cond
                           ((null? items) '(skip))
                           ((and (pair? (car items))
                                 (eq? (caar items) 'chp))
                            (cadar items))
                           (else (find (cdr items))))))
             ;; Convert ports to variable declarations
             (port-vars (map (lambda (p)
                               (list 'var1 (convert-port p)))
                             (if (pair? ports-node) (cdr ports-node) '())))
             ;; Convert the CHP body
             (body (convert-stmt chp-body)))
        ;; Wrap: port declarations + body
        (cons mod-name
              (if (null? port-vars)
                  body
                  (cons 'sequence (append port-vars (list body))))))
      (cons "?" 'skip)))

;; cddddr helper
(define (cddddr x) (cdr (cdddr x)))

;; Convert an entire flat-design to a list of (name . cspc-body) pairs.
(define (convert-flat-design design)
  (if (and (pair? design) (eq? (car design) 'flat-design))
      (map convert-process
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

(define (convert-cast3-file sexp)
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

  (define (find-ports node)
    (cond
      ((not (pair? node)) '())
      ((eq? (car node) 'process-type) (cdr node))
      (else
       (let loop ((children (cdr node)))
         (if (null? children) '()
             (let ((result (find-ports (car children))))
               (if (pair? result) result
                   (loop (cdr children)))))))))

  (let ((chp-body (find-chp-body sexp))
        (ports (find-ports sexp)))
    (if chp-body
        (let* ((port-vars (map (lambda (p) (list 'var1 (convert-port p)))
                               ports))
               (body (convert-stmt chp-body)))
          (if (null? port-vars)
              body
              (cons 'sequence (append port-vars (list body)))))
        (error "No CHP body found in cast3-file"))))


;; ===================================================================
;; 7. Main entry point
;; ===================================================================

;; Convert a CHP-3 CHP body S-expression to cspc statement format.
;; This is the primary entry point for the adapter.
(define (chp3-to-cspc sexp)
  (cond
    ((and (pair? sexp) (eq? (car sexp) 'flat-design))
     (convert-flat-design sexp))
    ((and (pair? sexp) (eq? (car sexp) 'cast3-file))
     (convert-cast3-file sexp))
    (else
     ;; Assume it's a raw CHP statement
     (convert-stmt sexp))))

(display "cast3c-adapter.scm loaded.")
(newline)
