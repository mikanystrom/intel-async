;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-formal.scm — Formal parameter nodes
;;
;; Node types defined here:
;;   formal — a formal parameter of a procedure, task, or function
;;
;; Layout:
;;   (formal NAME DIRECTION TYPE)
;;   (formal NAME DIRECTION TYPE DEFAULT)
;;     NAME      — string or symbol: the parameter's identifier
;;     DIRECTION — symbol: one of - (input), + (output), +- (inout)
;;     TYPE      — sexp: resolved type expression
;;     DEFAULT   — sexp (optional): default value expression
;;                 (only valid on input formals, i.e., DIRECTION = -)
;;
;; Invariants:
;;   - NAME is a string or symbol
;;   - DIRECTION is one of the symbols: -  +  +-
;;   - TYPE is a pair (a resolved type sexp)
;;   - If DEFAULT is present, DIRECTION must be -
;;   - Length is 4 (no default) or 5 (with default)
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicates
;; ===================================================================

(define (formal? x)
  (and (pair? x) (eq? (car x) 'formal)))

;; ===================================================================
;; Constructors
;; ===================================================================

;; (make-formal name direction type) — formal without default.
(define (make-formal name direction type)
  (list 'formal name direction type))

;; (make-formal-with-default name direction type default) — formal
;; with a default value expression.
(define (make-formal-with-default name direction type default)
  (list 'formal name direction type default))

;; ===================================================================
;; Validators
;; ===================================================================

;; (formal-valid? x) — #t if x is a well-formed formal node.
;; Checks tag, field count, field types, and the default-only-on-input
;; invariant.
(define (formal-valid? x)
  (and (pair? x)
       (eq? (car x) 'formal)
       (let ((len (length x)))
         (or (= len 4) (= len 5)))
       (let ((name (cadr x))
             (dir  (caddr x))
             (ty   (cadddr x)))
         (and (or (string? name) (symbol? name))
              (memq dir '(- + +-))
              (pair? ty)
              ;; If default present, direction must be input
              (or (= (length x) 4)
                  (eq? dir '-))))))

;; ===================================================================
;; Checked accessors
;; ===================================================================

(define (formal-name node)
  (if (not (formal? node))
      (error "formal-name: not a formal" node)
      (cadr node)))

(define (formal-direction node)
  (if (not (formal? node))
      (error "formal-direction: not a formal" node)
      (caddr node)))

(define (formal-type node)
  (if (not (formal? node))
      (error "formal-type: not a formal" node)
      (cadddr node)))

;; (formal-has-default? node) — #t if this formal has a default value.
(define (formal-has-default? node)
  (if (not (formal? node))
      (error "formal-has-default?: not a formal" node)
      (= (length node) 5)))

;; (formal-default node) — returns the default value expression.
;; Error if no default is present.
(define (formal-default node)
  (if (not (formal? node))
      (error "formal-default: not a formal" node)
      (if (< (length node) 5)
          (error "formal-default: formal has no default" node)
          (car (cddddr node)))))
