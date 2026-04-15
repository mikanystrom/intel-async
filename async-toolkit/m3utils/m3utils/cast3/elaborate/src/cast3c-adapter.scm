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
;; 1. Expression conversion: CHP-3 expressions → cspc expressions
;; ===================================================================

;; CHP-3 expressions use named operators (add, sub, eq, etc.)
;; cspc expressions use symbolic operators (+, -, ==, etc.)

(define (cast3c-convert-expr expr)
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

    ;; Comparison operators
    ((eq? (car expr) 'eq)
     (list '== (cast3c-convert-expr (cadr expr)) (cast3c-convert-expr (caddr expr))))
    ((eq? (car expr) 'ne)
     (list '!= (cast3c-convert-expr (cadr expr)) (cast3c-convert-expr (caddr expr))))
    ((eq? (car expr) 'gt)
     (list '> (cast3c-convert-expr (cadr expr)) (cast3c-convert-expr (caddr expr))))
    ((eq? (car expr) 'lt)
     (list '< (cast3c-convert-expr (cadr expr)) (cast3c-convert-expr (caddr expr))))
    ((eq? (car expr) 'ge)
     (list '>= (cast3c-convert-expr (cadr expr)) (cast3c-convert-expr (caddr expr))))
    ((eq? (car expr) 'le)
     (list '<= (cast3c-convert-expr (cadr expr)) (cast3c-convert-expr (caddr expr))))

    ;; Bitwise operators
    ;; CHP-3 'and' is bitwise AND; cspc uses '&' for bitwise, '&&' for logical.
    ;; In CHP-3, 'and'/'or' are overloaded (bitwise on bits, logical on bool).
    ;; For compilation, we use bitwise forms; the type system resolves semantics.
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

    ;; Shift operators
    ((eq? (car expr) 'lshift)
     (list '<< (cast3c-convert-expr (cadr expr)) (cast3c-convert-expr (caddr expr))))
    ((eq? (car expr) 'rshift)
     (list '>> (cast3c-convert-expr (cadr expr)) (cast3c-convert-expr (caddr expr))))

    ;; Unary operators
    ((eq? (car expr) 'not)
     (list 'not (cast3c-convert-expr (cadr expr))))
    ((eq? (car expr) 'neg)
     (list '- (cast3c-convert-expr (cadr expr))))
    ((eq? (car expr) 'pos)
     (cast3c-convert-expr (cadr expr)))

    ;; Bit-range extraction: (bit-range expr hi lo) → (bits expr lo hi)
    ;; NOTE: CHP-3 uses {hi:lo} order; cspc uses (bits expr lo hi) order.
    ((eq? (car expr) 'bit-range)
     (let ((base (cast3c-convert-expr (cadr expr)))
           (hi   (cast3c-convert-expr (caddr expr)))
           (lo   (cast3c-convert-expr (cadddr expr))))
       (list 'bits base lo hi)))

    ;; Field access: (field-access expr "name") → (member-access expr name)
    ((eq? (car expr) 'field-access)
     (let ((base (cast3c-convert-expr (cadr expr)))
           (field (string->symbol (caddr expr))))
       (list 'member-access base field)))

    ;; Array access: (array-access expr idx) → (array-access expr idx)
    ((eq? (car expr) 'array-access)
     (list 'array-access
           (cast3c-convert-expr (cadr expr))
           (cast3c-convert-expr (caddr expr))))

    ;; Channel probe: (probe port) → (probe port)
    ((eq? (car expr) 'probe)
     (list 'probe (cast3c-convert-expr (cadr expr))))

    ;; Conditional expression: (if-expr cond then else) → (apply choose cond then else)
    ;; cspc uses the 'choose' intrinsic for conditional expressions.
    ((eq? (car expr) 'if-expr)
     (list 'apply (list 'id 'choose)
           (cast3c-convert-expr (cadr expr))
           (cast3c-convert-expr (caddr expr))
           (cast3c-convert-expr (cadddr expr))))

    ;; Function call: (call "name" arg...) → (apply (id name) arg...)
    ((eq? (car expr) 'call)
     (cons 'apply
           (cons (list 'id (string->symbol (cadr expr)))
                 (map cast3c-convert-expr (cddr expr)))))

    ;; Pack/unpack: pass through as intrinsic calls
    ;; The compiler will need to handle these specially, but for now
    ;; convert to function-call form so the pipeline doesn't choke.
    ((eq? (car expr) 'pack)
     (list 'apply (list 'id 'pack) (cast3c-convert-expr (cadr expr))))
    ((eq? (car expr) 'unpack)
     (list 'apply (list 'id 'unpack) (cast3c-convert-expr (cadr expr))))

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

    ;; Default: try to convert children
    (else
     (cons (car expr) (map cast3c-convert-expr (cdr expr))))))


;; ===================================================================
;; 2. Type conversion: CHP-3 types → cspc types
;; ===================================================================

(define (cast3c-convert-type ty)
  (cond
    ((not (pair? ty)) ty)

    ;; nat[N] (sugar): (nat-sugar-type (int-lit N))
    ;;   → (integer #f #f N (0 2^N-1))
    ((eq? (car ty) 'nat-sugar-type)
     (let ((width (if (and (pair? (cadr ty)) (eq? (car (cadr ty)) 'int-lit))
                      (cadr (cadr ty))
                      (cadr ty))))
       (list 'integer #f #f width
             (list 0 (- (expt 2 width) 1)))))

    ;; bits[N]: (bits-type (int-lit N))
    ;;   → (integer #f #f N (0 2^N-1))
    ((eq? (car ty) 'bits-type)
     (let ((width (if (and (pair? (cadr ty)) (eq? (car (cadr ty)) 'int-lit))
                      (cadr (cadr ty))
                      (cadr ty))))
       (list 'integer #f #f width
             (list 0 (- (expt 2 width) 1)))))

    ;; sbits[N]: (sbits-type (int-lit N))
    ;;   → (integer #f #t N (-2^(N-1) 2^(N-1)-1))
    ((eq? (car ty) 'sbits-type)
     (let ((width (if (and (pair? (cadr ty)) (eq? (car (cadr ty)) 'int-lit))
                      (cadr (cadr ty))
                      (cadr ty))))
       (list 'integer #f #t width
             (list (- (expt 2 (- width 1)))
                   (- (expt 2 (- width 1)) 1)))))

    ;; nat[lo..hi]: (nat-type lo hi)
    ;;   → (integer #f #f width (lo hi))
    ;; Width is computed from range.
    ((eq? (car ty) 'nat-type)
     (let* ((lo (if (pair? (cadr ty)) (cast3c-convert-expr (cadr ty)) (cadr ty)))
            (hi (if (pair? (caddr ty)) (cast3c-convert-expr (caddr ty)) (caddr ty)))
            (width (if (and (number? lo) (number? hi))
                       (cast3c-ceiling-log2 (+ hi 1))
                       '())))
       (list 'integer #f #f width (list lo hi))))

    ;; int[lo..hi]: (int-type lo hi)
    ((eq? (car ty) 'int-type)
     (let* ((lo (if (pair? (cadr ty)) (cast3c-convert-expr (cadr ty)) (cadr ty)))
            (hi (if (pair? (caddr ty)) (cast3c-convert-expr (caddr ty)) (caddr ty)))
            (width '()))
       (list 'integer #f #t width (list lo hi))))

    ;; bool: (bool-type) → boolean
    ((eq? (car ty) 'bool-type) 'boolean)

    ;; Unbounded nat/int → infinite precision
    ((eq? (car ty) 'nat-unbounded)
     '(integer #f #f () ()))
    ((eq? (car ty) 'int-unbounded)
     '(integer #f #t () ()))

    ;; Named type: (named-type "X") → pass through for now
    ;; The elaborator should have resolved these, but if not,
    ;; treat as unbounded integer.
    ((eq? (car ty) 'named-type)
     '(integer #f #f () ()))

    ;; Qualified type: (qualified-type "Mod" "Name") → unbounded
    ((eq? (car ty) 'qualified-type)
     '(integer #f #f () ()))

    ;; Record type → structure (handled later in pack pass)
    ((eq? (car ty) 'record-type)
     ;; Build a cspc structure declaration
     (let ((fields (map (lambda (f)
                          (if (and (pair? f) (eq? (car f) 'field))
                              (list (list 'decl1
                                          (list 'id (string->symbol (cadr f)))
                                          (cast3c-convert-type (caddr f))
                                          'none))
                              f))
                        (cdr ty))))
       (list 'structure #f 'anon fields)))

    ;; Array type
    ((eq? (car ty) 'array-type)
     (let ((lo (cast3c-convert-expr (cadr ty)))
           (hi (cast3c-convert-expr (caddr ty)))
           (elem (cast3c-convert-type (cadddr ty))))
       (list 'array (list 'range lo hi) elem)))

    ;; Default: pass through
    (else ty)))

;; Helper: ceiling of log2(n), minimum 1
(define (cast3c-ceiling-log2 n)
  (if (<= n 1) 1
      (let loop ((bits 0) (val 1))
        (if (>= val n) bits
            (loop (+ bits 1) (* val 2))))))


;; ===================================================================
;; 3. Statement conversion: CHP-3 statements → cspc statements
;; ===================================================================

(define (cast3c-convert-stmt stmt)
  (cond
    ((not (pair? stmt)) 'skip)
    ((null? stmt) 'skip)

    ;; Sequential composition: (seq s1 s2 ...) → (sequence s1' s2' ...)
    ((eq? (car stmt) 'seq)
     (cons 'sequence (map cast3c-convert-stmt (cdr stmt))))

    ;; Parallel composition: (par s1 s2 ...) → (parallel s1' s2' ...)
    ((eq? (car stmt) 'par)
     (cons 'parallel (map cast3c-convert-stmt (cdr stmt))))

    ;; Repetition: (loop body) → (do (#t body'))
    ;; CHP-3's *[body] is an infinite loop with exit via guards.
    ;; cspc's (do (guard body)...) with guard=#t (always true) is the same.
    ((eq? (car stmt) 'loop)
     (let ((body (cast3c-convert-stmt (cadr stmt))))
       ;; If the body is a sel (now converted to if), wrap it in (do ...)
       ;; with the guards from the if.  If it's just a sequence, wrap as
       ;; (do (#t body)).
       (if (and (pair? body) (eq? (car body) 'local-if))
           ;; *[g1 -> s1 [] g2 -> s2] → (do (g1 s1) (g2 s2))
           (cons 'do (cdr body))
           ;; *[body] → (do (#t body))
           (list 'do (list #t body)))))

    ;; Deterministic selection: (sel (guard cond body) ...)
    ;;   → (local-if (cond body') ...)
    ;; or (if (cond body') ...) depending on whether guards may block.
    ;; For Phase A, use local-if (non-blocking deterministic selection).
    ((eq? (car stmt) 'sel)
     (let ((guards (map cast3c-convert-guard (cdr stmt))))
       (cons 'local-if guards)))

    ;; det-sel: same as sel for our purposes
    ((eq? (car stmt) 'det-sel)
     (let ((guards (map cast3c-convert-guard (cdr stmt))))
       (cons 'local-if guards)))

    ;; Send: (send port-expr val-expr) → (send port' val')
    ((eq? (car stmt) 'send)
     (list 'send
           (cast3c-convert-expr (cadr stmt))
           (cast3c-convert-expr (caddr stmt))))

    ;; Receive: (recv port-expr var-expr) → (recv port' var')
    ((eq? (car stmt) 'recv)
     (list 'recv
           (cast3c-convert-expr (cadr stmt))
           (cast3c-convert-expr (caddr stmt))))

    ;; Assignment: (assign lhs rhs) → (assign lhs' rhs')
    ((eq? (car stmt) 'assign)
     (list 'assign
           (cast3c-convert-expr (cadr stmt))
           (cast3c-convert-expr (caddr stmt))))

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
       (list 'sequence
             (list 'var1 (list 'decl1 (list 'id name) ty 'none))
             (list 'assign (list 'id name) val))))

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

    ;; chp-block: (chp-block stmt) → convert stmt
    ((eq? (car stmt) 'chp-block)
     (cast3c-convert-stmt (cadr stmt)))

    ;; Procedure/task call as statement:
    ;; (call "name" arg...) → (eval (apply (id name) arg...))
    ((eq? (car stmt) 'call)
     (list 'eval
           (cons 'apply
                 (cons (list 'id (string->symbol (cadr stmt)))
                       (map cast3c-convert-expr (cddr stmt))))))

    ;; Default: try to convert as expression wrapped in eval
    (else
     (list 'eval (cast3c-convert-expr stmt)))))

;; Convert a guard clause from CHP-3 to cspc format.
;; CHP-3: (guard cond-expr body-stmt) or (else-guard body-stmt)
;; cspc:  (cond-expr' body-stmt') or (else body-stmt')
(define (cast3c-convert-guard g)
  (cond
    ((and (pair? g) (eq? (car g) 'guard))
     (list (cast3c-convert-expr (cadr g))
           (cast3c-convert-stmt (caddr g))))
    ((and (pair? g) (eq? (car g) 'else-guard))
     (list 'else (cast3c-convert-stmt (cadr g))))
    (else
     (list #t (cast3c-convert-stmt g)))))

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
  (if (and (pair? port) (eq? (car port) 'port))
      (let ((name (string->symbol (cadr port)))
            (dir  (case (caddr port)
                    ((-) 'in)
                    ((+) 'out)
                    ((+-) 'inout)
                    (else 'none)))
            (ty   (cast3c-convert-type (cadddr port))))
        (list 'decl1 (list 'id name) ty dir))
      port))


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
             ;; Convert the CHP body only (ports are in cellinfo, not text)
             (body (cast3c-convert-stmt chp-body)))
        (cons mod-name body))
      (cons "?" 'skip)))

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
