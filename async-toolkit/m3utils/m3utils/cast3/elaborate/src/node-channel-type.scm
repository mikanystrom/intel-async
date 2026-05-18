;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-channel-type.scm — Channel type nodes
;;
;; Node types defined here:
;;   channel-type — type of a channel (typed or untyped)
;;
;; Layout:
;;   (channel-type DATA-TYPE)
;;     DATA-TYPE — sexp: the data type carried by the channel
;;
;;   (channel-type)
;;     Untyped variant — data type inferred later during type-checking
;;
;; Invariants:
;;   - DATA-TYPE, when present, is a type sexp (pair)
;;   - The untyped variant has no fields (length 1)
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicates
;; ===================================================================

(define (channel-type? x)
  (and (pair? x) (eq? (car x) 'channel-type)))

(define (channel-type-untyped? x)
  (and (channel-type? x) (null? (cdr x))))

(define (channel-type-typed? x)
  (and (channel-type? x) (not (null? (cdr x)))))

;; ===================================================================
;; Constructors
;; ===================================================================

(define (make-channel-type data-type)
  (list 'channel-type data-type))

(define (make-channel-type-untyped)
  (list 'channel-type))

;; ===================================================================
;; Validators
;; ===================================================================

;; (channel-type-valid? x) — #t if x is a well-formed channel-type node.
;; Accepts both typed (length 2, data-type is a pair) and untyped (length 1).
(define (channel-type-valid? x)
  (and (pair? x)
       (eq? (car x) 'channel-type)
       (or (= (length x) 1)           ;; untyped variant
           (and (= (length x) 2)
                (pair? (cadr x))))))   ;; DATA-TYPE must be a type sexp

;; ===================================================================
;; Checked accessors
;; ===================================================================

(define (channel-type-data-type node)
  (if (not (channel-type? node))
      (error "channel-type-data-type: not a channel-type" node)
      (if (null? (cdr node))
          (error "channel-type-data-type: untyped channel has no data type" node)
          (cadr node))))
