;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-nat-type.scm — Natural number type nodes (parser-emitted)
;;
;; Node types defined here:
;;   nat-type       — ranged natural type: nat[lo..hi]
;;   nat-sugar-type — width-based natural type: nat[W]
;;
;; Layout:
;;   (nat-type LO HI)
;;     LO — number|sexp: lower bound of range
;;     HI — number|sexp: upper bound of range
;;
;;   (nat-sugar-type WIDTH)
;;     WIDTH — number|sexp: bit width
;;
;; Invariants:
;;   - LO is a number or an expression sexp (for parameterized bounds)
;;   - HI is a number or an expression sexp (for parameterized bounds)
;;   - WIDTH is a number or an expression sexp (for parameterized widths)
;;   - These are the pre-elaboration forms emitted by the parser.
;;     Post-elaboration code uses the unified (integer ...) form
;;     with the nat-type? predicate from types.scm.
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicates
;; ===================================================================

(define (nat-type-node? x)
  (and (pair? x) (eq? (car x) 'nat-type)))

(define (nat-sugar-type? x)
  (and (pair? x) (eq? (car x) 'nat-sugar-type)))

;; ===================================================================
;; Constructors
;; ===================================================================

(define (make-nat-type-node lo hi)
  (list 'nat-type lo hi))

(define (make-nat-sugar-type width)
  (list 'nat-sugar-type width))

;; ===================================================================
;; Validators
;; ===================================================================

;; (nat-type-node-valid? x) — #t if x is a well-formed nat-type node.
;; Checks tag, field count, and field types.
(define (nat-type-node-valid? x)
  (and (pair? x)
       (eq? (car x) 'nat-type)
       (= (length x) 3)
       (or (number? (cadr x))    ;; LO is a number
           (pair? (cadr x)))     ;; or an expression sexp
       (or (number? (caddr x))   ;; HI is a number
           (pair? (caddr x)))))  ;; or an expression sexp

;; (nat-sugar-type-valid? x) — #t if x is a well-formed nat-sugar-type.
(define (nat-sugar-type-valid? x)
  (and (pair? x)
       (eq? (car x) 'nat-sugar-type)
       (= (length x) 2)
       (or (number? (cadr x))    ;; WIDTH is a number
           (pair? (cadr x)))))   ;; or an expression sexp

;; ===================================================================
;; Checked accessors (type-dispatching)
;; ===================================================================

;; These check that the node is of the expected type before accessing.
;; Return the field value, or call error if the node is wrong type.

(define (nat-type-node-lo node)
  (if (not (nat-type-node? node))
      (error "nat-type-node-lo: not a nat-type" node)
      (cadr node)))

(define (nat-type-node-hi node)
  (if (not (nat-type-node? node))
      (error "nat-type-node-hi: not a nat-type" node)
      (caddr node)))

(define (nat-sugar-type-width node)
  (if (not (nat-sugar-type? node))
      (error "nat-sugar-type-width: not a nat-sugar-type" node)
      (cadr node)))
