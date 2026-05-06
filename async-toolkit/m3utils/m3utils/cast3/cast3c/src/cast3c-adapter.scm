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
;; After cast3c-lower.scm runs, most CHP-3-specific lowering is done.
;; The adapter handles only FORMAT TRANSLATION:
;;   - call → apply conversion (procedure/function calls)
;;   - Type conversion (var1/decl1 type lowering via convert-type-to-csp)
;;   - Block scoping (block → flat sequence)
;;   - Statement format mapping (loop/do → cspc do, elab-loop → sequential-loop)
;;
;; Pass-through nodes (operators, array-access, probe, etc.) are handled
;; by a generic recursive default case.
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
;; Handles (+ a b), bare numbers, and symbolic operators.
;; Returns #f if expression contains unresolvable symbols.
(define (cast3c-eval-width-expr expr)
  (cond
   ((number? expr) expr)
   ((not (pair? expr)) #f)
   ;; Symbolic operators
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

;; cast3c-type-bit-width is defined in cast3c-driver.scm (loaded after
;; this file).  It handles all type formats including named types,
;; enums, records, and arrays.  The adapter's copy was removed in
;; Phase 6 of the adapter elimination (no longer needed since the
;; driver's version is always available).
;;
;; REMOVED: old cast3c-type-bit-width definition (Phase 6).

;; REMOVED: Helpers for rep/abstract/decode encoding conversion.
;; These now live in cast3c-lower.scm (the lowering pass runs before
;; the adapter, so enums/constants/encoding are already resolved).

;; ===================================================================
;; 1. Expression conversion: CHP-3 expressions → cspc expressions
;; ===================================================================

(define (cast3c-convert-expr expr)
  (cond
    ;; Atoms: bare numbers, booleans, strings pass through
    ((number? expr) expr)
    ((boolean? expr) (if expr 1 0))
    ((string? expr) expr)
    ((not (pair? expr)) expr)
    ((null? expr) expr)

    ;; -----------------------------------------------------------------
    ;; Call → apply conversion (generic procedure/function calls)
    ;; Builtins (b2i, i2b, ord, val, succ, pred) are already lowered
    ;; to bare arithmetic by cast3c-lower.scm before the adapter runs.
    ;; -----------------------------------------------------------------

    ((eq? (car expr) 'call)
     (let ((callee (cadr expr)))
       (cons 'apply
             (cons (cond
                     ((string? callee) (list 'id (string->symbol callee)))
                     ((and (pair? callee) (eq? (car callee) 'id))
                      callee)
                     (else (cast3c-convert-expr callee)))
                   (map cast3c-convert-expr (cddr expr))))))

    ;; -----------------------------------------------------------------
    ;; Default: recurse on all children (handles all pass-through nodes:
    ;; id, apply, bits, not, binary/unary ops, array-access, probe,
    ;; recv-expression, peek, if-expr, cond-expr, floored-div,
    ;; floored-mod, string-conv, call-qualified, call-lvalue,
    ;; array-constructor, record-constructor, etc.)
    ;; -----------------------------------------------------------------
    (else
     (if (pair? expr)
         (map cast3c-convert-expr expr)
         expr))))


;; REMOVED: Type intrinsic helpers (cast3c-type-first, cast3c-type-last,
;; cast3c-eval-val, cast3c-type-width-of).  These now live in
;; cast3c-lower.scm (lowering pass resolves all type intrinsics before
;; the adapter runs).

;; Extract numeric value from a bare number or simple arithmetic expression.
;; Returns default when the shape is not resolvable.
;; Kept here because cast3c-driver.scm uses it.
(define (cast3c-lit-value x default)
  (cond
    ((number? x) x)
    ;; Evaluate simple binary ops on literals
    ((and (pair? x) (memq (car x) '(sub -)))
     (let ((a (cast3c-lit-value (cadr x) #f))
           (b (cast3c-lit-value (caddr x) #f)))
       (if (and a b) (- a b) default)))
    ((and (pair? x) (memq (car x) '(add +)))
     (let ((a (cast3c-lit-value (cadr x) #f))
           (b (cast3c-lit-value (caddr x) #f)))
       (if (and a b) (+ a b) default)))
    (else default)))

;; REMOVED: cast3c-string-index-of, cast3c-subst-ident,
;; cast3c-check-single-runtime-repl, cast3c-emit-runtime-repl-sel.
;; These supported replicated selection unrolling which is now handled
;; by cast3c-lower.scm before the adapter runs.

;; ===================================================================
;; 3. Statement conversion: CHP-3 statements → cspc statements
;; ===================================================================
(define (cast3c-convert-stmt stmt)
  (cond
    ((not (pair? stmt))
     (if (and (symbol? stmt) (eq? stmt 'skip)) 'skip 'skip))
    ((null? stmt) 'skip)

    ;; Sequential composition: recurse on children as statements
    ((eq? (car stmt) 'sequence)
     (cons 'sequence (map cast3c-convert-stmt (cdr stmt))))

    ;; Parallel composition: recurse on children as statements
    ((eq? (car stmt) 'parallel)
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
       (cond
         ;; N=0: body is skip or abort (zero guards).  Do-loop with no
         ;; guards exits immediately — all guards are vacuously false.
         ((eq? body 'skip) 'skip)
         ((and (pair? body) (eq? (car body) 'eval)
               (pair? (cadr body)) (eq? (car (cadr body)) 'call-intrinsic))
          'skip)  ;; abort in selection context → skip in loop context
         ;; Body is a sel (if): extract guards for do-loop.
         ((and (pair? body) (eq? (car body) 'if))
          (cons 'do (cdr body)))
         ;; Body is something else: wrap as infinite loop.
         (else (list 'do (list #t body))))))

    ;; Deterministic selection: (if (guard cond body) ...)
    ;; After lowering, guard lists contain only plain guards (no repl-*).
    ((eq? (car stmt) 'if)
     (let ((guards (cast3c-expand-and-convert-guards (cdr stmt))))
       (if (null? guards)
           ;; N=0: zero guards.  Selection with no guards aborts
           ;; (no guard can become true).  Do-loop context catches
           ;; this and converts to skip (loop exits immediately).
           (list 'eval (list 'call-intrinsic 'assert #f))
           (cons 'if guards))))

    ;; Nondeterministic selection: treat as deterministic if.
    ((eq? (car stmt) 'nondet-if)
     (let ((guards (cast3c-expand-and-convert-guards (cdr stmt))))
       (if (null? guards)
           (list 'eval (list 'call-intrinsic 'assert #f))
           (cons 'if guards))))

    ;; Send: (send port-expr val-expr) → (send port' val')
    ;; Port-array: (send (array-access (id R) K) val)
    ((eq? (car stmt) 'send)
     (list 'send
           (cast3c-convert-port-designator (cadr stmt))
           (cast3c-convert-expr (caddr stmt))))

    ;; Receive: (recv port-expr var-expr) → (recv port' var')
    ;; Port-array: (recv (array-access (id L) K) var)
    ((eq? (car stmt) 'recv)
     (list 'recv
           (cast3c-convert-port-designator (cadr stmt))
           (cast3c-convert-expr (caddr stmt))))

    ;; Assignment: (assign lhs rhs) → (assign lhs' rhs')
    ;; Special cases (unpack/pack/abstract/decode) are now handled by
    ;; cast3c-lower.scm before the adapter runs.
    ((eq? (car stmt) 'assign)
     (list 'assign
           (cast3c-convert-expr (cadr stmt))
           (cast3c-convert-expr (caddr stmt))))

    ;; Variable declaration: (var1 (decl1 (id name) type init-or-none))
    ;; Already in cspc format — convert the type and pass through.
    ((eq? (car stmt) 'var1)
     (let* ((decl (cadr stmt))
            (id-node (cadr decl))
            (ty (caddr decl))
            (init (if (> (length decl) 3) (cadddr decl) 'none))
            (converted-ty (convert-type-to-csp ty)))
       (list 'var1 (list 'decl1 id-node converted-ty init))))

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

    ;; Skip
    ((eq? (car stmt) 'skip)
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

    ;; type-def / const-def / task-def inside a body: skip
    ;; (already processed by the elaborator or driver's type-defs pass)
    ((memq (car stmt) '(type-def const-def task-def))
     'skip)

    ;; Eval: (eval expr) — already in cspc format (from new parser).
    ;; Convert the inner expression and pass through.
    ((eq? (car stmt) 'eval)
     (list 'eval (cast3c-convert-expr (cadr stmt))))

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

    ;; Procedure/task call as statement:
    ;; (call "name" arg...) → (eval (apply (id name) arg...))
    ;; Also handles: (call (id name) arg...)
    ;; and (call-qualified "Mod" "name" arg...)
    ;; and (call-lvalue lvalue arg...)
    ((memq (car stmt) '(call call-qualified call-lvalue apply))
     (list 'eval (cast3c-convert-expr stmt)))

    ;; Default: unknown statement node — warn and try as expression
    (else
     (display "cast3c warning: unknown statement node '")
     (display (car stmt))
     (display "'")
     (newline)
     (list 'eval (cast3c-convert-expr stmt)))))

;; Convert a port designator expression.  For port arrays,
;; emit (array-access (id NAME) INDEX) — the native format cspc expects.
;; Port arrays are first-class in the cspc pipeline (CspPort.NewArray).
;; For scalar ports, falls through to the normal cast3c-convert-expr.
(define (cast3c-convert-port-designator expr)
  (cond
    ;; Port array access: (array-access BASE INDEX) — emit native cspc form.
    ;; BASE is (id R); INDEX is a bare number or (id i) etc.
    ((and (pair? expr) (eq? (car expr) 'array-access))
     (list 'array-access
           (cast3c-port-name-to-id (cadr expr))
           (cast3c-convert-expr (caddr expr))))
    ;; Scalar port or other expression
    (else (cast3c-convert-expr expr))))

;; Convert a port name node to cspc (id SYM) form.
(define (cast3c-port-name-to-id name-expr)
  (cond
    ((and (pair? name-expr) (eq? (car name-expr) 'id))
     name-expr)
    (else (cast3c-convert-expr name-expr))))

;; Convert a guard clause from CHP-3 to cspc format.
;; CHP-3: (guard cond-expr body-stmt) or (else body-stmt)
;; cspc:  (cond-expr' body-stmt') or (else body-stmt')
(define (cast3c-convert-guard g)
  (cond
    ;; Legacy tagged guard: (guard expr body)
    ((and (pair? g) (eq? (car g) 'guard))
     (list (cast3c-convert-expr (cadr g))
           (cast3c-convert-stmt (caddr g))))
    ;; Else guard: (else body)
    ((and (pair? g) (eq? (car g) 'else))
     (list 'else (cast3c-convert-stmt (cadr g))))
    ;; cspc bare-pair guard: (expr body) — already in target format,
    ;; just recurse into sub-expressions
    ((and (pair? g) (pair? (car g)))
     (list (cast3c-convert-expr (car g))
           (cast3c-convert-stmt (cadr g))))
    ;; cspc bare-pair guard with atomic expr: (#t body) or (sym body)
    ((and (pair? g) (pair? (cdr g))
          (or (boolean? (car g)) (symbol? (car g)) (number? (car g))))
     (list (car g) (cast3c-convert-stmt (cadr g))))
    (else
     (list #t (cast3c-convert-stmt g)))))

;; Convert all guards in a guard list.
;; After lowering, no repl-* guards reach the adapter — only plain
;; guards and else clauses.
(define (cast3c-expand-and-convert-guards guard-list)
  (map cast3c-convert-guard guard-list))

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
           (ty   (convert-type-to-csp (cadddr port))))
       (list 'decl1 (list 'id name) ty dir)))
    ;; Strap port: (strap-port "Name" - type)
    ;; Treated as a shared (pseudo-static) input in cspc.
    ((and (pair? port) (eq? (car port) 'strap-port))
     (let ((name (string->symbol (cadr port)))
           (ty   (convert-type-to-csp (cadddr port))))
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
