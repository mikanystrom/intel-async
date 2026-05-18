;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-instantiated-type.scm — Instantiated type nodes
;;
;; Node types defined here:
;;   instantiated-type — a generic type applied to actual parameters
;;
;; Layout:
;;   (instantiated-type BASE ACTUALS-CLAUSE)
;;     BASE           — sexp: the generic being instantiated
;;                      (id X), (ident "X"), (member-access ...), (field-access ...),
;;                      or (inst-type ...) for nested qualified instantiation
;;     ACTUALS-CLAUSE — sexp: (actuals ARG1 ARG2 ...) list of actual parameters
;;
;; Invariants:
;;   - BASE is always a pair (a non-empty sexp)
;;   - ACTUALS-CLAUSE is always a pair whose car is the symbol 'actuals
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicates
;; ===================================================================

(define (instantiated-type? x)
  (and (pair? x) (eq? (car x) 'instantiated-type)))

;; ===================================================================
;; Constructors
;; ===================================================================

(define (make-instantiated-type base actuals-clause)
  (list 'instantiated-type base actuals-clause))

;; ===================================================================
;; Validators
;; ===================================================================

;; (instantiated-type-valid? x) — #t if x is a well-formed instantiated-type node.
;; Checks tag, field count, and field types.
(define (instantiated-type-valid? x)
  (and (pair? x)
       (eq? (car x) 'instantiated-type)
       (= (length x) 3)
       (pair? (cadr x))           ;; BASE must be a non-empty sexp
       (pair? (caddr x))          ;; ACTUALS-CLAUSE must be a pair
       (eq? (car (caddr x)) 'actuals)))  ;; ACTUALS-CLAUSE tag is 'actuals

;; ===================================================================
;; Checked accessors
;; ===================================================================

(define (instantiated-type-base node)
  (if (not (instantiated-type? node))
      (error "instantiated-type-base: not an instantiated-type" node)
      (cadr node)))

(define (instantiated-type-actuals-clause node)
  (if (not (instantiated-type? node))
      (error "instantiated-type-actuals-clause: not an instantiated-type" node)
      (caddr node)))
