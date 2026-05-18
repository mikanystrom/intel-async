;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-chan-decl.scm — Channel declaration nodes
;;
;; Node types defined here:
;;   chan-decl — channel declaration with optional slack clause
;;
;; Layout:
;;   (chan-decl NAME TYPE)
;;     NAME  — string or symbol: the channel's identifier
;;     TYPE  — sexp: the channel type (typically (channel-type DATA-TYPE))
;;
;;   (chan-decl NAME TYPE (slack EXPR))
;;     NAME  — string or symbol: the channel's identifier
;;     TYPE  — sexp: the channel type
;;     SLACK — sexp: (slack EXPR) clause specifying buffer depth
;;
;; Invariants:
;;   - NAME is a string or symbol
;;   - TYPE is a resolved type sexp (not a raw parser node)
;;   - When present, the slack clause is (slack EXPR) where EXPR
;;     is a number or expression
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicate
;; ===================================================================

(define (chan-decl? x)
  (and (pair? x) (eq? (car x) 'chan-decl)))

;; ===================================================================
;; Constructor
;; ===================================================================

;; (make-chan-decl name type) — no slack
(define (make-chan-decl name type)
  (list 'chan-decl name type))

;; (make-chan-decl-slack name type slack-expr) — with slack clause
(define (make-chan-decl-slack name type slack-expr)
  (list 'chan-decl name type (list 'slack slack-expr)))

;; ===================================================================
;; Validator
;; ===================================================================

;; (chan-decl-valid? x) — #t if x is a well-formed chan-decl node.
;; Checks tag, field count, field types, and slack clause structure.
(define (chan-decl-valid? x)
  (and (pair? x)
       (eq? (car x) 'chan-decl)
       (or (= (length x) 3)       ;; without slack
           (= (length x) 4))      ;; with slack
       (or (string? (cadr x))     ;; NAME is string
           (symbol? (cadr x)))    ;; or symbol
       (pair? (caddr x))          ;; TYPE must be a non-empty sexp
       (or (= (length x) 3)       ;; no slack to check
           (and (pair? (cadddr x))           ;; slack clause is a list
                (eq? (car (cadddr x)) 'slack)))))  ;; tagged 'slack

;; ===================================================================
;; Checked accessors
;; ===================================================================

(define (chan-decl-name node)
  (if (not (chan-decl? node))
      (error "chan-decl-name: not a chan-decl" node)
      (cadr node)))

(define (chan-decl-type node)
  (if (not (chan-decl? node))
      (error "chan-decl-type: not a chan-decl" node)
      (caddr node)))

;; (chan-decl-rest node) — returns the slack clause list (may be empty).
;; Returns () if no slack, or ((slack EXPR)) if slack is present.
(define (chan-decl-rest node)
  (if (not (chan-decl? node))
      (error "chan-decl-rest: not a chan-decl" node)
      (cdddr node)))

;; (chan-decl-has-slack? node) — #t if the chan-decl has a slack clause.
(define (chan-decl-has-slack? node)
  (if (not (chan-decl? node))
      (error "chan-decl-has-slack?: not a chan-decl" node)
      (= (length node) 4)))

;; (chan-decl-slack node) — returns the slack expression, or error if none.
(define (chan-decl-slack node)
  (if (not (chan-decl? node))
      (error "chan-decl-slack: not a chan-decl" node)
      (if (< (length node) 4)
          (error "chan-decl-slack: no slack clause" node)
          (cadr (cadddr node)))))
