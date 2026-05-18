;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-encoding-explicit.scm — Explicit encoding nodes
;;
;; Node types defined here:
;;   encoding-explicit — explicit enum-to-bits mapping
;;
;; Layout:
;;   (encoding-explicit PAIR1 PAIR2 ... PAIRn)
;;     Each PAIR is (NAME VALUE) where:
;;       NAME  — symbol (unqualified, e.g., red) or list (qualified, e.g., (color red))
;;       VALUE — number: the bit encoding for that enum member
;;
;; Variable-arity: tag + N pairs. Lives as the ENCODING field
;; inside (represents-type BASE ENCODING).
;;
;; Invariants:
;;   - Each PAIR is a 2-element list
;;   - NAME in each pair is a symbol or a list
;;   - VALUE in each pair is a number
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicates
;; ===================================================================

(define (encoding-explicit? x)
  (and (pair? x) (eq? (car x) 'encoding-explicit)))

;; ===================================================================
;; Constructors
;; ===================================================================

;; (make-encoding-explicit pairs) — pairs is a list of (NAME VALUE) pairs.
;; Splices them after the tag: (encoding-explicit P1 P2 ... Pn).
(define (make-encoding-explicit pairs)
  (cons 'encoding-explicit pairs))

;; ===================================================================
;; Validators
;; ===================================================================

;; (encoding-explicit-pair-valid? p) — #t if p is a well-formed (NAME VALUE) pair.
(define (encoding-explicit-pair-valid? p)
  (and (pair? p)
       (= (length p) 2)
       (or (symbol? (car p))       ;; NAME is symbol (unqualified)
           (pair? (car p)))        ;; NAME is list (qualified)
       (number? (cadr p))))        ;; VALUE is number

;; (encoding-explicit-valid? x) — #t if x is a well-formed encoding-explicit node.
;; Checks tag and that every element after the tag is a valid pair.
(define (encoding-explicit-valid? x)
  (and (pair? x)
       (eq? (car x) 'encoding-explicit)
       (let loop ((rest (cdr x)))
         (cond
           ((null? rest) #t)
           ((not (encoding-explicit-pair-valid? (car rest))) #f)
           (else (loop (cdr rest)))))))

;; ===================================================================
;; Checked accessors
;; ===================================================================

;; (encoding-explicit-pairs node) — returns the list of (NAME VALUE) pairs.
(define (encoding-explicit-pairs node)
  (if (not (encoding-explicit? node))
      (error "encoding-explicit-pairs: not an encoding-explicit" node)
      (cdr node)))

;; (encoding-explicit-pair-name pair) — returns the NAME from a single pair.
(define (encoding-explicit-pair-name pair)
  (car pair))

;; (encoding-explicit-pair-value pair) — returns the VALUE from a single pair.
(define (encoding-explicit-pair-value pair)
  (cadr pair))
