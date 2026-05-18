;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-skip.scm — Skip (no-op) statement node
;;
;; Node type defined here:
;;   skip — nullary no-op statement
;;
;; Layout:
;;   (skip)
;;     No fields. Zero-element body.
;;
;; Invariants:
;;   - Always a one-element list with tag 'skip
;;   - No fields to validate beyond the tag
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicate
;; ===================================================================

(define (skip? x)
  (and (pair? x) (eq? (car x) 'skip)))

;; ===================================================================
;; Constructor
;; ===================================================================

(define (make-skip)
  (list 'skip))

;; ===================================================================
;; Validator
;; ===================================================================

;; (skip-valid? x) — #t if x is a well-formed skip node.
;; Checks tag and field count (must be exactly 1 element).
(define (skip-valid? x)
  (and (pair? x)
       (eq? (car x) 'skip)
       (= (length x) 1)))
