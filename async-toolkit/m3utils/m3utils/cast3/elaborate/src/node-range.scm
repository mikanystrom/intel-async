;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-range.scm — Range expression nodes
;;
;; Node types defined here:
;;   range — numeric range expression (lo..hi) from the parser
;;
;; Layout:
;;   (range LO HI)
;;     LO — expression: lower bound
;;     HI — expression: upper bound
;;
;; Note: These accessors use the "range-expr-" prefix to avoid
;; collision with cspc's interval-analysis range (make-range,
;; range-min, range-max in csp/src/bigint.scm).
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicates
;; ===================================================================

(define (range-expr? x)
  (and (pair? x) (eq? (car x) 'range)))

;; ===================================================================
;; Constructors
;; ===================================================================

(define (make-range-expr lo hi)
  (list 'range lo hi))

;; ===================================================================
;; Validators
;; ===================================================================

(define (range-expr-valid? x)
  (and (pair? x)
       (eq? (car x) 'range)
       (= (length x) 3)))

;; ===================================================================
;; Checked accessors
;; ===================================================================

(define (range-lo node)
  (if (not (range-expr? node))
      (error "range-lo: not a range" node)
      (cadr node)))

(define (range-hi node)
  (if (not (range-expr? node))
      (error "range-hi: not a range" node)
      (caddr node)))
