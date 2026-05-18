;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-bits-type.scm — Legacy bits-type nodes (pre-elaboration)
;;
;; Node types defined here:
;;   bits-type — legacy unsigned ring type node (pre-resolution)
;;
;; Layout:
;;   (bits-type WIDTH)
;;     WIDTH — number: bit width (e.g., 8, 16, 32)
;;
;; Invariants:
;;   - WIDTH is always a number (never a symbol or sexp)
;;   - This is the LEGACY form. Post-elaboration, use the unified
;;     (integer #f #f W ()) form via make-bits-type from types.scm.
;;   - The parser no longer emits this form; it persists in symtab
;;     source slots and cast3c lowering passes.
;;
;; Unified form (post-elaboration):
;;   (integer #f #f WIDTH ())
;;   Constructor: (make-bits-type w) from types.scm
;;   Predicate:   (bits-type? t) from types.scm
;;   Accessor:    (width-of t) from types.scm
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicates
;; ===================================================================

;; (legacy-bits-type? x) — #t if x is a legacy (bits-type WIDTH) node.
;; Distinct from bits-type? in types.scm which checks unified form.
(define (legacy-bits-type? x)
  (and (pair? x) (eq? (car x) 'bits-type)))

;; ===================================================================
;; Constructors
;; ===================================================================

;; (make-legacy-bits-type width) — builds a legacy bits-type node.
;; Does NOT validate (that's the validator's job).
(define (make-legacy-bits-type width)
  (list 'bits-type width))

;; ===================================================================
;; Validators
;; ===================================================================

;; (legacy-bits-type-valid? x) — #t if x is a well-formed legacy bits-type.
;; Checks tag, field count, and field types.
(define (legacy-bits-type-valid? x)
  (and (pair? x)
       (eq? (car x) 'bits-type)
       (= (length x) 2)
       (number? (cadr x))))        ;; WIDTH must be a number

;; ===================================================================
;; Checked accessors
;; ===================================================================

;; (legacy-bits-type-width node) — returns the bit width.
;; Checks that node is a legacy bits-type first.
(define (legacy-bits-type-width node)
  (if (not (legacy-bits-type? node))
      (error "legacy-bits-type-width: not a bits-type" node)
      (cadr node)))
