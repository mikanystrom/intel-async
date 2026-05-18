;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-named-type.scm — Named type reference nodes
;;
;; Node types defined here:
;;   named-type — symbolic reference to a type defined elsewhere
;;
;; Layout:
;;   (named-type NAME)
;;     NAME — string: the type name to look up (e.g., "state", "header", "W")
;;
;; Invariants:
;;   - NAME is always a string
;;   - Resolution replaces named-type with the concrete type definition
;;     from the environment
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicates
;; ===================================================================

(define (named-type? x)
  (and (pair? x) (eq? (car x) 'named-type)))

;; ===================================================================
;; Constructors
;; ===================================================================

(define (make-named-type name)
  (list 'named-type name))

;; ===================================================================
;; Validators
;; ===================================================================

;; (named-type-valid? x) — #t if x is a well-formed named-type node.
;; Checks tag, field count, and field types.
(define (named-type-valid? x)
  (and (pair? x)
       (eq? (car x) 'named-type)
       (= (length x) 2)
       (string? (cadr x))))    ;; NAME must be a string

;; ===================================================================
;; Checked accessors
;; ===================================================================

;; (named-type-name node) — returns the type name string.
;; Checks that node is a named-type first.
(define (named-type-name node)
  (if (not (named-type? node))
      (error "named-type-name: not a named-type" node)
      (cadr node)))
