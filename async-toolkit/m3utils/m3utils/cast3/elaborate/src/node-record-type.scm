;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-record-type.scm — Record type nodes
;;
;; Node types defined here:
;;   record-type — a record (product) type with named fields
;;
;; Layout:
;;   (record-type FIELD ...)
;;     Each FIELD is a sub-node: (field NAME TYPE)
;;       NAME — string: the field's identifier (e.g., "mantissa")
;;       TYPE — sexp: a valid type expression (bits-type, nat-type, etc.)
;;
;;   Variadic: zero or more fields. (record-type) is a valid empty record.
;;
;; Invariants:
;;   - Every child after the tag is a field sub-node
;;   - Each field is a 3-element list: (field STRING TYPE-SEXP)
;;   - Field NAME is always a string (never a symbol)
;;   - Field TYPE is a resolved type sexp (a pair)
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicates
;; ===================================================================

(define (record-type? x)
  (and (pair? x) (eq? (car x) 'record-type)))

(define (field? x)
  (and (pair? x) (eq? (car x) 'field)))

;; ===================================================================
;; Constructors
;; ===================================================================

(define (make-record-type fields)
  `(record-type ,@fields))

(define (make-field name type)
  (list 'field name type))

;; ===================================================================
;; Validators
;; ===================================================================

;; (field-valid? x) — #t if x is a well-formed field sub-node.
(define (field-valid? x)
  (and (pair? x)
       (eq? (car x) 'field)
       (= (length x) 3)
       (string? (cadr x))       ;; NAME must be string
       (pair? (caddr x))))      ;; TYPE must be a non-empty sexp

;; (record-type-valid? x) — #t if x is a well-formed record-type node.
;; Checks tag and that all children are valid field sub-nodes.
(define (record-type-valid? x)
  (and (pair? x)
       (eq? (car x) 'record-type)
       (let loop ((fields (cdr x)))
         (cond ((null? fields) #t)
               ((not (field-valid? (car fields))) #f)
               (else (loop (cdr fields)))))))

;; ===================================================================
;; Checked accessors — record-type
;; ===================================================================

(define (record-type-fields node)
  (if (not (record-type? node))
      (error "record-type-fields: not a record-type" node)
      (cdr node)))

;; ===================================================================
;; Checked accessors — field sub-node
;; ===================================================================

(define (field-name node)
  (if (not (field? node))
      (error "field-name: not a field" node)
      (cadr node)))

(define (field-type node)
  (if (not (field? node))
      (error "field-type: not a field" node)
      (caddr node)))
