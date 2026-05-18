;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-represents-type.scm — Represents-type nodes
;;
;; Node types defined here:
;;   represents-type — type with explicit encoding representation
;;
;; Layout:
;;   (represents-type ABS ENCODING)
;;     ABS      — sexp: the abstract type being represented (typically enum-type)
;;     ENCODING — sexp: either (encoding-named NAME) or
;;                       (encoding-explicit (QNAME VAL) ...)
;;
;; Invariants:
;;   - ABS is a type sexp (a pair, never a bare symbol or number)
;;   - ENCODING is a pair tagged with encoding-named or encoding-explicit
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicate
;; ===================================================================

(define (represents-type? x)
  (and (pair? x) (eq? (car x) 'represents-type)))

;; ===================================================================
;; Constructor
;; ===================================================================

(define (make-represents-type abs encoding)
  (list 'represents-type abs encoding))

;; ===================================================================
;; Validator
;; ===================================================================

;; (represents-type-valid? x) — #t if x is a well-formed represents-type node.
;; Checks tag, field count, and field types.
(define (represents-type-valid? x)
  (and (pair? x)
       (eq? (car x) 'represents-type)
       (= (length x) 3)
       (pair? (cadr x))              ;; ABS must be a type sexp
       (pair? (caddr x))             ;; ENCODING must be a sexp
       (memq (car (caddr x))         ;; ENCODING tag must be known
             '(encoding-named encoding-explicit))
       #t))

;; ===================================================================
;; Checked accessors
;; ===================================================================

(define (represents-type-abs node)
  (if (not (represents-type? node))
      (error "represents-type-abs: not a represents-type" node)
      (cadr node)))

(define (represents-type-encoding node)
  (if (not (represents-type? node))
      (error "represents-type-encoding: not a represents-type" node)
      (caddr node)))
