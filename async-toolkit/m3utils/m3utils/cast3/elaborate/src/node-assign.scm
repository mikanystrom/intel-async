;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-assign.scm — Assignment statement nodes
;;
;; Node types defined here:
;;   assign       — assignment statement
;;   ghost-assign — specification-only assignment (stripped before synthesis)
;;
;; Layout:
;;   (assign LHS RHS)
;;     LHS — sexp: lvalue expression (ident, id, array-access, member-access)
;;     RHS — sexp: any expression
;;
;;   (ghost-assign LHS RHS)
;;     LHS — sexp: lvalue expression
;;     RHS — sexp: any expression
;;
;; Invariants:
;;   - LHS is always a pair (an expression sexp, never a bare symbol)
;;   - RHS is always a pair, number, or boolean (an expression or literal)
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicates
;; ===================================================================

(define (assign? x)
  (and (pair? x) (eq? (car x) 'assign)))

(define (ghost-assign? x)
  (and (pair? x) (eq? (car x) 'ghost-assign)))

;; ===================================================================
;; Constructors
;; ===================================================================

(define (make-assign lhs rhs)
  (list 'assign lhs rhs))

(define (make-ghost-assign lhs rhs)
  (list 'ghost-assign lhs rhs))

;; ===================================================================
;; Validators
;; ===================================================================

;; (assign-valid? x) — #t if x is a well-formed assign node.
;; Checks tag, field count, and field types.
(define (assign-valid? x)
  (and (pair? x)
       (eq? (car x) 'assign)
       (= (length x) 3)
       (pair? (cadr x))         ;; LHS must be an expression sexp
       (or (pair? (caddr x))    ;; RHS is a sexp
           (number? (caddr x))  ;; or a literal number
           (boolean? (caddr x))))) ;; or a literal boolean

;; (ghost-assign-valid? x) — #t if x is a well-formed ghost-assign node.
(define (ghost-assign-valid? x)
  (and (pair? x)
       (eq? (car x) 'ghost-assign)
       (= (length x) 3)
       (pair? (cadr x))         ;; LHS must be an expression sexp
       (or (pair? (caddr x))    ;; RHS is a sexp
           (number? (caddr x))  ;; or a literal number
           (boolean? (caddr x))))) ;; or a literal boolean

;; ===================================================================
;; Checked accessors (type-dispatching)
;; ===================================================================

;; These check that the node is of the expected type before accessing.
;; Return the field value, or call error if the node is wrong type.

(define (assign-lhs node)
  (if (not (assign? node))
      (error "assign-lhs: not an assign" node)
      (cadr node)))

(define (assign-rhs node)
  (if (not (assign? node))
      (error "assign-rhs: not an assign" node)
      (caddr node)))

(define (ghost-assign-lhs node)
  (if (not (ghost-assign? node))
      (error "ghost-assign-lhs: not a ghost-assign" node)
      (cadr node)))

(define (ghost-assign-rhs node)
  (if (not (ghost-assign? node))
      (error "ghost-assign-rhs: not a ghost-assign" node)
      (caddr node)))
