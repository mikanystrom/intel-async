;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-generic-module.scm — Generic module declaration nodes
;;
;; Node type defined here:
;;   generic-module — parameterized module template
;;
;; Layout:
;;   (generic-module NAME PARAMS EXPORTS BODY ...)
;;     NAME    — string: the module's identifier, e.g. "G"
;;     PARAMS  — list: (params param ...), formal parameter clauses
;;     EXPORTS — list: (exports "Intf" ...), exported interface names
;;     BODY    — zero or more import forms and body declarations
;;
;; Invariants:
;;   - NAME is always a string (never a symbol)
;;   - PARAMS is always a list whose car is 'params
;;   - EXPORTS is always a list whose car is 'exports
;;     (the parser always emits an exports clause)
;;   - BODY starts at (cddddr sexp), variable length
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicate
;; ===================================================================

(define (generic-module? x)
  (and (pair? x) (eq? (car x) 'generic-module)))

;; ===================================================================
;; Constructor
;; ===================================================================

(define (make-generic-module name params exports . body)
  (append (list 'generic-module name params exports) body))

;; ===================================================================
;; Validator
;; ===================================================================

;; (generic-module-valid? x) — #t if x is a well-formed generic-module node.
;; Checks tag, minimum field count, and field types.
(define (generic-module-valid? x)
  (and (pair? x)
       (eq? (car x) 'generic-module)
       (>= (length x) 4)            ;; at least tag + name + params + exports
       (string? (cadr x))           ;; NAME must be string
       (pair? (caddr x))            ;; PARAMS must be a list
       (eq? (car (caddr x)) 'params) ;; PARAMS starts with 'params
       (pair? (cadddr x))           ;; EXPORTS must be a list
       (eq? (car (cadddr x)) 'exports))) ;; EXPORTS starts with 'exports

;; ===================================================================
;; Checked accessors
;; ===================================================================

(define (generic-module-name node)
  (if (not (generic-module? node))
      (error "generic-module-name: not a generic-module" node)
      (cadr node)))

(define (generic-module-params node)
  (if (not (generic-module? node))
      (error "generic-module-params: not a generic-module" node)
      (caddr node)))

(define (generic-module-exports node)
  (if (not (generic-module? node))
      (error "generic-module-exports: not a generic-module" node)
      (cadddr node)))

(define (generic-module-body node)
  (if (not (generic-module? node))
      (error "generic-module-body: not a generic-module" node)
      (cddddr node)))
