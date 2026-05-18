;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-print.scm — Print statement node
;;
;; Node types defined here:
;;   print — print statement
;;
;; Layout:
;;   (print EXPR)
;;     EXPR — sexp: the expression to print (string, int, etc.)
;;
;; Invariants:
;;   - EXPR is a resolved expression (pair, number, string, or boolean)
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicate
;; ===================================================================

(define (print? x)
  (and (pair? x) (eq? (car x) 'print)))

;; ===================================================================
;; Constructor
;; ===================================================================

(define (make-print expr)
  (list 'print expr))

;; ===================================================================
;; Validator
;; ===================================================================

;; (print-valid? x) — #t if x is a well-formed print node.
;; Checks tag, field count, and field type.
(define (print-valid? x)
  (and (pair? x)
       (eq? (car x) 'print)
       (= (length x) 2)
       (or (pair? (cadr x))       ;; EXPR is a sexp
           (number? (cadr x))     ;; or a literal number
           (string? (cadr x))     ;; or a literal string
           (boolean? (cadr x))))) ;; or a literal boolean

;; ===================================================================
;; Checked accessor
;; ===================================================================

(define (print-expr node)
  (if (not (print? node))
      (error "print-expr: not a print" node)
      (cadr node)))
