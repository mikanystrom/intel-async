;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-sel.scm — Selection (guarded command) nodes
;;
;; Node types defined here:
;;   sel        — nondeterministic selection
;;   nondet-if  — nondeterministic selection (FCSP name)
;;   ndet-sel   — nondeterministic selection (variant spelling)
;;   det-sel    — deterministic selection (mutually exclusive guards)
;;   if         — deterministic selection (FCSP name)
;;   simple-if  — single-arm conditional: #[ g -> S ]
;;
;; Layout (all variants share the same structure):
;;   (TAG GUARD1 GUARD2 ... GUARDn)
;;
;;   Each GUARD is a bare pair (EXPR BODY1 BODY2 ...) where:
;;     (car guard) = guard expression sexp
;;     (cdr guard) = list of body statement sexps
;;
;;   Special guard form: (else BODY1 BODY2 ...) for the else branch.
;;
;; Variadic: tag + N guard clauses. Guards are bare pairs, NOT
;; tagged nodes.
;;
;; Invariants:
;;   - Every child after the tag is a guard (a pair)
;;   - Each guard's car is an expression sexp (or the symbol 'else)
;;   - Each guard's cdr is a non-empty list of body statement sexps
;;
;; Variant semantics:
;;   Nondeterministic: sel, nondet-if, ndet-sel
;;   Deterministic:    det-sel, if
;;   Single-arm:       simple-if (typically one guard)
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicates
;; ===================================================================

(define (sel? x)
  (and (pair? x) (eq? (car x) 'sel)))

(define (nondet-if? x)
  (and (pair? x) (eq? (car x) 'nondet-if)))

(define (ndet-sel? x)
  (and (pair? x) (eq? (car x) 'ndet-sel)))

(define (det-sel? x)
  (and (pair? x) (eq? (car x) 'det-sel)))

(define (if? x)
  (and (pair? x) (eq? (car x) 'if)))

(define (simple-if? x)
  (and (pair? x) (eq? (car x) 'simple-if)))

;; Compound predicates for the two families
(define (nondeterministic-sel? x)
  (and (pair? x) (memq (car x) '(sel nondet-if ndet-sel))))

(define (deterministic-sel? x)
  (and (pair? x) (memq (car x) '(det-sel if))))

(define (any-sel? x)
  (and (pair? x) (memq (car x) '(sel nondet-if ndet-sel det-sel if simple-if))))

;; ===================================================================
;; Guard accessors (bare-pair format)
;; ===================================================================

(define (guard-expr g) (car g))
(define (guard-body g) (cdr g))

;; ===================================================================
;; Constructors
;; ===================================================================

(define (make-sel guards)
  `(sel ,@guards))

(define (make-nondet-if guards)
  `(nondet-if ,@guards))

(define (make-ndet-sel guards)
  `(ndet-sel ,@guards))

(define (make-det-sel guards)
  `(det-sel ,@guards))

(define (make-if guards)
  `(if ,@guards))

(define (make-simple-if guards)
  `(simple-if ,@guards))

;; ===================================================================
;; Validators
;; ===================================================================

;; (guard-valid? g) — #t if g is a well-formed guard pair.
(define (guard-valid? g)
  (and (pair? g)                         ;; must be a pair
       (or (pair? (car g))               ;; expr is a sexp
           (symbol? (car g)))            ;; or a symbol (e.g., 'else)
       (pair? (cdr g))))                 ;; body is non-empty

;; (sel-family-valid? x) — #t if x is a well-formed selection node
;; of any variant. Checks tag, and that all children are valid guards.
(define (sel-family-valid? x)
  (and (pair? x)
       (memq (car x) '(sel nondet-if ndet-sel det-sel if simple-if))
       (pair? (cdr x))                   ;; at least one guard
       (let loop ((guards (cdr x)))
         (cond ((null? guards) #t)
               ((not (guard-valid? (car guards))) #f)
               (else (loop (cdr guards)))))))

(define (sel-valid? x)
  (and (sel? x) (sel-family-valid? x)))

(define (nondet-if-valid? x)
  (and (nondet-if? x) (sel-family-valid? x)))

(define (ndet-sel-valid? x)
  (and (ndet-sel? x) (sel-family-valid? x)))

(define (det-sel-valid? x)
  (and (det-sel? x) (sel-family-valid? x)))

(define (if-valid? x)
  (and (if? x) (sel-family-valid? x)))

(define (simple-if-valid? x)
  (and (simple-if? x) (sel-family-valid? x)))

;; ===================================================================
;; Checked accessors
;; ===================================================================

(define (sel-guards node)
  (if (not (any-sel? node))
      (error "sel-guards: not a selection node" node)
      (cdr node)))
