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
;; Accessors
;; ===================================================================

(define (var-decl-name node) (cadr node))
(define (var-decl-type node) (caddr node))
(define (var-decl-init-expr node) (cadddr node))
