;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-qualified-type.scm — Qualified type reference node
;;
;; Node types defined here:
;;   qualified-type — reference to a type in another interface: Intf.Name
;;
;; Layout:
;;   (qualified-type INTF NAME)
;;     INTF — string: the interface/module name (e.g., "MIPSTypes")
;;     NAME — string: the type name within that interface (e.g., "instr")
;;
;; Invariants:
;;   - INTF is always a string (from parser)
;;   - NAME is always a string (from parser)
;;   - This is a pre-resolution node; after resolution it should
;;     be replaced by the concrete type it refers to
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicates
;; ===================================================================

(define (qualified-type? x)
  (and (pair? x) (eq? (car x) 'qualified-type)))

;; ===================================================================
;; Constructors
;; ===================================================================

(define (make-qualified-type intf name)
  (list 'qualified-type intf name))

;; ===================================================================
;; Validators
;; ===================================================================

;; (qualified-type-valid? x) — #t if x is a well-formed qualified-type node.
;; Checks tag, field count, and field types.
(define (qualified-type-valid? x)
  (and (pair? x)
       (eq? (car x) 'qualified-type)
       (= (length x) 3)
       (string? (cadr x))       ;; INTF must be string
       (string? (caddr x))))    ;; NAME must be string

;; ===================================================================
;; Checked accessors (type-dispatching)
;; ===================================================================

;; These check that the node is of the expected type before accessing.
;; Return the field value, or call error if the node is wrong type.

(define (qualified-type-intf node)
  (if (not (qualified-type? node))
      (error "qualified-type-intf: not a qualified-type" node)
      (cadr node)))

(define (qualified-type-name node)
  (if (not (qualified-type? node))
      (error "qualified-type-name: not a qualified-type" node)
      (caddr node)))
