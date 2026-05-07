; Copyright (c) 2025 Intel Corporation.  All rights reserved.  See the file COPYRIGHT for more information.
; SPDX-License-Identifier: Apache-2.0

(define *has-ass* #f)

;; type of an expression

(define *boolean-ops*
  ;; these create booleans all on their own
  '(probe == != < > >= <= && == || ) ;; | )
  )

(define *integer-ops*
  ;; these create integers all on their own
  ;; CHP-3 floored-div/floored-mod added here; they only appear in
  ;; CHP-3 S-expressions so FCSP path is unaffected.
  '(- / % * << >> ** bits floored-div floored-mod))

(define *string-ops*
  ;; these create strings all on their own
  ;; CHP-3 adds string-conv (int-to-string conversion);
  ;; it only appears in CHP-3 S-expressions so FCSP is unaffected.
  '(string-conv))

(define *polymorphic-ops*
  ;; these create objects whose types depend on operands
  '(not + & ^ | ) ;; | )
  )

(define (op-zero-elem op type)
  ;; zero element for iterated ops
  (case op
    ((&& ==)    #t)
    ((||)       #f)
    ((-)        *big0*)
    ((* / **)   *big1*)
    ((+)
     (cond ((string-type? type)    "")
           ((integer-type? type)   *big0*)
           (else (error "???op-zero-elem of : " op " : for type : " type))))

    ((&)
     (cond ((boolean-type? type)   #t)
           ((integer-type? type)  *bigm1*)
           (else (error "???op-zero-elem of : " op " : for type : " type))))
    
    ((^ |) ;; |)
     (cond ((boolean-type? type)   #f)
           ((integer-type? type)   *big0*)
           (else (error "???op-zero-elem of : " op " : for type : " type))))
    (else (error "???op-zero-elem of : " op))))
    
(define (integer-type? t)
  (and (pair? t) (eq? 'integer (car t))))

(define (integer-expr? x syms func-tbl struct-tbl cell-info)
  (or (bigint? x)
      (if (pair? x)
          (cond
           ((eq? 'id (car x)) (integer-type?
                                   (car (retrieve-defn (cadr x) syms))))
           ((member (car x) *integer-ops*) #t)
           ((member (car x) *polymorphic-ops*)
            (integer-type? (derive-type (cadr x) syms func-tbl struct-tbl cell-info)))
           (else #f)
           )
          #f
          )))

(define (boolean-expr? x syms func-tbl struct-tbl cell-info)
  (or (boolean? x)
      (if (pair? x)
          (cond
           ((eq? 'id (car x)) (boolean-type? (retrieve-defn (cadr x) syms)))
           ((member (car x) *boolean-ops*) #t)
           ((member (car x) *polymorphic-ops*)
            (boolean-type? (derive-type (cadr x) syms func-tbl struct-tbl cell-info)))
           (else #f)
           )
          #f
          )))

(define (string-expr? x syms func-tbl struct-tbl cell-info)
  (or (string? x)
      (if (pair? x)
          (cond
           ((eq? 'id (car x)) (string-type? (retrieve-defn (cadr x) syms)))
           ((member (car x) *string-ops*) #t)
           ((member (car x) *polymorphic-ops*)
            (string-type? (derive-type (cadr x) syms func-tbl struct-tbl cell-info)))
           (else #f)
           )
          #f
          )))

(define (array-access? x)
  (and (pair? x)(eq? 'array-access (car x))))

(define (array-accessee x)
  (if (not (array-access? x))
      (error "array-accessee : not an array access : " x)
      (cadr x)))

(define (array-accessor x)
  (if (not (array-access? x))
      (error "array-accessor : not an array access : " x)
      (caddr x)))

(define (array-access-base x)
  (if (array-access? x)
      (array-access-base (array-accessee x))
      x))

;; Array slice: (array-slice base lo hi)
(define (array-slice? x)
  (and (pair? x) (eq? 'array-slice (car x))))

(define (array-slice-base x)
  (if (not (array-slice? x))
      (error "array-slice-base : not an array slice : " x)
      (cadr x)))

(define (array-slice-lo x) (caddr x))
(define (array-slice-hi x) (cadddr x))

(define (peel-array t)
  (if (or (not (pair? t))
          (not (eq? 'array (car t))))
      (error "peel-array : not an array type " t)
      (caddr t)))


(define (member-access? x)
  (and (pair? x)(eq? 'member-access (car x))))

(define (member-accessee x)
  (if (not (member-access? x))
      (error "member-accessee : not a member access : " x)
      (cadr x)))

(define (member-accesser x)
  (if (not (member-access? x))
      (error "member-accesser : not a member access : " x)
      (caddr x)))

(define (simple-operand? x) (or (literal? x)(ident? x)))

(define (literal? x)
  (or (boolean? x)
      (bigint? x)
      (string? x)))





