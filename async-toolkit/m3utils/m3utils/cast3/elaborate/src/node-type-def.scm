;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-type-def.scm — Type definition nodes
;;
;; Node types defined here:
;;   type-def — type definition binding
;;
;; Layout:
;;   (type-def NAME TYPE-EXPR)
;;     NAME      — symbol or string: the type's declared name
;;     TYPE-EXPR — sexp: the type body (record-type, enum-type,
;;                 bits-type, nat-type, bool-type, represents-type,
;;                 named-type, etc.)
;;
;; Invariants:
;;   - NAME is a symbol or string (parser emits symbol, elaborator
;;     may normalize to string)
;;   - TYPE-EXPR is a non-empty pair (a type s-expression)
;;
;; NOTE: This file covers Form A only (tag-first: (type-def NAME TYPE-EXPR)).
;; Form B (name-first: (NAME type-def (source TYPE-EXPR) ...)) is the
;; serialized symtab binding format handled separately by cast3c-symtab.scm.
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicates
;; ===================================================================

(define (type-def? x)
  (and (pair? x) (eq? (car x) 'type-def)))

;; ===================================================================
;; Constructors
;; ===================================================================

(define (make-type-def name type-expr)
  (list 'type-def name type-expr))

;; ===================================================================
;; Validators
;; ===================================================================

;; (type-def-valid? x) — #t if x is a well-formed type-def node.
;; Checks tag, field count, and field types.
(define (type-def-valid? x)
  (and (pair? x)
       (eq? (car x) 'type-def)
       (= (length x) 3)
       (or (symbol? (cadr x))        ;; NAME is symbol
           (string? (cadr x)))       ;; or string
       (pair? (caddr x))))           ;; TYPE-EXPR is a type sexp

;; ===================================================================
;; Checked accessors
;; ===================================================================

(define (type-def-name node)
  (if (not (type-def? node))
      (error "type-def-name: not a type-def" node)
      (cadr node)))

(define (type-def-type node)
  (if (not (type-def? node))
      (error "type-def-type: not a type-def" node)
      (caddr node)))
