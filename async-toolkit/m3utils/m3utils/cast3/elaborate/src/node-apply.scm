;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-apply.scm — Procedure/function call (apply) nodes
;;
;; Node type defined here:
;;   apply — procedure or function call
;;
;; Layout:
;;   (apply CALLEE ARG ...)
;;     CALLEE — sexp: callee expression, typically (id NAME) or
;;              (qualified "Intf" "func") for qualified calls
;;     ARG    — sexp...: zero or more argument expressions
;;
;; Invariants:
;;   - CALLEE is a pair (expression sexp) or string (legacy)
;;   - Each ARG is an expression sexp (pair, number, or boolean)
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicates
;; ===================================================================

(define (apply? x)
  (and (pair? x) (eq? (car x) 'apply)))

;; ===================================================================
;; Constructors
;; ===================================================================

(define (make-apply callee . args)
  (cons 'apply (cons callee args)))

;; ===================================================================
;; Validators
;; ===================================================================

;; (apply-valid? x) — #t if x is a well-formed apply node.
;; Checks tag, minimum field count, and field types.
(define (apply-valid? x)
  (and (pair? x)
       (eq? (car x) 'apply)
       (>= (length x) 2)              ;; at least tag + callee
       (let ((callee (cadr x)))
         (or (pair? callee)            ;; expression sexp
             (string? callee)))))      ;; legacy bare string

;; ===================================================================
;; Checked accessors
;; ===================================================================

;; These check that the node is of the expected type before accessing.
;; Return the field value, or call error if the node is wrong type.

(define (apply-callee node)
  (if (not (apply? node))
      (error "apply-callee: not an apply node" node)
      (cadr node)))

(define (apply-args node)
  (if (not (apply? node))
      (error "apply-args: not an apply node" node)
      (cddr node)))
