;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-call-qualified.scm — Qualified procedure call nodes
;;
;; Node types defined here:
;;   call-qualified — qualified call: Intf.proc(args)
;;
;; Layout:
;;   (call-qualified MODULE PROC ARG ...)
;;     MODULE — string: interface/module name (e.g., "MipsTypes")
;;     PROC   — string: procedure/function name (e.g., "decode")
;;     ARG    — sexp...: argument expressions (zero or more)
;;
;; Invariants:
;;   - MODULE is always a string (from the parser)
;;   - PROC is always a string (from the parser)
;;   - ARGs are expression sexps (variable length, zero or more)
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicate
;; ===================================================================

(define (call-qualified? x)
  (and (pair? x) (eq? (car x) 'call-qualified)))

;; ===================================================================
;; Constructor
;; ===================================================================

(define (make-call-qualified module proc . args)
  (cons 'call-qualified (cons module (cons proc args))))

;; ===================================================================
;; Validator
;; ===================================================================

;; (call-qualified-valid? x) — #t if x is a well-formed call-qualified node.
;; Checks tag, minimum field count, and field types.
(define (call-qualified-valid? x)
  (and (pair? x)
       (eq? (car x) 'call-qualified)
       (>= (length x) 3)            ;; at least tag + MODULE + PROC
       (string? (cadr x))           ;; MODULE must be string
       (string? (caddr x))))        ;; PROC must be string

;; ===================================================================
;; Checked accessors
;; ===================================================================

(define (call-qualified-module node)
  (if (not (call-qualified? node))
      (error "call-qualified-module: not a call-qualified" node)
      (cadr node)))

(define (call-qualified-proc node)
  (if (not (call-qualified? node))
      (error "call-qualified-proc: not a call-qualified" node)
      (caddr node)))

(define (call-qualified-args node)
  (if (not (call-qualified? node))
      (error "call-qualified-args: not a call-qualified" node)
      (cdddr node)))
