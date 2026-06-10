;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-qualified.scm — Qualified name reference nodes
;;
;; Node types defined here:
;;   qualified — qualified name reference (Interface.member)
;;
;; Layout:
;;   (qualified INTF MEMBER)
;;     INTF   — symbol or string: interface/module name
;;     MEMBER — symbol or string: member name
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicates
;; ===================================================================

(define (qualified? x)
  (and (pair? x) (eq? (car x) 'qualified)))

;; ===================================================================
;; Constructors
;; ===================================================================

(define (make-qualified intf member)
  (list 'qualified intf member))

;; ===================================================================
;; Validators
;; ===================================================================

(define (qualified-valid? x)
  (and (pair? x)
       (eq? (car x) 'qualified)
       (= (length x) 3)))

;; ===================================================================
;; Checked accessors
;; ===================================================================

(define (qualified-intf node)
  (if (not (qualified? node))
      (error "qualified-intf: not a qualified" node)
      (cadr node)))

(define (qualified-member node)
  (if (not (qualified? node))
      (error "qualified-member: not a qualified" node)
      (caddr node)))
