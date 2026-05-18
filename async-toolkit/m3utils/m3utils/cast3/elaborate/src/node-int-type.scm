;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-int-type.scm — Legacy int-type nodes (pre-elaboration)
;;
;; Node types defined here:
;;   int-type — legacy signed ranged integer node (pre-resolution)
;;
;; Layout:
;;   (int-type LO HI)
;;     LO — number: lower bound of the range
;;     HI — number: upper bound of the range
;;
;; Invariants:
;;   - LO and HI are always numbers (never symbols or sexps)
;;   - This is the LEGACY form. Post-elaboration, use the unified
;;     (integer #f #t W (lo hi)) form via make-int-type from types.scm.
;;   - The parser no longer emits this form; it persists in older
;;     test data and conversion passes (elab-typecheck, cast3-to-csp,
;;     cast3c-types, cast3c-lower, cast3c-topology, etc.) that accept
;;     both forms during transition.
;;
;; Unified form (post-elaboration):
;;   (integer #f #t WIDTH (LO HI))
;;   Constructor: (make-int-type lo hi) from types.scm
;;   Predicate:   (int-type? t) from types.scm
;;   Accessors:   (range-lo t), (range-hi t), (width-of t) from types.scm
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicates
;; ===================================================================

;; (legacy-int-type? x) — #t if x is a legacy (int-type LO HI) node.
;; Distinct from int-type? in types.scm which checks unified form.
(define (legacy-int-type? x)
  (and (pair? x) (eq? (car x) 'int-type)))

;; ===================================================================
;; Constructors
;; ===================================================================

;; (make-legacy-int-type lo hi) — builds a legacy int-type node.
;; Does NOT validate (that's the validator's job).
(define (make-legacy-int-type lo hi)
  (list 'int-type lo hi))

;; ===================================================================
;; Validators
;; ===================================================================

;; (legacy-int-type-valid? x) — #t if x is a well-formed legacy int-type.
;; Checks tag, field count, and field types.
(define (legacy-int-type-valid? x)
  (and (pair? x)
       (eq? (car x) 'int-type)
       (= (length x) 3)
       (number? (cadr x))        ;; LO must be a number
       (number? (caddr x))))     ;; HI must be a number

;; ===================================================================
;; Checked accessors
;; ===================================================================

;; (legacy-int-type-lo node) — returns the lower bound.
;; Checks that node is a legacy int-type first.
(define (legacy-int-type-lo node)
  (if (not (legacy-int-type? node))
      (error "legacy-int-type-lo: not an int-type" node)
      (cadr node)))

;; (legacy-int-type-hi node) — returns the upper bound.
;; Checks that node is a legacy int-type first.
(define (legacy-int-type-hi node)
  (if (not (legacy-int-type? node))
      (error "legacy-int-type-hi: not an int-type" node)
      (caddr node)))
