;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-sbits-type.scm — Signed bit-vector type node (parser-emitted)
;;
;; Node types defined here:
;;   sbits-type — signed bit-vector type: sbits[W]
;;
;; Layout:
;;   (sbits-type WIDTH)
;;     WIDTH — number|sexp: bit width (e.g., (int-lit N) from parser,
;;             or a bare integer after unwrapping)
;;
;; Invariants:
;;   - WIDTH is a number or an expression sexp (for parameterized widths)
;;   - This is the pre-elaboration form emitted by the parser.
;;     Post-elaboration code uses the unified (integer #f #t W ())
;;     form with the sbits-type? predicate from types.scm.
;;   - Normalization to unified form is performed by:
;;       cast3c-types.scm:normalize-type
;;       elab-typecheck.scm:normalize-type-node
;;       cast3-to-csp.scm:type-to-csp
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicates
;; ===================================================================

(define (sbits-type-node? x)
  (and (pair? x) (eq? (car x) 'sbits-type)))

;; ===================================================================
;; Constructors
;; ===================================================================

(define (make-sbits-type-node width)
  (list 'sbits-type width))

;; ===================================================================
;; Validators
;; ===================================================================

;; (sbits-type-node-valid? x) — #t if x is a well-formed sbits-type node.
;; Checks tag, field count, and field types.
(define (sbits-type-node-valid? x)
  (and (pair? x)
       (eq? (car x) 'sbits-type)
       (= (length x) 2)
       (or (number? (cadr x))    ;; WIDTH is a number
           (pair? (cadr x)))))   ;; or an expression sexp

;; ===================================================================
;; Checked accessors (type-dispatching)
;; ===================================================================

;; These check that the node is of the expected type before accessing.
;; Return the field value, or call error if the node is wrong type.

(define (sbits-type-node-width node)
  (if (not (sbits-type-node? node))
      (error "sbits-type-node-width: not a sbits-type" node)
      (cadr node)))
