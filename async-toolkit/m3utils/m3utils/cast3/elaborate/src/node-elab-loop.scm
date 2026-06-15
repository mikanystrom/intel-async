;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-elab-loop.scm — Elaboration-time loop nodes
;;
;; Node types defined here:
;;   elab-loop — elaboration-time counted loop (structural or CHP)
;;
;; Layout:
;;   (elab-loop VAR RANGE BODY ...)
;;     VAR   — symbol or string: iteration variable name
;;     RANGE — range expression (range lo hi)
;;     BODY  — one or more body statements
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicates
;; ===================================================================

(define (elab-loop? x)
  (and (pair? x) (memq (car x) '(elab-loop sequential-loop))))

;; ===================================================================
;; Constructors
;; ===================================================================

(define (make-elab-loop var range . body)
  (cons 'elab-loop (cons var (cons range body))))

;; ===================================================================
;; Validators
;; ===================================================================

(define (elab-loop-valid? x)
  (and (pair? x)
       (eq? (car x) 'elab-loop)
       (>= (length x) 4)))

;; ===================================================================
;; Checked accessors
;; ===================================================================

(define (elab-loop-var node)
  (if (not (elab-loop? node))
      (error "elab-loop-var: not an elab-loop" node)
      (cadr node)))

(define (elab-loop-range node)
  (if (not (elab-loop? node))
      (error "elab-loop-range: not an elab-loop" node)
      (caddr node)))

(define (elab-loop-body node)
  (if (not (elab-loop? node))
      (error "elab-loop-body: not an elab-loop" node)
      (cadddr node)))
