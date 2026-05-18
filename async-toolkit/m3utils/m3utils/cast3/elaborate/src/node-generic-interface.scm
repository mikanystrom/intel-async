;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-generic-interface.scm — Generic interface declaration nodes
;;
;; Node type defined here:
;;   generic-interface — parameterized interface declaration
;;
;; Layout:
;;   (generic-interface NAME PARAMS-CLAUSE BODY...)
;;     NAME           — string (from parser) or symbol (after elaboration):
;;                      the interface's identifier
;;     PARAMS-CLAUSE  — sexp (params PARAM1 PARAM2 ...): the formal
;;                      type/value parameters; each param is one of
;;                      (param-nat "N"), (param-int "N"),
;;                      (param-bool "B"), (param-interface "Elem")
;;     BODY...        — zero or more declaration sexps (variable-length
;;                      tail): type-opaque, const-def, port, import, etc.
;;
;; Invariants:
;;   - NAME is a string or symbol
;;   - PARAMS-CLAUSE is a list whose car is 'params
;;   - BODY is a (possibly empty) list of declaration sexps
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicate
;; ===================================================================

(define (generic-interface? x)
  (and (pair? x) (eq? (car x) 'generic-interface)))

;; ===================================================================
;; Constructor
;; ===================================================================

(define (make-generic-interface name params-clause . body)
  (cons 'generic-interface (cons name (cons params-clause body))))

;; ===================================================================
;; Validator
;; ===================================================================

;; (generic-interface-valid? x) — #t if x is a well-formed
;; generic-interface node.  Checks tag, minimum field count,
;; and field types.
(define (generic-interface-valid? x)
  (and (pair? x)
       (eq? (car x) 'generic-interface)
       (>= (length x) 3)                   ;; tag + NAME + PARAMS-CLAUSE minimum
       (or (string? (cadr x))              ;; NAME is string (parser)
           (symbol? (cadr x)))             ;;   or symbol (elaborated)
       (pair? (caddr x))                   ;; PARAMS-CLAUSE is a non-empty sexp
       (eq? (car (caddr x)) 'params)))     ;;   whose car is 'params

;; ===================================================================
;; Checked accessors
;; ===================================================================

(define (generic-interface-name node)
  (if (not (generic-interface? node))
      (error "generic-interface-name: not a generic-interface" node)
      (cadr node)))

(define (generic-interface-params-clause node)
  (if (not (generic-interface? node))
      (error "generic-interface-params-clause: not a generic-interface" node)
      (caddr node)))

(define (generic-interface-body node)
  (if (not (generic-interface? node))
      (error "generic-interface-body: not a generic-interface" node)
      (cdddr node)))
