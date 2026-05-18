;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-interface.scm — Interface declaration nodes
;;
;; Node type defined here:
;;   interface — concrete (non-generic) interface declaration
;;
;; Layout:
;;   (interface NAME ITEM1 ITEM2 ... ITEMn)
;;     NAME     — string (from parser) or symbol (after elaboration):
;;                the interface's identifier (e.g., "Buffer", "Adder")
;;     ITEM...  — zero or more declaration sexps (variable-length tail):
;;                imports, type-defs, type-opaques, func-forwards,
;;                func-defs, const-defs, ghost-vars,
;;                abstraction-forwards, etc.
;;
;; Invariants:
;;   - NAME is a string or symbol
;;   - BODY is a (possibly empty) list of declaration sexps;
;;     each item is itself a tagged sexp (consumers dispatch on tag)
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicate
;; ===================================================================

(define (interface? x)
  (and (pair? x) (eq? (car x) 'interface)))

;; ===================================================================
;; Constructor
;; ===================================================================

(define (make-interface name . body)
  (cons 'interface (cons name body)))

;; ===================================================================
;; Validator
;; ===================================================================

;; (interface-valid? x) — #t if x is a well-formed interface node.
;; Checks tag, minimum field count, and field types.
(define (interface-valid? x)
  (and (pair? x)
       (eq? (car x) 'interface)
       (>= (length x) 2)                   ;; tag + NAME minimum
       (or (string? (cadr x))              ;; NAME is string (parser)
           (symbol? (cadr x)))))           ;;   or symbol (elaborated)

;; ===================================================================
;; Checked accessors
;; ===================================================================

(define (interface-name node)
  (if (not (interface? node))
      (error "interface-name: not an interface" node)
      (cadr node)))

(define (interface-body node)
  (if (not (interface? node))
      (error "interface-body: not an interface" node)
      (cddr node)))
