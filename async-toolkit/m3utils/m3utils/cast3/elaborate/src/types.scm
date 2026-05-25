; Copyright (c) 2026 Mika Nystrom.  All rights reserved.
; SPDX-License-Identifier: Apache-2.0

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; types.scm — CAST-3 type representation and operations
;;
;; Type representations follow the S-expression schema from
;; contracts/sexp-schema.md.  Each type is a tagged list; the car
;; is a symbol naming the type kind.
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Helpers for type constructors
;; ===================================================================

;; Helper for type constructors — ceiling log2
(define (ceiling-log2-for-type n)
  (if (<= n 1) 0
      (let loop ((k 0) (p 1))
        (if (>= p n) k
            (loop (+ k 1) (* p 2))))))

;; Helper for type constructors — signed bit width
(define (signed-width-for-type lo hi)
  (let ((bits-lo (cond ((>= lo 0) (+ (ceiling-log2-for-type (+ lo 1)) 1))
                       ((= lo -1) 1)
                       (else (+ (ceiling-log2-for-type (- lo)) 1))))
        (bits-hi (cond ((>= hi 0) (+ (ceiling-log2-for-type (+ hi 1)) 1))
                       ((= hi -1) 1)
                       (else (+ (ceiling-log2-for-type (- hi)) 1)))))
    (max 1 (max bits-lo bits-hi))))

;; ===================================================================
;; Constructors
;; ===================================================================

;; --- Scalar types ---

(define (make-bool-type)           '(bool-type #f))
(define (make-int-unbounded)       '(integer #f #t () ()))
(define (make-nat-unbounded)       '(integer #f #f () ()))

;; nat[lo..hi]
(define (make-nat-type lo hi)
  (let ((w (if (and (number? lo) (number? hi))
               (ceiling-log2-for-type (+ (- hi lo) 1))
               '())))
    (make-integer #f #f w (list lo hi))))
;; int[lo..hi]
(define (make-int-type lo hi)
  (let ((w (if (and (number? lo) (number? hi))
               (signed-width-for-type lo hi)
               '())))
    (make-integer #f #t w (list lo hi))))
;; bits[W]  — unsigned ring mod 2^W
(define (make-bits-type w)         (make-integer #f #f w '()))
;; sbits[W] — signed ring (two's complement)
(define (make-sbits-type w)        (make-integer #f #t w '()))

;; --- Compound types ---

;; record-type: fields is list of (field "name" type)
(define (make-record-type fields)  `(record-type ,@fields))

;; enum-type: vals is list of strings
(define (make-enum-type vals)      `(enum-type ,@vals))

;; set of T
(define (make-set-type base)       `(set-type ,base))

;; array[lo..hi] of T
(define (make-array-t lo hi elem)  `(array-type ,lo ,hi ,elem))

;; channel(T)
(define (make-channel-type data)   `(channel-type ,data))

;; --- Process type ---
;; ports is list of (port "name" direction type)
;; direction is one of the symbols: - + +-
(define (make-process-type ports)  `(process-type ,@ports))

(define (make-port name dir type)  `(port ,name ,dir ,type))

;; --- Represents type ---
;; abstract-type with an encoding strategy
(define (make-represents-type abs encoding)
  `(represents-type ,abs ,encoding))

;; Encoding constructors
(define (make-encoding-named name)       `(encoding-named ,name))
(define (make-encoding-explicit pairs)   `(encoding-explicit ,@pairs))

;; --- Nil type (synchronization-only channels, zero data) ---
(define (make-nil-type)                '(nil-type))

;; --- String type ---
(define (make-string-type)              '(string #f))

;; --- Shared type (wraps an inner data type) ---
(define (make-shared-type inner)        `(shared-type ,inner))

;; --- Named type reference ---
(define (make-named-type name)           `(named-type ,name))
(define (make-qualified-type intf name)  `(qualified-type ,intf ,name))


;; ===================================================================
;; Node-tag accessor (shared by all tagged S-expression nodes)
;; ===================================================================

(define (type-tag t)       (and (pair? t) (car t)))
(define (node-tag x)       (and (pair? x) (car x)))

;; ===================================================================
;; Predicates
;; ===================================================================

(define (bool-type? t)     (eq? (type-tag t) 'boolean))
(define (string-type? t)   (eq? (type-tag t) 'string))

;; Integer type accessors
(define (integer-type? t)  (eq? (type-tag t) 'integer))
(define (integer-signed? t) (caddr t))
(define (integer-width t)  (cadddr t))
(define (integer-ranges t) (car (cddddr t)))

;; Old predicates in terms of new representation
(define (int-unbounded? t) (and (integer-type? t) (integer-signed? t)
                                (null? (integer-width t)) (null? (integer-ranges t))))
(define (nat-unbounded? t) (and (integer-type? t) (not (integer-signed? t))
                                (null? (integer-width t)) (null? (integer-ranges t))))
(define (nat-type? t)      (and (integer-type? t) (not (integer-signed? t))
                                (pair? (integer-ranges t))))
(define (int-type? t)      (and (integer-type? t) (integer-signed? t)
                                (pair? (integer-ranges t))))
(define (bits-type? t)     (and (integer-type? t) (not (integer-signed? t))
                                (number? (integer-width t)) (null? (integer-ranges t))))
(define (sbits-type? t)    (and (integer-type? t) (integer-signed? t)
                                (number? (integer-width t)) (null? (integer-ranges t))))

;; Extract bounds from integer types with ranges
(define (nat-type-lo t)
  (if (and (integer-type? t) (pair? (integer-ranges t)))
      (car (integer-ranges t))
      #f))
(define (nat-type-hi t)
  (if (and (integer-type? t) (pair? (integer-ranges t)))
      (cadr (integer-ranges t))
      #f))

(define (record-type? t)   (eq? (type-tag t) 'record-type))
(define (enum-type? t)     (eq? (type-tag t) 'enum-type))
(define (option-type? t)   (eq? (type-tag t) 'option-type))
(define (map-type? t)      (eq? (type-tag t) 'map-type))
(define (seq-type? t)      (eq? (type-tag t) 'seq-type))
(define (set-type? t)      (eq? (type-tag t) 'set-type))
(define (array-t? t)    (eq? (type-tag t) 'array-type))
(define (open-array-t? t) (eq? (type-tag t) 'open-array-type))
(define (channel-type? t)  (eq? (type-tag t) 'channel-type))
(define (process-type? t)  (eq? (type-tag t) 'process-type))
(define (represents-type? t) (eq? (type-tag t) 'represents-type))
(define (nil-type? t)      (eq? (type-tag t) 'nil-type))
(define (shared-type? t)   (eq? (type-tag t) 'shared-type))
(define (named-type? t)    (eq? (type-tag t) 'named-type))
(define (qualified-type? t)(eq? (type-tag t) 'qualified-type))

;; True for any concrete (non-reference) type
(define (concrete-type? t)
  (and (pair? t)
       (memq (type-tag t) '(integer boolean string
                             record-type enum-type set-type array-type
                             open-array-type channel-type process-type
                             represents-type
                             nil-type shared-type))))


;; ===================================================================
;; Accessors
;; ===================================================================

;; nat-type / int-type — ranges are in the 5th element
(define (elab-range-lo t)       (car (integer-ranges t)))
(define (elab-range-hi t)       (cadr (integer-ranges t)))

;; bits-type / sbits-type — width is the 4th element
(define (width-of t)       (integer-width t))

;; record-type — list of (field "name" type)
(define (record-fields t)  (cdr t))
(define (field-name f)     (cadr f))
(define (field-type f)     (caddr f))

;; enum-type — list of value strings
(define (enum-values t)    (cdr t))
(define (enum-count t)     (length (cdr t)))

;; set-type
(define (set-base-type t)  (cadr t))

;; array-type
;; Two formats:
;;   Old: (array-type lo hi elem-type)   — lo/hi are int-lit nodes
;;   New: (array-type index-type elem-type) — index-type is subrange-type
;; Detect: if (caddr t) is a type node (pair with a *-type tag),
;; it's the new format; otherwise it's the old format.
(define (array-lo t)
  (let ((idx (cadr t)))
    (if (and (pair? idx)
             (memq (node-tag idx) '(subrange-type)))
        (cadr idx)         ;; new: extract lo from subrange-type
        idx)))              ;; old: lo directly
(define (array-hi t)
  (let ((idx (cadr t)))
    (if (and (pair? idx)
             (memq (node-tag idx) '(subrange-type)))
        (caddr idx)        ;; new: extract hi from subrange-type
        (caddr t))))        ;; old: hi directly
(define (array-elem-type t)
  (let ((idx (cadr t)))
    (if (and (pair? idx)
             (memq (node-tag idx) '(subrange-type)))
        (caddr t)          ;; new: elem is 3rd element
        (cadddr t))))       ;; old: elem is 4th element

;; open-array-type: (open-array-type element-type)
(define (open-array-elem-type t) (cadr t))

;; channel-type
(define (channel-data-type t) (cadr t))

;; Portable filter (also defined in env.scm; safe to define here)
(define (filter pred lst)
  (cond ((null? lst) '())
        ((pred (car lst)) (cons (car lst) (filter pred (cdr lst))))
        (else (filter pred (cdr lst)))))

;; process-type — list of (port ...) and (strap-port ...)
;; process-ports returns only regular port entries (not strap-port)
(define (process-ports t)
  (filter (lambda (x) (and (pair? x) (eq? (node-tag x) 'port))) (cdr t)))
;; process-strap-ports returns only strap-port entries
(define (process-strap-ports t)
  (filter (lambda (x) (and (pair? x) (eq? (node-tag x) 'strap-port))) (cdr t)))
(define (port-name p)      (cadr p))
(define (port-dir p)       (caddr p))
(define (port-type p)      (cadddr p))

;; shared-type
(define (shared-inner-type t) (cadr t))

;; represents-type
(define (represents-abs t)      (cadr t))
(define (represents-encoding t) (caddr t))

;; option-type
(define (option-inner-type t) (cadr t))

;; map-type
(define (map-key-type t)   (cadr t))
(define (map-value-type t) (caddr t))

;; seq-type
(define (seq-elem-type t)  (cadr t))

;; named-type / qualified-type
(define (named-type-name t)      (cadr t))
(define (qualified-type-intf t)  (cadr t))
(define (qualified-type-name t)  (caddr t))

;; encoding-named / encoding-explicit accessors
(define (encoding-name enc)    (cadr enc))
(define (encoding-pairs enc)   (cdr enc))

;; encoding pair: (value bits-value)
(define (encoding-pair-value p) (cadr p))

;; id node: (id name)
(define (id-node-name x)       (cadr x))


;; ===================================================================
;; bitsize / bytesize
;; ===================================================================
;;
;; (bitsize T) returns the number of bits needed to represent a
;; value of type T.  Returns #f if the type has no fixed bit width
;; (unbounded int/nat, named references).

(define (ceiling-log2 n)
  ;; smallest k such that 2^k >= n, with ceiling-log2(0) = 0
  (if (<= n 1) 0
      (let loop ((k 0) (p 1))
        (if (>= p n) k
            (loop (+ k 1) (* p 2))))))

(define (bitsize t)
  (cond
   ((bool-type? t)     1)
   ((nat-unbounded? t) #f)
   ((int-unbounded? t) #f)

   ((nat-type? t)
    (let ((lo (elab-range-lo t)) (hi (elab-range-hi t)))
      (if (and (number? lo) (number? hi))
          (ceiling-log2 (+ (- hi lo) 1))
          #f)))

   ((int-type? t)
    ;; Two's complement: minimum w such that -2^(w-1) <= lo and hi <= 2^(w-1)-1
    ;; Equivalently: w = max(bits-needed-signed(lo), bits-needed-signed(hi))
    ;; where bits-needed-signed(n) = 1 if n=0 or n=-1,
    ;;   ceil-log2(n+1)+1 if n>0, ceil-log2(-n)+1 if n<-1
    (let ((lo (elab-range-lo t)) (hi (elab-range-hi t)))
      (if (and (number? lo) (number? hi))
          (let ((bits-lo (if (>= lo 0)
                             (+ (ceiling-log2 (+ lo 1)) 1)
                             (+ (ceiling-log2 (- lo)) 1)))
                (bits-hi (if (>= hi 0)
                             (+ (ceiling-log2 (+ hi 1)) 1)
                             (+ (ceiling-log2 (- hi)) 1))))
            (max 1 (max bits-lo bits-hi)))
          #f)))

   ((bits-type? t)
    (let ((w (width-of t)))
      (if (number? w) w #f)))

   ((sbits-type? t)
    (let ((w (width-of t)))
      (if (number? w) w #f)))

   ((enum-type? t)
    (ceiling-log2 (enum-count t)))

   ((set-type? t)
    ;; one bit per element of the base type
    (let ((base (set-base-type t)))
      (cond
       ((enum-type? base) (enum-count base))
       ;; set of nat[lo..hi] — one bit per value
       ((nat-type? base)
        (let ((lo (elab-range-lo base)) (hi (elab-range-hi base)))
          (if (and (number? lo) (number? hi))
              (+ (- hi lo) 1)
              #f)))
       (else #f))))

   ((array-t? t)
    (let ((lo (array-lo t)) (hi (array-hi t))
          (ebs (bitsize (array-elem-type t))))
      (if (and (number? lo) (number? hi) ebs)
          (* (+ (- hi lo) 1) ebs)
          #f)))

   ((record-type? t)
    (let loop ((flds (record-fields t)) (sum 0))
      (if (null? flds) sum
          (let ((fbs (bitsize (field-type (car flds)))))
            (if fbs
                (loop (cdr flds) (+ sum fbs))
                #f)))))

   ((channel-type? t)
    (bitsize (channel-data-type t)))

   ((nil-type? t)      0)    ;; nil has zero bit width (sync-only)
   ((string-type? t)   #f)   ;; string has no fixed bit width

   ((shared-type? t)
    (bitsize (shared-inner-type t)))

   ((process-type? t)  #f)   ;; processes have no fixed bit width

   ((represents-type? t)
    (let ((enc (represents-encoding t))
          (abs (represents-abs t)))
      (cond
       ;; onehot: one bit per element
       ((and (pair? enc) (equal? (encoding-name enc) "onehot"))
        (cond ((enum-type? abs) (enum-count abs))
              (else #f)))
       ;; ord / gray: ceil-log2 of element count
       ((and (pair? enc) (member (encoding-name enc) '("ord" "gray")))
        (bitsize abs))
       ;; explicit encoding: max bit-width of the values
       ((and (pair? enc) (eq? (node-tag enc) 'encoding-explicit))
        (let ((pairs (encoding-pairs enc)))
          (if (null? pairs) 0
              (let loop ((ps pairs) (mx 0))
                (if (null? ps) (ceiling-log2 (+ mx 1))
                    (loop (cdr ps) (max mx (encoding-pair-value (car ps)))))))))
       (else #f))))

   ((named-type? t) #f)
   ((qualified-type? t) #f)
   (else #f)))

(define (bytesize t)
  (let ((bs (bitsize t)))
    (if bs
        (quotient (+ bs 7) 8)
        #f)))


;; ===================================================================
;; type-equal? — structural equality, respecting branded
;; ===================================================================
;;
;; Two branded types are equal only if they are the same object
;; (eq?), since each `branded` creates a distinct type.
;; All other types use structural comparison.

(define (type-equal? a b)
  (cond
   ;; Fast path: identical objects
   ((eq? a b) #t)

   ;; Tags must match
   ((not (eq? (type-tag a) (type-tag b))) #f)

   ;; Dispatch by tag
   ((bool-type? a) #t)
   ((nil-type? a)  #t)

   ;; Integer types: tags are all 'integer, so we must also check
   ;; that a and b have the same signedness/width/ranges structure.
   ((integer-type? a)
    (and (eq? (integer-signed? a) (integer-signed? b))
         (equal? (integer-width a) (integer-width b))
         (equal? (integer-ranges a) (integer-ranges b))))

   ((enum-type? a)
    (equal? (enum-values a) (enum-values b)))

   ((record-type? a)
    (let ((fa (record-fields a)) (fb (record-fields b)))
      (and (= (length fa) (length fb))
           (let loop ((xs fa) (ys fb))
             (or (null? xs)
                 (and (equal? (field-name (car xs)) (field-name (car ys)))
                      (type-equal? (field-type (car xs)) (field-type (car ys)))
                      (loop (cdr xs) (cdr ys))))))))

   ((set-type? a)
    (type-equal? (set-base-type a) (set-base-type b)))

   ((array-t? a)
    (and (equal? (array-lo a) (array-lo b))
         (equal? (array-hi a) (array-hi b))
         (type-equal? (array-elem-type a) (array-elem-type b))))

   ((channel-type? a)
    (type-equal? (channel-data-type a) (channel-data-type b)))

   ((process-type? a)
    (let ((pa (process-ports a)) (pb (process-ports b)))
      (and (= (length pa) (length pb))
           (let loop ((xs pa) (ys pb))
             (or (null? xs)
                 (and (equal? (port-name (car xs)) (port-name (car ys)))
                      (eq? (port-dir (car xs)) (port-dir (car ys)))
                      (type-equal? (port-type (car xs)) (port-type (car ys)))
                      (loop (cdr xs) (cdr ys))))))))

   ((represents-type? a)
    (and (type-equal? (represents-abs a) (represents-abs b))
         (equal? (represents-encoding a) (represents-encoding b))))

   ((string-type? a) #t)  ;; both are string-type, so equal

   ((shared-type? a)
    (type-equal? (shared-inner-type a) (shared-inner-type b)))

   ((named-type? a)
    (equal? (named-type-name a) (named-type-name b)))

   ;; (id name) — dequalified named type reference
   ((and (pair? a) (eq? (type-tag a) 'id))
    (equal? (id-node-name a) (id-node-name b)))

   ((qualified-type? a)
    (and (equal? (qualified-type-intf a) (qualified-type-intf b))
         (equal? (qualified-type-name a) (qualified-type-name b))))

   (else #f)))


;; ===================================================================
;; subtype? — the <: check
;; ===================================================================
;;
;; Subtyping rules for CAST-3:
;;
;; 1. Every type is a subtype of itself.
;; 2. nat[a..b] <: nat[c..d]  iff  c <= a and b <= d  (subrange)
;; 3. int[a..b] <: int[c..d]  iff  c <= a and b <= d
;; 4. nat[a..b] <: int[c..d]  iff  c <= a and b <= d  (nat embeds in int)
;; 5. nat[a..b] <: nat-unbounded  (any bounded nat is subtype of nat)
;; 6. int[a..b] <: int-unbounded  (any bounded int is subtype of int)
;; 7. nat-unbounded <: int-unbounded (nat embeds in int)
;; 8. nat[a..b] <: int-unbounded   (composition of 5+7 or 6+4)
;; 9. bool <: nat[0..1] (bool is {false=0, true=1})
;; 10. bits/sbits: no subtyping (ring types are not ordered)
;; 11. process T <: process U iff ports are pairwise compatible
;;     (contravariant on input, covariant on output)
;; 12. branded types: no subtyping across distinct brands
;; 13. All other compound types: structural equality only

(define (subtype? sub sup)
  (cond
   ;; Identity
   ((type-equal? sub sup) #t)

   ;; Per manual §4.3: "Bool is not implicitly assignable to or
   ;; from integer."  bool is NOT a subtype of any integer type.
   ;; Use b2i()/i2b() for explicit conversion.

   ;; nat[a..b] <: nat[c..d]
   ((and (nat-type? sub) (nat-type? sup))
    (and (number? (elab-range-lo sub)) (number? (elab-range-hi sub))
         (number? (elab-range-lo sup)) (number? (elab-range-hi sup))
         (<= (elab-range-lo sup) (elab-range-lo sub))
         (>= (elab-range-hi sup) (elab-range-hi sub))))

   ;; int[a..b] <: int[c..d]
   ((and (int-type? sub) (int-type? sup))
    (and (number? (elab-range-lo sub)) (number? (elab-range-hi sub))
         (number? (elab-range-lo sup)) (number? (elab-range-hi sup))
         (<= (elab-range-lo sup) (elab-range-lo sub))
         (>= (elab-range-hi sup) (elab-range-hi sub))))

   ;; nat[a..b] <: int[c..d]  (nat embeds in int)
   ((and (nat-type? sub) (int-type? sup))
    (and (number? (elab-range-lo sub)) (number? (elab-range-hi sub))
         (number? (elab-range-lo sup)) (number? (elab-range-hi sup))
         (<= (elab-range-lo sup) (elab-range-lo sub))
         (>= (elab-range-hi sup) (elab-range-hi sub))))

   ;; nat[a..b] <: nat-unbounded
   ((and (nat-type? sub) (nat-unbounded? sup)) #t)

   ;; int[a..b] <: int-unbounded
   ((and (int-type? sub) (int-unbounded? sup)) #t)

   ;; nat[a..b] <: int-unbounded
   ((and (nat-type? sub) (int-unbounded? sup)) #t)

   ;; nat-unbounded <: int-unbounded
   ((and (nat-unbounded? sub) (int-unbounded? sup)) #t)

   ;; === bits/nat mutual subtype (same values, different storage) ===
   ;; bits[W] <: nat[0..2^W-1]  (same value range)
   ((and (bits-type? sub) (nat-type? sup))
    (let ((w (width-of sub)))
      (and (number? w)
           (number? (elab-range-lo sup)) (number? (elab-range-hi sup))
           (<= (elab-range-lo sup) 0)
           (>= (elab-range-hi sup) (- (expt 2 w) 1)))))

   ;; nat[0..2^W-1] <: bits[W]  (same value range)
   ((and (nat-type? sub) (bits-type? sup))
    (let ((w (width-of sup)))
      (and (number? w)
           (number? (elab-range-lo sub)) (number? (elab-range-hi sub))
           (>= (elab-range-lo sub) 0)
           (<= (elab-range-hi sub) (- (expt 2 w) 1)))))

   ;; bits[W] <: nat-unbounded (any bits value is a nat)
   ((and (bits-type? sub) (nat-unbounded? sup)) #t)

   ;; bits[W] <: int-unbounded
   ((and (bits-type? sub) (int-unbounded? sup)) #t)

   ;; sbits[W] <: int-unbounded
   ((and (sbits-type? sub) (int-unbounded? sup)) #t)

   ;; sbits[W] <: int[lo..hi] if sbits range fits
   ((and (sbits-type? sub) (int-type? sup))
    (let ((w (width-of sub)))
      (and (number? w)
           (number? (elab-range-lo sup)) (number? (elab-range-hi sup))
           (<= (elab-range-lo sup) (- (expt 2 (- w 1))))
           (>= (elab-range-hi sup) (- (expt 2 (- w 1)) 1)))))

   ;; bits[W1] <: bits[W2] if W1 <= W2 (narrower fits in wider)
   ((and (bits-type? sub) (bits-type? sup))
    (let ((w1 (width-of sub)) (w2 (width-of sup)))
      (and (number? w1) (number? w2) (<= w1 w2))))

   ;; sbits[W1] <: sbits[W2] if W1 <= W2
   ((and (sbits-type? sub) (sbits-type? sup))
    (let ((w1 (width-of sub)) (w2 (width-of sup)))
      (and (number? w1) (number? w2) (<= w1 w2))))

   ;; process subtyping: port-compatible
   ;; For T <: U, every port in U must exist in T with compatible type:
   ;;   input ports (-)  : contravariant — sub's port type is supertype of sup's
   ;;   output ports (+) : covariant — sub's port type is subtype of sup's
   ;;   inout ports (+-) : invariant — types must be equal
   ((and (process-type? sub) (process-type? sup))
    (let ((sub-ports (process-ports sub))
          (sup-ports (process-ports sup)))
      (and (= (length sub-ports) (length sup-ports))
           (let loop ((sp sup-ports))
             (or (null? sp)
                 (let* ((sup-p (car sp))
                        (sub-p (find-port-by-name (port-name sup-p) sub-ports)))
                   (and sub-p
                        (eq? (port-dir sub-p) (port-dir sup-p))
                        (case (port-dir sup-p)
                          ((-) (subtype? (port-type sup-p) (port-type sub-p)))  ; contravariant
                          ((+) (subtype? (port-type sub-p) (port-type sup-p)))  ; covariant
                          ((+-) (type-equal? (port-type sub-p) (port-type sup-p)))
                          (else #f))
                        (loop (cdr sp)))))))))

   ;; No other subtyping
   (else #f)))

;; Helper: find a port by name in a port list
(define (find-port-by-name name ports)
  (cond
   ((null? ports) #f)
   ((equal? (port-name (car ports)) name) (car ports))
   (else (find-port-by-name name (cdr ports)))))


;; ===================================================================
;; Utility: type->string (for diagnostics)
;; ===================================================================

(define (type->string t)
  (cond
   ((not (pair? t)) (format "~a" t))
   ((bool-type? t) "bool")
   ((nil-type? t)  "nil")
   ((int-unbounded? t) "int")
   ((nat-unbounded? t) "nat")
   ((nat-type? t) (format "nat[~a..~a]" (elab-range-lo t) (elab-range-hi t)))
   ((int-type? t) (format "int[~a..~a]" (elab-range-lo t) (elab-range-hi t)))
   ((bits-type? t) (format "bits[~a]" (width-of t)))
   ((sbits-type? t) (format "sbits[~a]" (width-of t)))
   ((enum-type? t) (format "{~a}" (string-join (enum-values t) ", ")))
   ((option-type? t) (format "option ~a" (type->string (option-inner-type t))))
   ((map-type? t) (format "map from ~a to ~a" (type->string (map-key-type t)) (type->string (map-value-type t))))
   ((seq-type? t) (format "seq of ~a" (type->string (seq-elem-type t))))
   ((set-type? t) (format "set of ~a" (type->string (set-base-type t))))
   ((array-t? t)
    (format "array[~a..~a] of ~a"
            (array-lo t) (array-hi t) (type->string (array-elem-type t))))
   ((open-array-t? t)
    (format "array of ~a" (type->string (open-array-elem-type t))))
   ((channel-type? t)
    (format "channel(~a)" (type->string (channel-data-type t))))
   ((record-type? t)
    (format "record(~a)"
            (string-join
             (map (lambda (f)
                    (format "~a: ~a" (field-name f) (type->string (field-type f))))
                  (record-fields t))
             "; ")))
   ((process-type? t)
    (format "process(~a)"
            (string-join
             (map (lambda (p)
                    (format "~a: ~a ~a"
                            (port-name p) (port-dir p)
                            (type->string (port-type p))))
                  (process-ports t))
             "; ")))
   ((string-type? t) "string")
   ((shared-type? t) (format "shared ~a" (type->string (shared-inner-type t))))
   ((represents-type? t)
    (format "represents ~a as ~a"
            (type->string (represents-abs t))
            (represents-encoding t)))
   ((named-type? t) (named-type-name t))
   ((qualified-type? t)
    (format "~a.~a" (qualified-type-intf t) (qualified-type-name t)))
   (else (format "~a" t))))

;; ===================================================================
;; Assignment compatibility — checked vs truncating semantics
;; ===================================================================
;;
;; CAST-3 has two type families with different assignment rules:
;;
;; CHECKED family (nat, int):
;;   All expressions evaluate as unbounded integers.
;;   Assignment to nat[lo..hi] or int[lo..hi] checks that the value
;;   is in [lo, hi]; out-of-range is a checked runtime error.
;;   nat-unbounded and int-unbounded accept any non-negative / any value.
;;
;; RING family (bits, sbits):
;;   Assignment truncates (mod 2^W for bits[W], two's complement
;;   for sbits[W]). Overflow is defined behavior, not an error.
;;
;; Cross-family assignment:
;;   bits → nat/int: the bit pattern is reinterpreted as an unsigned
;;     integer; the resulting value is then range-checked.
;;   nat/int → bits: the integer value is truncated to W bits.
;;   These are explicit coercions tracked by the proof system.

;; Returns one of: 'ok, 'checked, 'truncating, 'coerce, 'error
;; with a reason string.
;;
;; 'ok        — types are compatible, no runtime check needed
;; 'checked   — value must be in target range (runtime check)
;; 'truncating — value is truncated to target width (ring semantics)
;; 'coerce    — cross-family, needs explicit coercion
;; 'error     — incompatible types (e.g., enum → bits)
(define (assignment-compat target-type source-type)
  (cond
   ;; Same type — always ok
   ((type-equal? target-type source-type) 'ok)

   ;; Source is unbounded int/nat — target determines semantics
   ((or (int-unbounded? source-type) (nat-unbounded? source-type))
    (cond
     ((or (nat-type? target-type) (int-type? target-type)) 'checked)
     ((or (bits-type? target-type) (sbits-type? target-type)) 'truncating)
     ((or (nat-unbounded? target-type) (int-unbounded? target-type)) 'ok)
     ;; Per manual §4.3: "Bool is not implicitly assignable to or
     ;; from integer."  int → bool requires explicit i2b().
     ((bool-type? target-type) 'error)
     (else 'error)))

   ;; Target is unbounded nat — reject signed sources
   ((nat-unbounded? target-type)
    (cond
     ((or (nat-type? source-type) (nat-unbounded? source-type)
          (bits-type? source-type)) 'ok)
     ;; Signed → nat: error (per LRM §4.3: nat cannot hold negatives)
     ((or (int-type? source-type) (int-unbounded? source-type)
          (sbits-type? source-type)) 'error)
     (else 'error)))

   ;; Target is unbounded int — always ok if source is numeric
   ((int-unbounded? target-type)
    (cond
     ((or (nat-type? source-type) (int-type? source-type)
          (nat-unbounded? source-type) (int-unbounded? source-type)
          (bits-type? source-type) (sbits-type? source-type)) 'ok)
     ;; Per manual §4.3: bool → int requires explicit b2i().
     (else 'error)))

   ;; Target is checked (nat/int) — source can be any numeric
   ;; bits/nat are mutual subtypes (same values), so bits→nat is checked
   ((or (nat-type? target-type) (int-type? target-type))
    (cond
     ((subtype? source-type target-type) 'ok)
     ((or (nat-type? source-type) (int-type? source-type)
          (bits-type? source-type) (sbits-type? source-type)) 'checked)
     ;; Per manual §4.3: bool → int requires explicit b2i().
     (else 'error)))

   ;; Target is ring (bits/sbits) — truncate from any numeric
   ;; bits/nat are mutual subtypes, so nat→bits is truncating
   ((or (bits-type? target-type) (sbits-type? target-type))
    (cond
     ((subtype? source-type target-type) 'ok)
     ((or (bits-type? source-type) (sbits-type? source-type)
          (nat-type? source-type) (int-type? source-type)) 'truncating)
     ;; Per manual §4.3: bool → bits requires explicit b2i().
     (else 'error)))

   ;; Bool: only bool := bool is ok.
   ;; Per manual §4.3: "Bool is not implicitly assignable to or
   ;; from integer.  Use b2i()/i2b() explicitly."
   ((bool-type? source-type)
    (cond
     ((bool-type? target-type) 'ok)
     (else 'error)))

   ;; String type — string := string is ok, int := string is error
   ;; Per manual: integer is assignable to string (decimal representation)
   ((string-type? target-type)
    (cond
     ((string-type? source-type) 'ok)
     ((or (nat-type? source-type) (int-type? source-type)
          (nat-unbounded? source-type) (int-unbounded? source-type)
          (bits-type? source-type) (sbits-type? source-type)) 'coerce)
     (else 'error)))

   ;; Array types: element-wise compatibility
   ;; Use explicit tag check (not array-t? predicate) to avoid
   ;; conflicts with cspc's restored predicates in setup.scm.
   ((and (eq? (type-tag target-type) 'array-type)
         (eq? (type-tag source-type) 'array-type))
    (if (and (equal? (array-lo target-type) (array-lo source-type))
             (equal? (array-hi target-type) (array-hi source-type)))
        (assignment-compat (array-elem-type target-type)
                           (array-elem-type source-type))
        'error))

   ;; Record types: field-wise compatibility
   ((and (eq? (type-tag target-type) 'record-type)
         (eq? (type-tag source-type) 'record-type))
    (let ((tf (record-fields target-type))
          (sf (record-fields source-type)))
      (if (not (= (length tf) (length sf)))
          'error
          (let loop ((tfs tf) (sfs sf) (worst 'ok))
            (if (null? tfs) worst
                (let ((fc (assignment-compat (field-type (car tfs))
                                             (field-type (car sfs)))))
                  (if (eq? fc 'error) 'error
                      (loop (cdr tfs) (cdr sfs)
                            (if (memq fc '(checked truncating coerce))
                                fc worst)))))))))

   ;; Set types: base type must match exactly
   ((and (eq? (type-tag target-type) 'set-type)
         (eq? (type-tag source-type) 'set-type))
    (if (type-equal? (set-base-type target-type) (set-base-type source-type))
        'ok
        'error))

   ;; Set := integer — set operations lower to bitmask arithmetic,
   ;; producing integer results. These are assignable to the set type
   ;; since the integer IS the set's bitmask representation.
   ((and (eq? (type-tag target-type) 'set-type)
         (integer-type? source-type))
    'ok)

   ;; Integer := set — reading a set as its bitmask integer
   ((and (integer-type? target-type)
         (eq? (type-tag source-type) 'set-type))
    'ok)

   ;; Everything else
   (else 'error)))

;; Check if a type is in the "checked" family (nat/int, bounded or unbounded)
(define (checked-family? t)
  (or (nat-type? t) (int-type? t) (nat-unbounded? t) (int-unbounded? t)))

;; Check if a type is in the "ring" family (bits/sbits)
(define (ring-family? t)
  (or (bits-type? t) (sbits-type? t)))


;; Portable string-join (in case not provided by the Scheme)
(define (string-join strs sep)
  (if (null? strs) ""
      (let loop ((rest (cdr strs)) (acc (car strs)))
        (if (null? rest) acc
            (loop (cdr rest)
                  (string-append acc sep (car rest)))))))

;; Portable format (minimal, for type->string diagnostics)
;; Uses stringify (mscheme built-in) for non-string values.
(define (format fmt . args)
  (let loop ((i 0) (args args) (acc '()))
    (cond
     ((>= i (string-length fmt))
      (apply string-append (reverse acc)))
     ((and (< (+ i 1) (string-length fmt))
           (char=? (string-ref fmt i) #\~)
           (char=? (string-ref fmt (+ i 1)) #\a))
      (loop (+ i 2) (cdr args)
            (cons (let ((v (car args)))
                    (cond ((string? v) v)
                          ((number? v) (number->string v))
                          ((symbol? v) (symbol->string v))
                          (else (stringify v))))
                  acc)))
     (else
      (loop (+ i 1) args
            (cons (string (string-ref fmt i)) acc))))))
