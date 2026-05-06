;; cast3c-cleanup.scm — Ghost elimination, else guard, pragma passthrough
;;
;; Phase G: Pre-compilation cleanup pass for CHP-3 S-expressions.
;; Runs BEFORE the adapter conversion, stripping proof-only constructs.
;;
;; 1. Ghost elimination: strip ghost-var-decl, ghost-assign, ghost-var-decl-init
;; 2. Else guard: ensure else-guard produces correct cspc (else body) form
;; 3. Pragmas: skip silently (they're for the synthesis tool)
;;
;; April 15, 2026 — Agent D

;; ===================================================================
;; 0. Named accessors for structured S-expression nodes
;; ===================================================================

;; Generic tag access: (TAG child...) → TAG
(define (node-tag x) (car x))

;; Statement children: (seq C...) / (par C...) / (sel G...) / (block C...) → (C...)
(define (get-stmt-children x) (cdr x))

;; Loop body: (loop BODY) → BODY
(define (get-loop-body x) (cadr x))

;; CHP body: (chp BODY) → BODY
(define (get-chp-body x) (cadr x))

;; Guard expression: (guard EXPR BODY) → EXPR
(define (get-guard-expr g) (cadr g))

;; Guard body statement: (guard EXPR BODY) → BODY
(define (get-guard-body-stmt g) (caddr g))

;; Else-guard body statement: (else-guard BODY) → BODY
(define (get-else-guard-body-stmt g) (cadr g))


;; ===================================================================
;; 1. Ghost elimination
;; ===================================================================

;; Ghost state exists for specification and proof but must NEVER appear
;; in compiled code.  Strip all ghost nodes:
;;   - (ghost-var-decl "name" type) → removed entirely
;;   - (ghost-var-decl-init "name" type val) → removed entirely
;;   - (ghost-assign lhs rhs) → removed entirely
;;   - (ghost-var "name" type) → removed entirely (in decl blocks)
;;
;; Inside sequences, removed stmts are simply dropped (not replaced
;; with skip).  This avoids empty statements that cspc would then
;; need to clean up.

(define (cast3c-strip-ghosts stmt)
  (cond
    ((not (pair? stmt)) stmt)

    ;; Ghost statements → #f (will be filtered out)
    ((memq (node-tag stmt) '(ghost-assign ghost-var-decl ghost-var-decl-init ghost-var))
     #f)

    ;; Pragma → #f (synthesis-only, skip silently)
    ((eq? (node-tag stmt) 'pragma)
     #f)

    ;; Sequence/parallel: recurse and filter out #f results
    ((memq (node-tag stmt) '(seq sequence))
     (let ((children (filter identity (map cast3c-strip-ghosts (get-stmt-children stmt)))))
       (cond ((null? children) '(skip))
             ((= (length children) 1) (car children))
             (else (cons (node-tag stmt) children)))))

    ((eq? (node-tag stmt) 'par)
     (let ((children (filter identity (map cast3c-strip-ghosts (get-stmt-children stmt)))))
       (cond ((null? children) '(skip))
             ((= (length children) 1) (car children))
             (else (cons 'par children)))))

    ;; Loop: recurse into body
    ((eq? (node-tag stmt) 'loop)
     (let ((body (cast3c-strip-ghosts (get-loop-body stmt))))
       (if body (list 'loop body) '(skip))))

    ;; Selection: recurse into guard bodies
    ((memq (node-tag stmt) '(sel det-sel nondet-sel))
     (let ((guards (map cast3c-strip-ghost-guard (get-stmt-children stmt))))
       (cons (node-tag stmt) guards)))

    ;; CHP block: recurse
    ((eq? (node-tag stmt) 'chp)
     (let ((body (cast3c-strip-ghosts (get-chp-body stmt))))
       (if body (list 'chp body) '(chp (skip)))))

    ;; Block: recurse into decls and body
    ((eq? (node-tag stmt) 'block)
     (let* ((new-children
             (map (lambda (child)
                    (cond
                      ((not (pair? child)) child)
                      ((eq? (node-tag child) 'decls)
                       (let ((kept (filter identity
                                           (map cast3c-strip-ghosts (get-stmt-children child)))))
                         (if (null? kept) '(decls) (cons 'decls kept))))
                      ((eq? (node-tag child) 'body)
                       (let ((kept (filter identity
                                           (map cast3c-strip-ghosts (get-stmt-children child)))))
                         (if (null? kept) '(body (skip)) (cons 'body kept))))
                      (else (cast3c-strip-ghosts child))))
                  (get-stmt-children stmt))))
       (cons 'block new-children)))

    ;; Everything else: pass through unchanged
    (else stmt)))

(define (cast3c-strip-ghost-guard g)
  ;; Recurse into guard bodies
  (cond
    ((and (pair? g) (eq? (node-tag g) 'guard))
     (let ((body (cast3c-strip-ghosts (get-guard-body-stmt g))))
       (list 'guard (get-guard-expr g) (or body '(skip)))))
    ((and (pair? g) (memq (node-tag g) '(else-guard else)))
     (let ((body (cast3c-strip-ghosts (get-else-guard-body-stmt g))))
       (list (node-tag g) (or body '(skip)))))
    (else g)))


;; ===================================================================
;; 2. Else guard handling
;; ===================================================================

;; The adapter's cast3c-convert-guard already converts:
;;   (else-guard body) → (else body')
;;
;; cspc's codegen emits this as the final ELSE in the IF chain,
;; NOT as ELSIF TRUE THEN.
;;
;; In the Scheme adapter (cast3c-adapter.scm), the convert-guard
;; function handles this:
;;   ((and (pair? g) (eq? (car g) 'else-guard))
;;    (list 'else (cast3c-convert-stmt (cadr g))))
;;
;; No additional work needed — the adapter already emits the correct
;; form.  This comment documents that fact.
;;
;; Verification: in cspc's codegen-m3.scm, m3-compile-local-if
;; (line 3041) handles the (else body) form by emitting:
;;   ELSE <body>
;; as the final clause.


;; ===================================================================
;; 3. Pragma passthrough
;; ===================================================================

;; CHP-3 pragmas (scheduling hints for synthesis) are stripped in
;; cast3c-strip-ghosts above.  They return #f and are filtered out.
;;
;; Pragma format in CHP-3:
;;   (pragma "ordering" "sequential")
;;   (pragma "timing" ...)
;;
;; These have no effect on simulation compilation.


;; ===================================================================
;; 4. Also strip assume/guarantee/invariant (proof-only)
;; ===================================================================

;; These are contract assertions for the proof system.  They have
;; no runtime effect in simulation.

(define (cast3c-strip-contracts stmt)
  ;; Can be combined with strip-ghosts or run separately.
  (cond
    ((not (pair? stmt)) stmt)
    ((memq (node-tag stmt) '(assume guarantee invariant)) #f)
    ((memq (node-tag stmt) '(seq sequence))
     (let ((children (filter identity (map cast3c-strip-contracts (get-stmt-children stmt)))))
       (cond ((null? children) '(skip))
             ((= (length children) 1) (car children))
             (else (cons (node-tag stmt) children)))))
    (else stmt)))


;; ===================================================================
;; 5. Combined cleanup pass
;; ===================================================================

;; Run all cleanup transformations on a CHP-3 S-expression.
;; Call this BEFORE the adapter conversion.

(define (cast3c-cleanup sexp)
  (cast3c-strip-contracts (cast3c-strip-ghosts sexp)))


(display "cast3c-cleanup.scm loaded.")
(newline)
