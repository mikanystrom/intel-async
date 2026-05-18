;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-module.scm — Module and generic-module nodes
;;
;; Node types defined here:
;;   module         — concrete module declaration
;;   generic-module — parameterized (generic) module declaration
;;
;; Layout:
;;   (module NAME EXPORTS ITEM1 ITEM2 ... ITEMn)
;;     NAME    — string: the module's identifier
;;     EXPORTS — sexp: (exports "Intf1" "Intf2" ...) clause
;;     ITEMi   — sexp: body declarations (imports, type-defs, func-defs, chp blocks, etc.)
;;
;;   (generic-module NAME FORMALS EXPORTS ITEM1 ITEM2 ... ITEMn)
;;     NAME    — string: the generic module's identifier
;;     FORMALS — sexp: formal parameters
;;     EXPORTS — sexp: (exports ...) clause
;;     ITEMi   — sexp: body declarations
;;
;; Invariants:
;;   - NAME is always a string
;;   - EXPORTS is a list whose car is the symbol 'exports
;;   - ITEMS is a (possibly empty) list of declaration sexps
;;   - For generic-module, FORMALS is a list
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicates
;; ===================================================================

(define (module? x)
  (and (pair? x) (eq? (car x) 'module)))

(define (generic-module? x)
  (and (pair? x) (eq? (car x) 'generic-module)))

;; ===================================================================
;; Constructors
;; ===================================================================

(define (make-module name exports . items)
  (cons 'module (cons name (cons exports items))))

(define (make-generic-module name formals exports . items)
  (cons 'generic-module (cons name (cons formals (cons exports items)))))

;; ===================================================================
;; Validators
;; ===================================================================

;; (module-valid? x) — #t if x is a well-formed module node.
;; Checks tag, minimum field count, and field types.
(define (module-valid? x)
  (and (pair? x)
       (eq? (car x) 'module)
       (>= (length x) 3)          ;; at least tag + NAME + EXPORTS
       (string? (cadr x))         ;; NAME must be string
       (pair? (caddr x))          ;; EXPORTS must be a list
       (eq? (car (caddr x)) 'exports))) ;; EXPORTS starts with 'exports

;; (generic-module-valid? x) — #t if x is a well-formed generic-module.
(define (generic-module-valid? x)
  (and (pair? x)
       (eq? (car x) 'generic-module)
       (>= (length x) 4)          ;; at least tag + NAME + FORMALS + EXPORTS
       (string? (cadr x))         ;; NAME must be string
       (pair? (caddr x))          ;; FORMALS must be a list
       (pair? (cadddr x))         ;; EXPORTS must be a list
       (eq? (car (cadddr x)) 'exports))) ;; EXPORTS starts with 'exports

;; ===================================================================
;; Checked accessors — module
;; ===================================================================

(define (module-name node)
  (if (not (module? node))
      (error "module-name: not a module" node)
      (cadr node)))

(define (module-exports node)
  (if (not (module? node))
      (error "module-exports: not a module" node)
      (caddr node)))

(define (module-items node)
  (if (not (module? node))
      (error "module-items: not a module" node)
      (cdddr node)))

;; ===================================================================
;; Checked accessors — generic-module
;; ===================================================================

(define (generic-module-name node)
  (if (not (generic-module? node))
      (error "generic-module-name: not a generic-module" node)
      (cadr node)))

(define (generic-module-formals node)
  (if (not (generic-module? node))
      (error "generic-module-formals: not a generic-module" node)
      (caddr node)))

(define (generic-module-exports node)
  (if (not (generic-module? node))
      (error "generic-module-exports: not a generic-module" node)
      (cadddr node)))

(define (generic-module-items node)
  (if (not (generic-module? node))
      (error "generic-module-items: not a generic-module" node)
      (cddddr node)))
