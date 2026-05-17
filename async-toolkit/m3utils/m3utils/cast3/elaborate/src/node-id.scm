;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-id.scm — Identifier reference nodes
;;
;; Node types defined here:
;;   id — identifier reference (variable, type, procedure, port, constant)
;;
;; Layout:
;;   (id NAME)
;;     NAME — symbol: the identifier name
;;
;; Invariants:
;;   - NAME is always a symbol (never a string, post-#118)
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicates
;; ===================================================================

(define (id? x)
  (and (pair? x) (eq? (car x) 'id)))

;; ===================================================================
;; Constructors
;; ===================================================================

(define (make-id name)
  (list 'id name))

;; ===================================================================
;; Validators
;; ===================================================================

;; (id-valid? x) — #t if x is a well-formed id node.
;; Checks tag, field count, and field types.
(define (id-valid? x)
  (and (pair? x)
       (eq? (car x) 'id)
       (= (length x) 2)
       (symbol? (cadr x))))    ;; NAME must be symbol

;; ===================================================================
;; Checked accessors (type-dispatching)
;; ===================================================================

;; These check that the node is of the expected type before accessing.
;; Return the field value, or call error if the node is wrong type.

(define (id-name node)
  (if (not (id? node))
      (error "id-name: not an id" node)
      (cadr node)))
