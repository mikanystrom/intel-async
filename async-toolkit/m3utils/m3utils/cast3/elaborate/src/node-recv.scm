;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-recv.scm — Receive statement nodes
;;
;; Node types defined here:
;;   recv         — receive from a channel port into a variable
;;   recv-discard — receive from a channel port, discarding the value
;;
;; Layout:
;;   (recv PORT VAR)
;;     PORT — sexp: expression for the channel port (e.g., (id Name))
;;     VAR  — sexp: expression for the target variable (e.g., (id Name))
;;
;;   (recv-discard PORT)
;;     PORT — sexp: expression for the channel port (e.g., (id Name))
;;
;; Invariants:
;;   - PORT is an expression sexp (pair), not a bare symbol
;;   - VAR is an expression sexp (pair), not a bare symbol
;;   - recv-discard has no VAR field; the value is discarded
;;
;; Note: The interpreter creates runtime records also tagged 'recv
;; (e.g., (recv port-name) for blocked actions, (recv port-name val)
;; for trace entries). Those are NOT AST nodes and should not use
;; these accessors.
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicates
;; ===================================================================

(define (recv? x)
  (and (pair? x) (eq? (car x) 'recv)))

(define (recv-discard? x)
  (and (pair? x) (eq? (car x) 'recv-discard)))

;; ===================================================================
;; Constructors
;; ===================================================================

(define (make-recv port var)
  (list 'recv port var))

(define (make-recv-discard port)
  (list 'recv-discard port))

;; ===================================================================
;; Validators
;; ===================================================================

;; (recv-valid? x) — #t if x is a well-formed recv node.
;; Checks tag, field count, and field types.
(define (recv-valid? x)
  (and (pair? x)
       (eq? (car x) 'recv)
       (= (length x) 3)
       (pair? (cadr x))       ;; PORT must be an expression sexp
       (pair? (caddr x))))    ;; VAR must be an expression sexp

;; (recv-discard-valid? x) — #t if x is a well-formed recv-discard node.
(define (recv-discard-valid? x)
  (and (pair? x)
       (eq? (car x) 'recv-discard)
       (= (length x) 2)
       (pair? (cadr x))))     ;; PORT must be an expression sexp

;; ===================================================================
;; Checked accessors (type-dispatching)
;; ===================================================================

;; These check that the node is of the expected type before accessing.
;; Return the field value, or call error if the node is wrong type.

(define (recv-port node)
  (if (not (recv? node))
      (error "recv-port: not a recv" node)
      (cadr node)))

(define (recv-var node)
  (if (not (recv? node))
      (error "recv-var: not a recv" node)
      (caddr node)))

(define (recv-discard-port node)
  (if (not (recv-discard? node))
      (error "recv-discard-port: not a recv-discard" node)
      (cadr node)))
