;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-var-decl.scm — Variable declaration nodes
;;
;; Node types defined here:
;;   var-decl      — variable declaration without initializer
;;   var-decl-init — variable declaration with initializer
;;
;; Layout:
;;   (var-decl NAME TYPE)
;;     NAME — symbol: the variable's identifier
;;     TYPE — sexp: the resolved type expression
;;
;;   (var-decl-init NAME TYPE EXPR)
;;     NAME — symbol: the variable's identifier
;;     TYPE — sexp: the resolved type expression
;;     EXPR — sexp: the initializer expression
;;
;; Invariants:
;;   - NAME is always a symbol (never a string)
;;   - TYPE is a resolved type sexp (not a raw parser node)
;;   - EXPR (when present) is a resolved expression
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicates
;; ===================================================================

(define (var-decl? x)
  (and (pair? x) (eq? (car x) 'var-decl)))

(define (var-decl-init? x)
  (and (pair? x) (eq? (car x) 'var-decl-init)))

;; ===================================================================
;; Constructors
;; ===================================================================

(define (make-var-decl name type)
  (list 'var-decl name type))

(define (make-var-decl-init name type expr)
  (list 'var-decl-init name type expr))

;; ===================================================================
;; Validators
;; ===================================================================

;; (var-decl-valid? x) — #t if x is a well-formed var-decl node.
;; Checks tag, field count, and field types.
(define (var-decl-valid? x)
  (and (pair? x)
       (eq? (car x) 'var-decl)
       (= (length x) 3)
       (symbol? (cadr x))      ;; NAME must be symbol
       (pair? (caddr x))))     ;; TYPE must be a non-empty sexp

;; (var-decl-init-valid? x) — #t if x is a well-formed var-decl-init.
(define (var-decl-init-valid? x)
  (and (pair? x)
       (eq? (car x) 'var-decl-init)
       (= (length x) 4)
       (symbol? (cadr x))      ;; NAME must be symbol
       (pair? (caddr x))       ;; TYPE must be a non-empty sexp
       (or (pair? (cadddr x))  ;; EXPR is a sexp
           (number? (cadddr x)) ;; or a literal number
           (boolean? (cadddr x))))) ;; or a literal boolean

;; ===================================================================
;; Checked accessors (type-dispatching)
;; ===================================================================

;; These check that the node is of the expected type before accessing.
;; Return the field value, or call error if the node is wrong type.

(define (var-decl-name node)
  (if (not (var-decl? node))
      (error "var-decl-name: not a var-decl" node)
      (cadr node)))

(define (var-decl-type node)
  (if (not (var-decl? node))
      (error "var-decl-type: not a var-decl" node)
      (caddr node)))

(define (var-decl-init-name node)
  (if (not (var-decl-init? node))
      (error "var-decl-init-name: not a var-decl-init" node)
      (cadr node)))

(define (var-decl-init-type node)
  (if (not (var-decl-init? node))
      (error "var-decl-init-type: not a var-decl-init" node)
      (caddr node)))

(define (var-decl-init-expr node)
  (if (not (var-decl-init? node))
      (error "var-decl-init-expr: not a var-decl-init" node)
      (cadddr node)))
