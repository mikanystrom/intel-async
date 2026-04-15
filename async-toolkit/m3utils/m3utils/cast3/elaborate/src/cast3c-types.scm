;; cast3c-types.scm — CHP-3 to cspc type mapping
;;
;; Maps CHP-3 types to cspc's internal type representation.
;;
;; cspc integer type format:
;;   (integer const? signed? width constraints)
;;     const?      — #t if compile-time constant, #f if mutable
;;     signed?     — #t for signed, #f for unsigned
;;     width       — bit width (bigint), or () for unbounded
;;     constraints — () in standard cspc; we store (lo hi checked?)
;;                   for CHP-3 checked subranges
;;
;; CHP-3 type semantics:
;;   bits[W]       — unchecked unsigned, wraps on overflow (mask low W bits)
;;   sbits[W]      — unchecked signed, wraps (two's complement)
;;   nat[lo..hi]   — CHECKED unsigned subrange, overflow is runtime error
;;   int[lo..hi]   — CHECKED signed subrange, overflow is runtime error
;;   nat[W] sugar  — shorthand for nat[0..2^W-1], checked
;;   bool          — boolean (1 bit)
;;
;; At the cspc level, checked and unchecked types both use (integer ...)
;; with the same width.  The difference is in code generation:
;;   - Unchecked: emit mask-and-wrap (Word.And(result, mask))
;;   - Checked:   emit range check (IF result < lo OR result > hi THEN error)
;;
;; The constraints field carries (lo hi checked?) to distinguish them.
;;
;; April 15, 2026 — Agent D

;; ===================================================================
;; Type constructors
;; ===================================================================

;; Unchecked unsigned: bits[W]
;; Same semantics as cspc's int(W) — overflow wraps silently.
(define (make-bits-type width)
  (list 'integer #f #f width '()))

;; Unchecked signed: sbits[W]
;; Same semantics as cspc's sint(W) — two's complement wrap.
(define (make-sbits-type width)
  (list 'integer #f #t width '()))

;; Checked unsigned subrange: nat[lo..hi]
;; Overflow is a runtime error.  Width computed from range.
;; Constraints carry (lo hi #t) where #t = checked.
(define (make-nat-range-type lo hi)
  (let ((width (if (and (number? lo) (number? hi))
                   (max 1 (ceiling-log2-safe (+ hi 1)))
                   '())))
    (list 'integer #f #f width (list lo hi #t))))

;; Checked signed subrange: int[lo..hi]
;; Overflow is a runtime error.
(define (make-int-range-type lo hi)
  (let ((width (if (and (number? lo) (number? hi))
                   (max 1 (+ 1 (ceiling-log2-safe
                                (+ 1 (max (abs lo) (abs hi))))))
                   '())))
    (list 'integer #f #t width (list lo hi #t))))

;; Sugar: nat[W] = nat[0..2^W-1]
;; This is the common case: nat[8] = nat[0..255].
;; Technically checked, but the range matches the full width,
;; so at runtime it behaves like bits[W] for non-negative values.
(define (make-nat-sugar-type width)
  (let ((hi (- (expt 2 width) 1)))
    (list 'integer #f #f width (list 0 hi #t))))

;; Boolean
(define (make-bool-type)
  '(boolean #f))

;; Constant boolean
(define (make-const-bool-type)
  '(boolean #t))

;; Unbounded integer (infinite precision)
(define (make-unbounded-nat-type)
  '(integer #f #f () ()))

(define (make-unbounded-int-type)
  '(integer #f #t () ()))

;; Helper: ceiling of log2(n), safe for n <= 0
(define (ceiling-log2-safe n)
  (if (<= n 1) 1
      (let loop ((bits 0) (val 1))
        (if (>= val n) bits
            (loop (+ bits 1) (* val 2))))))


;; ===================================================================
;; Type predicates
;; ===================================================================

;; Is this a checked (subrange) type?
;; Returns #t if the constraints field has the checked? flag.
(define (checked-type? ty)
  (and (pair? ty)
       (eq? (car ty) 'integer)
       (let ((constraints (list-ref-safe ty 4)))
         (and (pair? constraints)
              (>= (length constraints) 3)
              (list-ref constraints 2)))))

;; Get the check bounds for a checked type.
;; Returns (lo hi) or #f if not checked.
(define (get-check-bounds ty)
  (if (checked-type? ty)
      (let ((constraints (list-ref-safe ty 4)))
        (list (car constraints) (cadr constraints)))
      #f))

;; Safe list-ref that returns '() for out-of-range
(define (list-ref-safe lst n)
  (if (or (null? lst) (< n 0)) '()
      (if (= n 0) (car lst)
          (if (null? (cdr lst)) '()
              (list-ref-safe (cdr lst) (- n 1))))))


;; ===================================================================
;; Type conversion: CHP-3 S-expression → cspc type
;; ===================================================================

;; Main entry point: convert a CHP-3 type expression to cspc format.
(define (chp3-type-to-cspc ty)
  (cond
    ((not (pair? ty)) ty)

    ;; nat[W] sugar: (nat-sugar-type (int-lit W))
    ((eq? (car ty) 'nat-sugar-type)
     (let ((width (extract-int-lit (cadr ty))))
       (if width
           (make-nat-sugar-type width)
           (make-unbounded-nat-type))))

    ;; bits[W]: (bits-type (int-lit W))
    ((eq? (car ty) 'bits-type)
     (let ((width (extract-int-lit (cadr ty))))
       (if width
           (make-bits-type width)
           (make-unbounded-nat-type))))

    ;; sbits[W]: (sbits-type (int-lit W))
    ((eq? (car ty) 'sbits-type)
     (let ((width (extract-int-lit (cadr ty))))
       (if width
           (make-sbits-type width)
           (make-unbounded-int-type))))

    ;; nat[lo..hi]: (nat-type lo hi)
    ((eq? (car ty) 'nat-type)
     (let ((lo (extract-value (cadr ty)))
           (hi (extract-value (caddr ty))))
       (if (and (number? lo) (number? hi))
           (make-nat-range-type lo hi)
           (make-unbounded-nat-type))))

    ;; int[lo..hi]: (int-type lo hi)
    ((eq? (car ty) 'int-type)
     (let ((lo (extract-value (cadr ty)))
           (hi (extract-value (caddr ty))))
       (if (and (number? lo) (number? hi))
           (make-int-range-type lo hi)
           (make-unbounded-int-type))))

    ;; bool: (bool-type)
    ((eq? (car ty) 'bool-type)
     (make-bool-type))

    ;; Unbounded
    ((eq? (car ty) 'nat-unbounded)
     (make-unbounded-nat-type))
    ((eq? (car ty) 'int-unbounded)
     (make-unbounded-int-type))

    ;; Named/qualified types: resolved by elaborator
    ((eq? (car ty) 'named-type)
     (make-unbounded-nat-type))
    ((eq? (car ty) 'qualified-type)
     (make-unbounded-nat-type))

    ;; Record → structure
    ((eq? (car ty) 'record-type)
     (let ((fields (map (lambda (f)
                          (if (and (pair? f) (eq? (car f) 'field))
                              (list 'decl1
                                    (list 'id (string->symbol (cadr f)))
                                    (chp3-type-to-cspc (caddr f))
                                    'none
                                    '())
                              f))
                        (cdr ty))))
       (list 'structure #f 'anon fields)))

    ;; Array
    ((eq? (car ty) 'array-type)
     (list 'array
           (list 'range
                 (extract-value (cadr ty))
                 (extract-value (caddr ty)))
           (chp3-type-to-cspc (cadddr ty))))

    ;; Default
    (else ty)))

;; Extract an integer literal value from (int-lit N) or a bare number.
(define (extract-int-lit expr)
  (cond
    ((number? expr) expr)
    ((and (pair? expr) (eq? (car expr) 'int-lit)
          (> (length expr) 1))
     (cadr expr))
    (else #f)))

;; Extract a value from an expression (int-lit, ident, or bare number).
(define (extract-value expr)
  (cond
    ((number? expr) expr)
    ((and (pair? expr) (eq? (car expr) 'int-lit))
     (cadr expr))
    (else expr)))


;; ===================================================================
;; Interval seeding for CHP-3 checked types
;; ===================================================================

;; cspc's interval.scm uses get-type-range to convert a type to a
;; range [lo, hi].  For standard cspc types, it computes the range
;; from width and signedness.  For CHP-3 checked types, we can
;; provide exact bounds.
;;
;; This function can be used as a replacement for get-type-range
;; that handles CHP-3's constraints field:
;;
;;   Original:  (get-type-range '(integer #f #f 8 ()))
;;              → range [0, 255]  (from width 8, unsigned)
;;
;;   Extended:  (get-type-range '(integer #f #f 8 (0 255 #t)))
;;              → range [0, 255]  (from explicit bounds)
;;
;;   Subrange:  (get-type-range '(integer #f #f 7 (10 100 #t)))
;;              → range [10, 100]  (from explicit bounds, tighter than width)

;; Note: this is designed to work WITH cspc's existing get-type-range.
;; cspc reads (cadddr ty) for width and (caddr ty) for signedness,
;; which are in positions 3 and 2 of our type.  The constraints in
;; position 4 are ignored by cspc's code.  Our extension reads
;; position 4 to get tighter bounds when available.

(define (chp3-get-type-range ty)
  ;; If the type has explicit checked bounds, use them.
  (let ((constraints (list-ref-safe ty 4)))
    (if (and (pair? constraints)
             (>= (length constraints) 2)
             (number? (car constraints))
             (number? (cadr constraints)))
        ;; Use explicit bounds — tighter than width-based range
        (list 'range (car constraints) (cadr constraints))
        ;; Fall back to cspc's width-based range computation
        #f)))


(display "cast3c-types.scm loaded.")
(newline)
