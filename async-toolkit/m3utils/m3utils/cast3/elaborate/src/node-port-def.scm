;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-port-def.scm — Port declaration nodes
;;
;; Node types defined here:
;;   port — port declaration (CHP-3 AST)
;;
;; Layout:
;;   (port NAME DIRECTION TYPE-EXPR)
;;     NAME      — string: the port's identifier (quoted string from parser)
;;     DIRECTION — symbol: `-` (in), `+` (out), `+-` (inout)
;;     TYPE-EXPR — sexp: type expression (channel type, nat-type, etc.)
;;
;; Invariants:
;;   - NAME is always a string (not a symbol)
;;   - DIRECTION is one of the symbols: -, +, +-
;;   - TYPE-EXPR is a type sexp (pair)
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicates
;; ===================================================================

(define (port-def? x)
  (and (pair? x) (eq? (car x) 'port)))

;; ===================================================================
;; Constructors
;; ===================================================================

(define (make-port-def name direction type-expr)
  (list 'port name direction type-expr))

;; ===================================================================
;; Validators
;; ===================================================================

;; (port-def-valid? x) — #t if x is a well-formed port node.
;; Checks tag, field count, and field types.
(define (port-def-valid? x)
  (and (pair? x)
       (eq? (car x) 'port)
       (= (length x) 4)
       (or (symbol? (cadr x))    ;; NAME must be symbol
           (string? (cadr x)))  ;; (or string for legacy)
       (memq (caddr x) '(- + +-))  ;; DIRECTION must be -, +, or +-
       (pair? (cadddr x))))     ;; TYPE-EXPR must be a non-empty sexp

;; ===================================================================
;; Checked accessors (type-dispatching)
;; ===================================================================

;; These check that the node is of the expected type before accessing.
;; Return the field value, or call error if the node is wrong type.

(define (port-def-name node)
  (if (not (port-def? node))
      (error "port-def-name: not a port" node)
      (cadr node)))

(define (port-def-direction node)
  (if (not (port-def? node))
      (error "port-def-direction: not a port" node)
      (caddr node)))

(define (port-def-type-expr node)
  (if (not (port-def? node))
      (error "port-def-type-expr: not a port" node)
      (cadddr node)))
