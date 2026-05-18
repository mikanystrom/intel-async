;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-send.scm — Send statement node
;;
;; Node type defined here:
;;   send — channel send statement
;;
;; Layout:
;;   (send PORT-EXPR VAL-EXPR)
;;     PORT-EXPR — sexp: channel/port lvalue expression
;;     VAL-EXPR  — sexp: value expression to send
;;
;; Invariants:
;;   - PORT-EXPR is an expression sexp (pair), e.g., (id "R"),
;;     (array-access ...), (member-access ...)
;;   - VAL-EXPR is an expression sexp (pair or literal)
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicate
;; ===================================================================

(define (send? x)
  (and (pair? x) (eq? (car x) 'send)))

;; ===================================================================
;; Constructor
;; ===================================================================

(define (make-send port-expr val-expr)
  (list 'send port-expr val-expr))

;; ===================================================================
;; Validator
;; ===================================================================

;; (send-valid? x) — #t if x is a well-formed send node.
;; Checks tag, field count, and field types.
(define (send-valid? x)
  (and (pair? x)
       (eq? (car x) 'send)
       (= (length x) 3)
       (pair? (cadr x))         ;; PORT-EXPR must be an expression sexp
       (or (pair? (caddr x))    ;; VAL-EXPR is a sexp
           (number? (caddr x))  ;; or a literal number
           (boolean? (caddr x)) ;; or a literal boolean
           (symbol? (caddr x))))) ;; or a symbol (e.g., nondet)

;; ===================================================================
;; Checked accessors
;; ===================================================================

(define (send-port node)
  (if (not (send? node))
      (error "send-port: not a send" node)
      (cadr node)))

(define (send-val node)
  (if (not (send? node))
      (error "send-val: not a send" node)
      (caddr node)))
