;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-ghost-var-decl.scm — Ghost variable declaration nodes
;;
;; Node types defined here:
;;   ghost-var-decl      — ghost variable (no initializer)
;;   ghost-var-decl-init  — ghost variable with initializer
;;
;; Layout:
;;   (ghost-var-decl NAME TYPE)
;;     NAME — symbol: the variable name
;;     TYPE — type expression
;;
;;   (ghost-var-decl-init NAME TYPE INIT)
;;     NAME — symbol: the variable name
;;     TYPE — type expression
;;     INIT — initializer expression
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicates
;; ===================================================================

(define (ghost-var-decl? x)
  (and (pair? x) (eq? (car x) 'ghost-var-decl)))

(define (ghost-var-decl-init? x)
  (and (pair? x) (eq? (car x) 'ghost-var-decl-init)))

;; ===================================================================
;; Constructors
;; ===================================================================

(define (make-ghost-var-decl name type)
  (list 'ghost-var-decl name type))

(define (make-ghost-var-decl-init name type init)
  (list 'ghost-var-decl-init name type init))

;; ===================================================================
;; Validators
;; ===================================================================

(define (ghost-var-decl-valid? x)
  (and (pair? x)
       (eq? (car x) 'ghost-var-decl)
       (= (length x) 3)))

(define (ghost-var-decl-init-valid? x)
  (and (pair? x)
       (eq? (car x) 'ghost-var-decl-init)
       (= (length x) 4)))

;; ===================================================================
;; Checked accessors — ghost-var-decl
;; ===================================================================

(define (ghost-var-decl-name node)
  (if (not (or (ghost-var-decl? node) (ghost-var-decl-init? node)))
      (error "ghost-var-decl-name: not a ghost-var-decl" node)
      (cadr node)))

(define (ghost-var-decl-type node)
  (if (not (or (ghost-var-decl? node) (ghost-var-decl-init? node)))
      (error "ghost-var-decl-type: not a ghost-var-decl" node)
      (caddr node)))

;; ===================================================================
;; Checked accessors — ghost-var-decl-init only
;; ===================================================================

(define (ghost-var-decl-init-expr node)
  (if (not (ghost-var-decl-init? node))
      (error "ghost-var-decl-init-expr: not a ghost-var-decl-init" node)
      (cadddr node)))
