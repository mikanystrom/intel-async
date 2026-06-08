;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-array-access.scm — Array element access nodes
;;
;; Node types defined here:
;;   array-access — array element access (subscript)
;;
;; Layout:
;;   (array-access BASE INDEX)
;;     BASE  — sexp: the array expression being indexed
;;     INDEX — sexp: the index expression
;;
;; Invariants:
;;   - BASE is a resolved expression (pair, symbol, or string)
;;   - INDEX is a resolved expression (pair, number, or symbol)
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicate
;; ===================================================================

(define (array-access? x)
  (and (pair? x) (eq? (car x) 'array-access)))

;; ===================================================================
;; Constructor
;; ===================================================================

(define (make-array-access base index)
  (list 'array-access base index))

;; ===================================================================
;; Validator
;; ===================================================================

;; (array-access-valid? x) — #t if x is a well-formed array-access node.
;; Checks tag, field count, and field types.
(define (array-access-valid? x)
  (and (pair? x)
       (eq? (car x) 'array-access)
       (= (length x) 3)
       (or (pair? (cadr x))          ;; BASE is a sexp
           (symbol? (cadr x))        ;; or a symbol (e.g., bare id)
           (string? (cadr x)))       ;; or a string
       (or (pair? (caddr x))         ;; INDEX is a sexp
           (number? (caddr x))       ;; or a literal number
           (symbol? (caddr x)))))    ;; or a symbol

;; ===================================================================
;; Checked accessors (type-dispatching)
;; ===================================================================

;; These check that the node is of the expected type before accessing.
;; Return the field value, or call error if the node is wrong type.

;; Named chp-array-access-base to avoid colliding with cspc's
;; recursive array-access-base in csp/src/expr.scm.
(define (chp-array-access-base node)
  (if (not (array-access? node))
      (error "chp-array-access-base: not an array-access" node)
      (cadr node)))

(define (array-access-index node)
  (if (not (array-access? node))
      (error "array-access-index: not an array-access" node)
      (caddr node)))
