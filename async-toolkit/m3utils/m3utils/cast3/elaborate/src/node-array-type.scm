;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-array-type.scm — Array type nodes
;;
;; Node types defined here:
;;   array-type      — fixed-size array with explicit bounds
;;   open-array-type — unbounded array (no bounds)
;;
;; Layout:
;;   (array-type LO HI ELEM-TYPE)
;;     LO        — integer: lower bound (Scheme number)
;;     HI        — integer: upper bound (Scheme number)
;;     ELEM-TYPE — sexp: the element type expression
;;
;;   (open-array-type ELEM-TYPE)
;;     ELEM-TYPE — sexp: the element type expression
;;
;; NOTE: A second format exists in the codebase where array-type
;; carries an index type instead of separate bounds:
;;   (array-type INDEX-TYPE ELEM-TYPE)
;;     INDEX-TYPE — (subrange-type LO HI)
;; The canonical format per sexp-schema.md is the 3-field form
;; documented above.  The format-adaptive accessors in types.scm
;; (array-lo, array-hi, array-elem-type) handle both formats.
;;
;; Invariants:
;;   - LO and HI are integers (Scheme numbers)
;;   - ELEM-TYPE is a type sexp (always a pair)
;;   - open-array-type is used only for procedure parameters
;;     and ghost variables
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicates
;; ===================================================================

(define (array-type? x)
  (and (pair? x) (eq? (car x) 'array-type)))

(define (open-array-type? x)
  (and (pair? x) (eq? (car x) 'open-array-type)))

;; ===================================================================
;; Constructors
;; ===================================================================

(define (make-array-type lo hi elem-type)
  (list 'array-type lo hi elem-type))

(define (make-open-array-type elem-type)
  (list 'open-array-type elem-type))

;; ===================================================================
;; Validators
;; ===================================================================

;; (array-type-valid? x) — #t if x is a well-formed array-type node
;; in the canonical 3-field format.
;; Checks tag, field count, and field types.
(define (array-type-valid? x)
  (and (pair? x)
       (eq? (car x) 'array-type)
       (= (length x) 4)
       (number? (cadr x))         ;; LO must be integer
       (number? (caddr x))        ;; HI must be integer
       (pair? (cadddr x))))       ;; ELEM-TYPE must be a type sexp

;; (open-array-type-valid? x) — #t if x is a well-formed open-array-type.
(define (open-array-type-valid? x)
  (and (pair? x)
       (eq? (car x) 'open-array-type)
       (= (length x) 2)
       (pair? (cadr x))))         ;; ELEM-TYPE must be a type sexp

;; ===================================================================
;; Checked accessors — array-type (canonical 3-field format)
;; ===================================================================

;; These check that the node is of the expected type before accessing.
;; Return the field value, or call error if the node is wrong type.

(define (array-type-lo node)
  (if (not (array-type? node))
      (error "array-type-lo: not an array-type" node)
      (cadr node)))

(define (array-type-hi node)
  (if (not (array-type? node))
      (error "array-type-hi: not an array-type" node)
      (caddr node)))

(define (array-type-elem node)
  (if (not (array-type? node))
      (error "array-type-elem: not an array-type" node)
      (cadddr node)))

;; ===================================================================
;; Checked accessors — open-array-type
;; ===================================================================

(define (open-array-type-elem node)
  (if (not (open-array-type? node))
      (error "open-array-type-elem: not an open-array-type" node)
      (cadr node)))
