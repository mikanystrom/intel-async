;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-set-type.scm — Set type node
;;
;; Node types defined here:
;;   set-type — set type over an enumeration base type
;;
;; Layout:
;;   (set-type BASE-TYPE)
;;     BASE-TYPE — sexp: the element type of the set (typically an enum type)
;;
;; Invariants:
;;   - BASE-TYPE is a type sexp (a non-empty list)
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicates
;; ===================================================================

(define (set-type? x)
  (and (pair? x) (eq? (car x) 'set-type)))

;; ===================================================================
;; Constructors
;; ===================================================================

(define (make-set-type base-type)
  (list 'set-type base-type))

;; ===================================================================
;; Validators
;; ===================================================================

;; (set-type-valid? x) — #t if x is a well-formed set-type node.
;; Checks tag, field count, and field types.
(define (set-type-valid? x)
  (and (pair? x)
       (eq? (car x) 'set-type)
       (= (length x) 2)
       (pair? (cadr x))))       ;; BASE-TYPE must be a non-empty sexp

;; ===================================================================
;; Checked accessors (type-dispatching)
;; ===================================================================

;; These check that the node is of the expected type before accessing.
;; Return the field value, or call error if the node is wrong type.

(define (set-type-base-type node)
  (if (not (set-type? node))
      (error "set-type-base-type: not a set-type" node)
      (cadr node)))
