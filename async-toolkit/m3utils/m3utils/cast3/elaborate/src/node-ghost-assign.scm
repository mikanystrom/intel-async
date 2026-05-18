;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-ghost-assign.scm — Ghost assignment statement node
;;
;; Node type defined here:
;;   ghost-assign — assignment to ghost (specification-only) state
;;
;; Layout:
;;   (ghost-assign LHS RHS)
;;     LHS — sexp: lvalue expression (e.g. (ident "g"))
;;     RHS — sexp: expression (e.g. (int-lit 1))
;;
;; Invariants:
;;   - LHS is always a pair (an lvalue expression node)
;;   - RHS is always a pair, number, or boolean (an expression)
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicate
;; ===================================================================

(define (ghost-assign? x)
  (and (pair? x) (eq? (car x) 'ghost-assign)))

;; ===================================================================
;; Constructor
;; ===================================================================

(define (make-ghost-assign lhs rhs)
  (list 'ghost-assign lhs rhs))

;; ===================================================================
;; Validator
;; ===================================================================

;; (ghost-assign-valid? x) — #t if x is a well-formed ghost-assign node.
;; Checks tag, field count, and field types.
(define (ghost-assign-valid? x)
  (and (pair? x)
       (eq? (car x) 'ghost-assign)
       (= (length x) 3)
       (pair? (cadr x))           ;; LHS must be an lvalue expression
       (or (pair? (caddr x))     ;; RHS is an expression sexp
           (number? (caddr x))   ;; or a literal number
           (boolean? (caddr x))))) ;; or a literal boolean

;; ===================================================================
;; Checked accessors
;; ===================================================================

(define (ghost-assign-lhs node)
  (if (not (ghost-assign? node))
      (error "ghost-assign-lhs: not a ghost-assign" node)
      (cadr node)))

(define (ghost-assign-rhs node)
  (if (not (ghost-assign? node))
      (error "ghost-assign-rhs: not a ghost-assign" node)
      (caddr node)))
