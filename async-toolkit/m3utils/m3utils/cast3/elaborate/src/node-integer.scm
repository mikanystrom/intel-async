;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-integer.scm — Unified integer type nodes
;;
;; Node type defined here:
;;   integer — unified integer type (nat, int, bits, sbits after elaboration)
;;
;; Layout:
;;   (integer CONST? SIGNED? WIDTH INTERVAL)
;;     CONST?   — boolean: #t if this is a branded/const type
;;     SIGNED?  — boolean: #t for signed types (int, sbits)
;;     WIDTH    — number, list, or '(): bit width (empty = unbounded)
;;     INTERVAL — list: range constraints, e.g. (lo hi) or ()
;;
;; Invariants:
;;   - CONST? is a boolean
;;   - SIGNED? is a boolean
;;   - WIDTH is a number, a list, or '()
;;   - INTERVAL is a list (possibly empty)
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicate
;; ===================================================================

(define (integer-type? x)
  (and (pair? x) (eq? (car x) 'integer)))

;; ===================================================================
;; Constructor
;; ===================================================================

(define (make-integer const? signed? width interval)
  (list 'integer const? signed? width interval))

;; ===================================================================
;; Validator
;; ===================================================================

;; (integer-type-valid? x) — #t if x is a well-formed integer node.
;; Checks tag and field count.
(define (integer-type-valid? x)
  (and (pair? x)
       (eq? (car x) 'integer)
       (= (length x) 5)
       (boolean? (cadr x))       ;; CONST?
       (boolean? (caddr x))      ;; SIGNED?
       (list? (car (cddddr x))))) ;; INTERVAL is a list

;; ===================================================================
;; Checked accessors
;; ===================================================================

(define (integer-type-const? node)
  (if (not (integer-type? node))
      (error "integer-type-const?: not an integer" node)
      (cadr node)))

(define (integer-type-signed? node)
  (if (not (integer-type? node))
      (error "integer-type-signed?: not an integer" node)
      (caddr node)))

(define (integer-type-width node)
  (if (not (integer-type? node))
      (error "integer-type-width: not an integer" node)
      (cadddr node)))

(define (integer-type-interval node)
  (if (not (integer-type? node))
      (error "integer-type-interval: not an integer" node)
      (car (cddddr node))))
