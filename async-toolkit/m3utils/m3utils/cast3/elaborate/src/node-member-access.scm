;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-member-access.scm — Member (dot) access nodes
;;
;; Node type defined here:
;;   member-access — field access on a record, module, or enum (x.field)
;;
;; Layout:
;;   (member-access BASE FIELD)
;;     BASE  — sexp: the base expression being accessed
;;     FIELD — symbol: the field/member name
;;
;; Invariants:
;;   - BASE is an expression sexp (e.g., (id x), (array-access ...))
;;   - FIELD is a symbol (the parser emits bare symbols; legacy
;;     field-access nodes use strings, but member-access uses symbols)
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicate
;; ===================================================================

(define (member-access? x)
  (and (pair? x) (eq? (car x) 'member-access)))

;; ===================================================================
;; Constructor
;; ===================================================================

(define (make-member-access base field)
  (list 'member-access base field))

;; ===================================================================
;; Validator
;; ===================================================================

;; (member-access-valid? x) — #t if x is a well-formed member-access node.
;; Checks tag, field count, and field types.
(define (member-access-valid? x)
  (and (pair? x)
       (eq? (car x) 'member-access)
       (= (length x) 3)
       (pair? (cadr x))        ;; BASE must be a non-empty sexp
       (symbol? (caddr x))))   ;; FIELD must be a symbol

;; ===================================================================
;; Checked accessors
;; ===================================================================

(define (member-access-base node)
  (if (not (member-access? node))
      (error "member-access-base: not a member-access" node)
      (cadr node)))

(define (member-access-field node)
  (if (not (member-access? node))
      (error "member-access-field: not a member-access" node)
      (caddr node)))
