;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-assert.scm — Assert statement node
;;
;; Node type defined here:
;;   assert — runtime assertion
;;
;; Layout:
;;   (assert EXPR)
;;     EXPR — sexp: the boolean expression being asserted
;;
;; Invariants:
;;   - EXPR is a resolved expression sexp (pair, boolean, or number)
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicate
;; ===================================================================

(define (assert? x)
  (and (pair? x) (eq? (car x) 'assert)))

;; ===================================================================
;; Constructor
;; ===================================================================

(define (make-assert expr)
  (list 'assert expr))

;; ===================================================================
;; Validator
;; ===================================================================

;; (assert-valid? x) — #t if x is a well-formed assert node.
;; Checks tag, field count, and field type.
(define (assert-valid? x)
  (and (pair? x)
       (eq? (car x) 'assert)
       (= (length x) 2)
       (or (pair? (cadr x))      ;; EXPR is a sexp
           (boolean? (cadr x))   ;; or a literal boolean
           (number? (cadr x))))) ;; or a literal number

;; ===================================================================
;; Checked accessor
;; ===================================================================

(define (assert-expr node)
  (if (not (assert? node))
      (error "assert-expr: not an assert" node)
      (cadr node)))
