;; cast3c-records.scm — Record, enum, and pack/unpack compilation
;;
;; Records compile to packed Word.T values, reusing cspc's pack.scm
;; and structs.scm infrastructure:
;;   - Field access (x.field) → shift + mask
;;   - Field assign (x.field := e) → mask + or + shift
;;   - pack(record) → combine fields with shifts and or
;;   - unpack(word) → extract fields with shifts and masks
;;
;; Enums compile to integer constants via the represents encoding.
;;
;; April 15, 2026 — Agent D

;; ===================================================================
;; 1. Record type compilation
;; ===================================================================

;; A CHP-3 record type:
;;   (record-type (field "sign" (bits-type (int-lit 1)))
;;                (field "exp"  (bits-type (int-lit 8)))
;;                (field "mant" (bits-type (int-lit 23))))
;;
;; Compiles to a cspc structure declaration:
;;   (structdecl "fp_ieee_fields"
;;     (decl1 (id sign) (integer #f #f 1 ()) none ())
;;     (decl1 (id exp)  (integer #f #f 8 ()) none ())
;;     (decl1 (id mant) (integer #f #f 23 ()) none ()))
;;
;; The struct packing is MSB-first: first field at highest bits.
;; Total width = sum of field widths.
;; For a record value stored in Word.T:
;;   sign at bits [31:31], exp at bits [30:23], mant at bits [22:0]

(define (cast3c-compile-record-type name fields)
  ;; fields: list of (field "name" type) from parser
  ;; Returns: cspc structdecl S-expression
  (let ((cspc-fields
         (map (lambda (f)
                (if (and (pair? f) (eq? (car f) 'field))
                    (list 'decl1
                          (list 'id (string->symbol (cadr f)))
                          (cast3c-convert-type (caddr f))
                          'none
                          '())
                    f))
              fields)))
    (cons 'structdecl (cons name cspc-fields))))


;; Compute the bit layout of a record's fields.
;; Returns list of (field-name offset width) triples, MSB-first.
(define (cast3c-record-field-layout fields)
  (let* ((widths (map (lambda (f)
                        (if (and (pair? f) (eq? (car f) 'field))
                            (cast3c-type-bit-width-expr (caddr f))
                            0))
                      fields))
         (total (apply + widths)))
    ;; MSB-first: first field starts at (total - width0)
    (let loop ((fs fields) (ws widths) (offset total) (result '()))
      (if (null? fs)
          (reverse result)
          (let* ((w (car ws))
                 (new-offset (- offset w))
                 (name (if (and (pair? (car fs)) (eq? (caar fs) 'field))
                           (cadr (car fs))
                           "?")))
            (loop (cdr fs) (cdr ws) new-offset
                  (cons (list name new-offset w) result)))))))


;; Get bit width from a CHP-3 type expression.
(define (cast3c-type-bit-width-expr ty)
  (cond
    ((not (pair? ty)) 32)
    ((eq? (car ty) 'bits-type)
     (let ((w (cadr ty)))
       (if (and (pair? w) (eq? (car w) 'int-lit)) (cadr w)
           (if (number? w) w 32))))
    ((eq? (car ty) 'nat-sugar-type)
     (let ((w (cadr ty)))
       (if (and (pair? w) (eq? (car w) 'int-lit)) (cadr w)
           (if (number? w) w 32))))
    ((eq? (car ty) 'bool-type) 1)
    (else 32)))


;; ===================================================================
;; 2. Field access compilation
;; ===================================================================

;; x.field → Word.And(Word.RightShift(x, offset), mask)
;; where offset and mask come from the field layout.

(define (cast3c-compile-field-access base-m3 field-name layout)
  ;; layout: list of (name offset width) from cast3c-record-field-layout
  (let ((entry (assoc field-name layout)))
    (if entry
        (let* ((offset (cadr entry))
               (width (caddr entry))
               (mask (- (expt 2 width) 1)))
          (if (= offset 0)
              (string-append "Word.And(" base-m3 ", "
                             (number->string mask) ")")
              (string-append "Word.And(Word.RightShift(" base-m3 ", "
                             (number->string offset) "), "
                             (number->string mask) ")")))
        (string-append "(* unknown field: " field-name " *) 0"))))


;; x.field := e → Word.Or(Word.And(x, NOT(mask << offset)),
;;                         Word.LeftShift(Word.And(e, mask), offset))

(define (cast3c-compile-field-assign base-m3 field-name val-m3 layout)
  (let ((entry (assoc field-name layout)))
    (if entry
        (let* ((offset (cadr entry))
               (width (caddr entry))
               (mask (- (expt 2 width) 1))
               (shifted-mask (string-append "Word.LeftShift("
                                            (number->string mask) ", "
                                            (number->string offset) ")")))
          (string-append "Word.Or(Word.And(" base-m3 ", Word.Not("
                         shifted-mask ")), Word.LeftShift(Word.And("
                         val-m3 ", " (number->string mask) "), "
                         (number->string offset) "))"))
        (string-append "(* unknown field: " field-name " *) " base-m3))))


;; ===================================================================
;; 3. Pack/unpack compilation
;; ===================================================================

;; pack(record) → combine fields with shifts and OR.
;; Given a record variable whose fields have been set individually,
;; pack produces a single Word.T value.
;;
;; pack({sign=s, exp=e, mant=m}) where layout is:
;;   sign at [31:31], exp at [30:23], mant at [22:0]
;; →
;;   Word.Or(Word.Or(
;;     Word.LeftShift(Word.And(s, 1), 31),
;;     Word.LeftShift(Word.And(e, 255), 23)),
;;     Word.And(m, 8388607))

(define (cast3c-compile-pack base-m3 layout)
  ;; base-m3: M3 expression for the record variable (e.g., "frame.rf")
  ;; layout: field layout from cast3c-record-field-layout
  ;; Returns M3 expression that packs the fields
  (let ((terms
         (map (lambda (fl)
                (let* ((name (car fl))
                       (offset (cadr fl))
                       (width (caddr fl))
                       (mask (- (expt 2 width) 1))
                       (field-expr (string-append base-m3 "."
                                                  (cast3c-m3-ident name))))
                  (if (= offset 0)
                      (string-append "Word.And(" field-expr ", "
                                     (number->string mask) ")")
                      (string-append "Word.LeftShift(Word.And(" field-expr ", "
                                     (number->string mask) "), "
                                     (number->string offset) ")"))))
              layout)))
    ;; Fold with Word.Or
    (if (null? terms) "0"
        (let loop ((rest (cdr terms)) (result (car terms)))
          (if (null? rest) result
              (loop (cdr rest)
                    (string-append "Word.Or(" result ", " (car rest) ")")))))))


;; unpack(word) → extract each field into a record variable.
;; Generates a sequence of field assignments:
;;   rf.sign := Word.And(Word.RightShift(w, 31), 1);
;;   rf.exp  := Word.And(Word.RightShift(w, 23), 255);
;;   rf.mant := Word.And(w, 8388607);

(define (cast3c-compile-unpack target-m3 source-m3 layout)
  ;; Returns a list of M3 assignment strings
  (map (lambda (fl)
         (let* ((name (car fl))
                (offset (cadr fl))
                (width (caddr fl))
                (mask (- (expt 2 width) 1))
                (field-lhs (string-append target-m3 "."
                                          (cast3c-m3-ident name))))
           (string-append field-lhs " := "
                          (if (= offset 0)
                              (string-append "Word.And(" source-m3 ", "
                                             (number->string mask) ")")
                              (string-append "Word.And(Word.RightShift("
                                             source-m3 ", "
                                             (number->string offset) "), "
                                             (number->string mask) ")"))
                          ";\n")))
       layout))


;; ===================================================================
;; 4. Enum compilation
;; ===================================================================

;; CHP-3 enum with explicit representation:
;;   (enum-type "ADD" "SUB" "AND" "OR")
;;   (represents-type (named-type "alu_op")
;;     (encoding-explicit ("ADD" 0) ("SUB" 1) ("AND" 2) ("OR" 3)))
;;
;; Compiles to M3 constants:
;;   CONST ADD = 0; SUB = 1; AND = 2; OR = 3;
;;
;; In the adapter, enum values in expressions are replaced by their
;; integer encoding.

(define (cast3c-extract-enum-encodings sexp)
  ;; Walk the S-expression and collect represents-type with encoding-explicit.
  ;; Returns alist of (enum-value-name . integer-value).
  (define encodings '())
  (define (walk node)
    (cond
      ((not (pair? node)) #f)
      ((eq? (car node) 'encoding-explicit)
       (for-each (lambda (pair)
                   (if (and (pair? pair) (string? (car pair)) (number? (cadr pair)))
                       (set! encodings (cons (cons (car pair) (cadr pair)) encodings))))
                 (cdr node)))
      (else
       (for-each (lambda (child) (if (pair? child) (walk child)))
                 (cdr node)))))
  (walk sexp)
  (reverse encodings))


;; Generate M3 CONST declarations for enum values.
(define (cast3c-compile-enum-consts encodings)
  ;; encodings: alist of (name . value) from extract-enum-encodings
  (apply string-append
         (map (lambda (e)
                (string-append "CONST " (cast3c-m3-ident (car e))
                               " = " (number->string (cdr e)) ";\n"))
              encodings)))


(display "cast3c-records.scm loaded.")
(newline)
