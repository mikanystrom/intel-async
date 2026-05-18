;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-const-def.scm — Constant definition nodes
;;
;; Node types defined here:
;;   const-def — constant definition binding
;;
;; Layout:
;;   (const-def NAME VALUE)
;;     NAME  — symbol or string: the constant's identifier
;;     VALUE — number|boolean|string|sexp: the constant value or expression
;;
;; Invariants:
;;   - NAME is a symbol or string (parser emits symbol, elaborator
;;     may normalize to string)
;;   - VALUE is a number, boolean, string, or non-empty sexp
;;     (pre-elaboration: expression tree; post-elaboration: literal)
;;
;; NOTE: This file covers Form A only (tag-first: (const-def NAME VALUE)).
;; Form B (name-first: (NAME const-def VALUE)) is the serialized symtab
;; binding format handled separately by cast3c-symtab.scm.
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicates
;; ===================================================================

;; Accepts both 'const-def and 'const tags (same layout, same semantics).
(define (const-def? x)
  (and (pair? x) (or (eq? (car x) 'const-def)
                     (eq? (car x) 'const))))

;; ===================================================================
;; Constructors
;; ===================================================================

(define (make-const-def name value)
  (list 'const-def name value))

;; ===================================================================
;; Validators
;; ===================================================================

;; (const-def-valid? x) — #t if x is a well-formed const-def node.
;; Checks tag, field count, and field types.
(define (const-def-valid? x)
  (and (pair? x)
       (eq? (car x) 'const-def)
       (= (length x) 3)
       (or (symbol? (cadr x))        ;; NAME is symbol
           (string? (cadr x)))       ;; or string
       (or (number? (caddr x))       ;; VALUE is a number
           (boolean? (caddr x))      ;; or boolean
           (string? (caddr x))       ;; or string
           (pair? (caddr x)))))      ;; or expression sexp

;; ===================================================================
;; Checked accessors
;; ===================================================================

(define (const-def-name node)
  (if (not (const-def? node))
      (error "const-def-name: not a const-def" node)
      (cadr node)))

(define (const-def-expr node)
  (if (not (const-def? node))
      (error "const-def-expr: not a const-def" node)
      (caddr node)))
