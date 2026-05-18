;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-unpack.scm — Unpack expression node
;;
;; Node type defined here:
;;   unpack — unpack a bits value into a record type
;;
;; Layout:
;;   (unpack EXPR TYPE)
;;     EXPR — sexp: the bits value to unpack
;;     TYPE — sexp: the target record type expression
;;
;; Invariants:
;;   - EXPR is an expression sexp (pair, symbol, or literal)
;;   - TYPE is a type expression sexp (always a pair)
;;
;; The parser always emits the 2-arg form (unpack expr type).
;; The schema documents a 1-arg form (unpack expr) but that
;; is not produced by the parser.
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicate
;; ===================================================================

(define (unpack? x)
  (and (pair? x) (eq? (car x) 'unpack)))

;; ===================================================================
;; Constructor
;; ===================================================================

(define (make-unpack expr type)
  (list 'unpack expr type))

;; ===================================================================
;; Validator
;; ===================================================================

;; (unpack-valid? x) — #t if x is a well-formed unpack node.
;; Checks tag, field count, and field types.
(define (unpack-valid? x)
  (and (pair? x)
       (eq? (car x) 'unpack)
       (= (length x) 3)
       (or (pair? (cadr x))       ;; EXPR is a sexp
           (symbol? (cadr x))     ;; or a variable name
           (number? (cadr x)))    ;; or a literal
       (pair? (caddr x))))        ;; TYPE must be a non-empty sexp

;; ===================================================================
;; Checked accessors
;; ===================================================================

(define (unpack-expr node)
  (if (not (unpack? node))
      (error "unpack-expr: not an unpack" node)
      (cadr node)))

(define (unpack-type node)
  (if (not (unpack? node))
      (error "unpack-type: not an unpack" node)
      (caddr node)))
