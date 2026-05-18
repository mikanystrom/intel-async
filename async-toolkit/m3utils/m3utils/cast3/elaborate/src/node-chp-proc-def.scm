;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-chp-proc-def.scm — CHP procedure and task definition nodes
;;
;; Node types defined here:
;;   chp-proc-def — CHP procedure definition (aborts on no true guard)
;;   chp-task-def — CHP task definition (blocks on no true guard)
;;
;; Layout:
;;   (chp-proc-def NAME FORMALS RET-TYPE BODY)
;;   (chp-task-def NAME FORMALS RET-TYPE BODY)
;;     NAME     — string: procedure/task name
;;     FORMALS  — sexp: (formals FORMAL1 ...) parameter list
;;     RET-TYPE — sexp: return type expression
;;     BODY     — sexp: CHP statement body
;;
;; Invariants:
;;   - NAME is always a string
;;   - FORMALS is a list beginning with 'formals
;;   - RET-TYPE is a type sexp (pair)
;;   - BODY is a statement sexp (pair)
;;   - chp-proc-def and chp-task-def are structurally identical;
;;     only the tag differs (proc aborts, task blocks)
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicates
;; ===================================================================

(define (chp-proc-def? x)
  (and (pair? x) (eq? (car x) 'chp-proc-def)))

(define (chp-task-def? x)
  (and (pair? x) (eq? (car x) 'chp-task-def)))

;; ===================================================================
;; Constructors
;; ===================================================================

(define (make-chp-proc-def name formals ret-type body)
  (list 'chp-proc-def name formals ret-type body))

(define (make-chp-task-def name formals ret-type body)
  (list 'chp-task-def name formals ret-type body))

;; ===================================================================
;; Validators
;; ===================================================================

;; (chp-proc-def-valid? x) — #t if x is a well-formed chp-proc-def.
;; Checks tag, field count, and field types.
(define (chp-proc-def-valid? x)
  (and (pair? x)
       (eq? (car x) 'chp-proc-def)
       (= (length x) 5)
       (string? (cadr x))            ;; NAME must be string
       (pair? (caddr x))             ;; FORMALS must be a list
       (eq? (car (caddr x)) 'formals) ;; FORMALS starts with 'formals
       (pair? (cadddr x))            ;; RET-TYPE must be a sexp
       (pair? (car (cddddr x)))))    ;; BODY must be a sexp

;; (chp-task-def-valid? x) — #t if x is a well-formed chp-task-def.
(define (chp-task-def-valid? x)
  (and (pair? x)
       (eq? (car x) 'chp-task-def)
       (= (length x) 5)
       (string? (cadr x))            ;; NAME must be string
       (pair? (caddr x))             ;; FORMALS must be a list
       (eq? (car (caddr x)) 'formals) ;; FORMALS starts with 'formals
       (pair? (cadddr x))            ;; RET-TYPE must be a sexp
       (pair? (car (cddddr x)))))    ;; BODY must be a sexp

;; ===================================================================
;; Checked accessors — chp-proc-def
;; ===================================================================

(define (chp-proc-def-name node)
  (if (not (chp-proc-def? node))
      (error "chp-proc-def-name: not a chp-proc-def" node)
      (cadr node)))

(define (chp-proc-def-formals node)
  (if (not (chp-proc-def? node))
      (error "chp-proc-def-formals: not a chp-proc-def" node)
      (caddr node)))

(define (chp-proc-def-ret-type node)
  (if (not (chp-proc-def? node))
      (error "chp-proc-def-ret-type: not a chp-proc-def" node)
      (cadddr node)))

(define (chp-proc-def-body node)
  (if (not (chp-proc-def? node))
      (error "chp-proc-def-body: not a chp-proc-def" node)
      (car (cddddr node))))

;; ===================================================================
;; Checked accessors — chp-task-def
;; ===================================================================

(define (chp-task-def-name node)
  (if (not (chp-task-def? node))
      (error "chp-task-def-name: not a chp-task-def" node)
      (cadr node)))

(define (chp-task-def-formals node)
  (if (not (chp-task-def? node))
      (error "chp-task-def-formals: not a chp-task-def" node)
      (caddr node)))

(define (chp-task-def-ret-type node)
  (if (not (chp-task-def? node))
      (error "chp-task-def-ret-type: not a chp-task-def" node)
      (cadddr node)))

(define (chp-task-def-body node)
  (if (not (chp-task-def? node))
      (error "chp-task-def-body: not a chp-task-def" node)
      (car (cddddr node))))
