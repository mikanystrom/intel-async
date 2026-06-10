;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-do.scm — Do-loop nodes (CHP guarded repetition)
;;
;; Node types defined here:
;;   do        — deterministic guarded loop: *[ g -> S ]
;;   nondet-do — nondeterministic guarded loop: *[ g -> S : h -> T ]
;;
;; Layout:
;;   (do GUARD-PAIR ...)
;;   (nondet-do GUARD-PAIR ...)
;;     GUARD-PAIR — a bare pair (EXPR BODY ...) or (#t BODY)
;;
;; Invariants:
;;   - Guard list is a (possibly empty) list of guard pairs
;;   - Each guard pair is a list: (guard-expr body-stmts...)
;;
;; Notes:
;;   - These are post-elaboration forms; the parser emits (loop ...)
;;     which cast3-to-csp.scm converts to (do ...) or (nondet-do ...)
;;   - do exits when all guards are false
;;   - nondet-do has nondeterministic guard selection
;;   - Guard pairs are accessed via guard-expr / guard-body from
;;     node-sel.scm (same structure as selection guards)
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicates
;; ===================================================================

(define (chp-do? x)
  (and (pair? x) (eq? (car x) 'do)))

(define (chp-nondet-do? x)
  (and (pair? x) (eq? (car x) 'nondet-do)))

;; (chp-any-do? x) — #t if x is a do or nondet-do node.
(define (chp-any-do? x)
  (and (pair? x) (memq (car x) '(do nondet-do))))

;; ===================================================================
;; Constructors
;; ===================================================================

(define (make-do . guard-pairs)
  (cons 'do guard-pairs))

(define (make-nondet-do . guard-pairs)
  (cons 'nondet-do guard-pairs))

;; ===================================================================
;; Validators
;; ===================================================================

;; (do-valid? x) — #t if x is a well-formed do or nondet-do node.
;; Checks tag and that every child is a pair (guard pair).
(define (do-valid? x)
  (and (pair? x)
       (memq (car x) '(do nondet-do))
       (let check ((rest (cdr x)))
         (cond ((null? rest) #t)
               ((not (pair? (car rest))) #f)
               (else (check (cdr rest)))))))

;; ===================================================================
;; Checked accessors
;; ===================================================================

;; (do-guards node) — returns the list of guard pairs.
;; Each guard pair is (EXPR BODY ...) accessed via guard-expr/guard-body.
(define (do-guards node)
  (if (not (chp-any-do? node))
      (error "do-guards: not a do/nondet-do node" node)
      (cdr node)))
