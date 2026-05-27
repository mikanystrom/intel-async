;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-loop.scm — Loop node (CHP repetition)
;;
;; Node type defined here:
;;   loop — infinite repetition: *[ S ] repeats body forever
;;
;; Layout:
;;   (loop STMT ...)
;;     STMT ... — zero or more body statement s-expressions
;;
;; Invariants:
;;   - Body is a (possibly empty) list of statement s-expressions
;;   - Each STMT is a pair (s-expression)
;;
;; Notes:
;;   - This is a pre-elaboration form produced by the parser
;;   - cast3-to-csp.scm converts (loop stmt ...) to (do (guard body) ...)
;;     by wrapping each body stmt with a #t guard
;;   - Consumers typically group loop with do/nondet-do via memq
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicate
;; ===================================================================

(define (chp-loop? x)
  (and (pair? x) (eq? (car x) 'loop)))

;; ===================================================================
;; Constructor
;; ===================================================================

(define (make-loop . stmts)
  (cons 'loop stmts))

;; ===================================================================
;; Validator
;; ===================================================================

;; (loop-valid? x) — #t if x is a well-formed loop node.
;; Checks tag and that every body element is a pair (s-expression).
(define (loop-valid? x)
  (and (pair? x)
       (eq? (car x) 'loop)
       (let check ((rest (cdr x)))
         (cond ((null? rest) #t)
               ((not (pair? (car rest))) #f)
               (else (check (cdr rest)))))))

;; ===================================================================
;; Checked accessors
;; ===================================================================

;; (loop-body-stmts node) — returns the full list of body statements.
(define (loop-body-stmts node)
  (if (not (chp-loop? node))
      (error "loop-body-stmts: not a loop" node)
      (cdr node)))
