;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-func-def.scm — Function/procedure definition nodes
;;
;; Node types defined here:
;;   func-def      — function or procedure definition
;;   func-external — external (FFI) function declaration (no body)
;;
;; Layout:
;;   (func-def NAME FORMALS RET-TYPE BODY)
;;     NAME     — string or symbol: the function's identifier
;;     FORMALS  — list: (formals FORMAL ...) parameter list
;;     RET-TYPE — sexp: return type expression (or (void-type) for procedures)
;;     BODY     — sexp: body expression/statement
;;
;;   (func-external NAME FORMALS RET-TYPE)
;;     NAME     — string or symbol: the function's identifier
;;     FORMALS  — list: (formals FORMAL ...) parameter list
;;     RET-TYPE — sexp: return type expression
;;
;; Invariants:
;;   - NAME is a string (from parser) or symbol (from sexp-name)
;;   - FORMALS is a list headed by 'formals
;;   - RET-TYPE is a resolved type sexp (e.g., (integer ...), (void-type))
;;   - BODY is a resolved expression/statement sexp
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicates
;; ===================================================================

(define (func-def? x)
  (and (pair? x) (eq? (car x) 'func-def)))

(define (func-external? x)
  (and (pair? x) (eq? (car x) 'func-external)))

;; ===================================================================
;; Constructors
;; ===================================================================

(define (make-func-def name formals ret-type body)
  (list 'func-def name formals ret-type body))

(define (make-func-external name formals ret-type)
  (list 'func-external name formals ret-type))

;; ===================================================================
;; Validators
;; ===================================================================

;; (func-def-valid? x) — #t if x is a well-formed func-def node.
;; Checks tag, field count, and field types.
(define (func-def-valid? x)
  (and (pair? x)
       (eq? (car x) 'func-def)
       (= (length x) 5)
       (or (string? (cadr x))        ;; NAME is string
           (symbol? (cadr x)))       ;; or symbol
       (and (pair? (caddr x))        ;; FORMALS is a list
            (eq? (car (caddr x)) 'formals))  ;; headed by 'formals
       (pair? (cadddr x))            ;; RET-TYPE is a non-empty sexp
       (pair? (car (cddddr x)))))    ;; BODY is a non-empty sexp

;; (func-external-valid? x) — #t if x is a well-formed func-external.
(define (func-external-valid? x)
  (and (pair? x)
       (eq? (car x) 'func-external)
       (= (length x) 4)
       (or (string? (cadr x))        ;; NAME is string
           (symbol? (cadr x)))       ;; or symbol
       (and (pair? (caddr x))        ;; FORMALS is a list
            (eq? (car (caddr x)) 'formals))  ;; headed by 'formals
       (pair? (cadddr x))))          ;; RET-TYPE is a non-empty sexp

;; ===================================================================
;; Checked accessors — func-def
;; ===================================================================

;; All procedure-like nodes share the same layout:
;;   (TAG NAME FORMALS RET-TYPE BODY)
;; The accessors accept func-def, func-external, chp-proc-def,
;; and chp-task-def — they're structurally identical.
(define (proc-like? node)
  (and (pair? node)
       (memq (car node) '(func-def func-external chp-proc-def chp-task-def
                          task-def proc-def))))

(define (func-def-name node)
  (if (not (proc-like? node))
      (error "func-def-name: not a procedure-like node" node)
      (cadr node)))

(define (func-def-formals node)
  (if (not (proc-like? node))
      (error "func-def-formals: not a procedure-like node" node)
      (caddr node)))

(define (func-def-ret-type node)
  (if (not (proc-like? node))
      (error "func-def-ret-type: not a func-def" node)
      (cadddr node)))

(define (func-def-body node)
  (if (not (proc-like? node))
      (error "func-def-body: not a func-def" node)
      (car (cddddr node))))

;; ===================================================================
;; Checked accessors — func-external
;; ===================================================================

(define (func-external-name node)
  (if (not (func-external? node))
      (error "func-external-name: not a func-external" node)
      (cadr node)))

(define (func-external-formals node)
  (if (not (func-external? node))
      (error "func-external-formals: not a func-external" node)
      (caddr node)))

(define (func-external-ret-type node)
  (if (not (func-external? node))
      (error "func-external-ret-type: not a func-external" node)
      (cadddr node)))
