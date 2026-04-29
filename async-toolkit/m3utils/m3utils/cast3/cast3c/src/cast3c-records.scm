;; cast3c-records.scm — Record and enum type compilation for cast3c
;;
;; Phase E: Compile CHP-3 record types to packed Word.T values with
;; shift+mask field access, and enum types to integer constants.
;;
;; Record types like:
;;   rtype_fields = structure(op : opfield; rs : regidx; ...)
;; compile to packed Word.T values.  Field access is Word.Extract;
;; field assignment is mask+shift+or.
;;
;; Enum types like:
;;   opcode_enum = {OP_SPECIAL, OP_REGIMM, OP_J, ...}
;; with a `represents` encoding compile to integer constants.
;;
;; April 15, 2026 — Agent D

;; ===================================================================
;; 0. Array-type normalization
;; ===================================================================
;;
;; The parser emits two formats for array types:
;;   NEW: (array-type (subrange-type lo hi) elem-type) — 2 children
;;   OLD: (array-type lo hi elem-type) — 3 children (elaborated output)
;; This helper normalizes both to (lo hi elem) for downstream use.

(define (array-type-bounds ty)
  ;; Returns (lo hi elem) regardless of format
  (let ((first-child (cadr ty)))
    (if (and (pair? first-child) (eq? (car first-child) 'subrange-type))
        ;; New format: (array-type (subrange-type lo hi) elem)
        (list (cadr first-child) (caddr first-child) (caddr ty))
        ;; Old format: (array-type lo hi elem)
        (list (cadr ty) (caddr ty) (cadddr ty)))))


;; ===================================================================
;; 1. Record type registry
;; ===================================================================

;; Global table of record types.
;; Each entry: (name . ((field-name offset width) ...))
;;
;; Default packing convention: MSB-first by declaration order.  The
;; first field in the record occupies the most-significant bits, the
;; last field occupies the least-significant bits.  This matches the
;; FCSP manual (section 5.2.8): "Structures are packed into higher-
;; order bits first, lower-order bits later."  It also matches the
;; standard hardware bit-field layout for instruction encodings
;; (MIPS R-type: op at [31:26], fn at [5:0], first field at MSB).
(define *cast3c-record-types* '())

;; Register a record type from its S-expression.
;;
;; Input formats:
;;   (record-type
;;     (field "op" (bits-type (int-lit 6)))
;;     (field "rs" (bits-type (int-lit 5)))
;;     ...)
;;
;; Or with named types (resolved to widths via the type table):
;;   (record-type
;;     (field "op" (named-type "opfield"))
;;     (field "rs" (named-type "regidx"))
;;     ...)
;;
;; Optional explicit bit positions (represents-style extension, for
;; forward compatibility with future CHP-3 syntax):
;;   (record-type
;;     (field "op" (bits-type (int-lit 6)) (position 26))
;;     (field "fn" (bits-type (int-lit 6)) (position 0))
;;     ...)
;; where (position OFFSET) gives the LSB of the field.  When any
;; field carries an explicit position, ALL fields must, and the
;; layout is taken directly from those annotations.  Otherwise the
;; default MSB-first packing is used.
;;
;; Named types are resolved via *cast3c-type-widths* (populated during
;; type-def processing).
(define (cast3c-register-record-type! name fields-sexp)
  (let* ((fields (filter (lambda (f)
                           (and (pair? f) (eq? (car f) 'field)))
                         fields-sexp))
         (layout (cast3c-compute-layout fields))
         (entry (cons name layout)))
    (set! *cast3c-record-types*
          (cons entry
                (filter (lambda (e) (not (equal? (car e) name)))
                        *cast3c-record-types*)))
    (let ((total (cast3c-record-total-width name)))
      (display (string-append "cast3c-records: registered record '"
                              name "' (" (number->string (length layout))
                              " fields, " (number->string total) " bits)"))
      (newline))
    entry))

;; Extract an explicit bit position from a field sexp if present.
;; Returns the LSB offset (integer) or #f if the field has no
;; explicit position annotation.
;;
;; Field sexp forms accepted:
;;   (field "name" type-expr)                          → #f
;;   (field "name" type-expr (position N))             → N
;;   (field "name" type-expr (bits HI LO))             → LO
(define (cast3c-field-explicit-position field)
  (let loop ((rest (cdddr field)))
    (cond
      ((null? rest) #f)
      ((not (pair? (car rest))) (loop (cdr rest)))
      ((eq? (caar rest) 'position)
       (let ((n (cadar rest)))
         (if (and (pair? n) (eq? (car n) 'int-lit))
             (cadr n) n)))
      ((eq? (caar rest) 'bits)
       ;; (bits HI LO) — LO is the LSB offset
       (let ((lo (caddar rest)))
         (if (and (pair? lo) (eq? (car lo) 'int-lit))
             (cadr lo) lo)))
      (else (loop (cdr rest))))))

;; Compute field layout from a list of (field "name" type-expr ...) nodes.
;; Returns ((field-name offset width) ...).
;;
;; Behavior:
;;   1. If ANY field has an explicit (position N) annotation, ALL
;;      fields must have one — the layout is read directly from
;;      those annotations.
;;   2. Otherwise, default to MSB-first packing: the first field
;;      occupies the highest bits, the last field occupies bit 0.
;;      This matches the FCSP manual (higher-order bits first for
;;      fields) — see section 5.2.8 of csp/doc/csp/csp.tex.
(define (cast3c-compute-layout fields)
  (let* ((widths (map (lambda (f)
                        (cast3c-resolve-type-width (caddr f)))
                      fields))
         (positions (map cast3c-field-explicit-position fields))
         (any-explicit? (exists (lambda (p) p) positions))
         (all-explicit? (forall (lambda (p) p) positions)))
    (cond
      ;; Some fields have explicit positions but not all — error
      ((and any-explicit? (not all-explicit?))
       (display "cast3c-records: ERROR — partial explicit positions;")
       (display " either all fields must have (position N) or none")
       (newline)
       (cast3c-default-msb-layout fields widths))

      ;; All fields have explicit positions — use them
      (all-explicit?
       (map (lambda (f pos width)
              (list (cadr f) pos width))
            fields positions widths))

      ;; Default: MSB-first by declaration order (FCSP convention)
      (else
       (cast3c-default-msb-layout fields widths)))))

;; Default MSB-first layout: first field at highest bits, matching
;; FCSP's "structures are packed into higher-order bits first" rule.
;; (forall/exists come from cspc's higher-order.scm.)
(define (cast3c-default-msb-layout fields widths)
  (let ((total (apply + widths)))
    (let loop ((fs fields) (ws widths) (offset total) (acc '()))
      (if (null? fs)
          (reverse acc)
          (let* ((f (car fs))
                 (fname (cadr f))
                 (width (car ws))
                 (field-offset (- offset width)))
            (loop (cdr fs) (cdr ws) field-offset
                  (cons (list fname field-offset width) acc)))))))

;; Find a record type that contains a given field name.
;; Searches all registered record types.  Returns the record name or #f.
(define (cast3c-find-record-with-field field-name)
  (let loop ((recs *cast3c-record-types*))
    (if (null? recs)
        #f
        (let* ((rec (car recs))
               (rec-name (car rec))
               (fields (cdr rec)))
          (if (assoc field-name fields)
              rec-name
              (loop (cdr recs)))))))

;; Total width of a record type.
(define (cast3c-record-total-width name)
  (let ((entry (assoc name *cast3c-record-types*)))
    (if entry
        (let ((fields (cdr entry)))
          (if (null? fields)
              0
              ;; Max of (offset + width) across all fields
              (apply max (map (lambda (f) (+ (cadr f) (caddr f))) fields))))
        0)))

;; Look up a field in a record type.
;; Returns (field-name offset width) or #f.
(define (cast3c-record-field-info record-name field-name)
  (let ((entry (assoc record-name *cast3c-record-types*)))
    (if entry
        (let loop ((fields (cdr entry)))
          (cond
            ((null? fields) #f)
            ((equal? (caar fields) field-name)
             (car fields))
            (else (loop (cdr fields)))))
        #f)))

;; Get all field names for a record type.
(define (cast3c-record-field-names record-name)
  (let ((entry (assoc record-name *cast3c-record-types*)))
    (if entry
        (map car (cdr entry))
        '())))


;; ===================================================================
;; 2. Type width resolution
;; ===================================================================

;; Table mapping type names to their bit widths.
;; Populated from type-def processing; used by record layout computation.
(define *cast3c-type-widths* '())

(define (cast3c-register-type-width! name width)
  (set! *cast3c-type-widths*
        (cons (cons name width)
              (filter (lambda (e) (not (equal? (car e) name)))
                      *cast3c-type-widths*))))

;; Table mapping type names to their underlying raw type S-expression.
;; Needed by the type intrinsics (first, last, bitsize, ...) to unwrap
;; named types (type word = bits[32]) back to their structural form.
(define *cast3c-type-defs-table* '())

(define (cast3c-register-type-def! name ty-sexp)
  (set! *cast3c-type-defs-table*
        (cons (cons name ty-sexp)
              (filter (lambda (e) (not (equal? (car e) name)))
                      *cast3c-type-defs-table*))))

(define (cast3c-lookup-type-def name)
  (let ((p (assoc name *cast3c-type-defs-table*)))
    (if p (cdr p) #f)))

;; Evaluate a constant expression (for type widths).
;; Handles int-lit, ident (from *cast3c-constants*), div, mul, add, sub, exp.
(define (cast3c-eval-const-expr expr)
  (cond
    ((number? expr) expr)
    ((not (pair? expr)) #f)
    ((eq? (car expr) 'int-lit) (cadr expr))
    ((eq? (car expr) 'hex-lit) (cadr expr))
    ((eq? (car expr) 'ident)
     (let* ((name (if (symbol? (cadr expr))
                      (symbol->string (cadr expr))
                      (cadr expr)))
            (c (assoc name *cast3c-constants*)))
       (if (and c (number? (cdr c))) (cdr c)
           ;; Try type-width table
           (let ((w (assoc name *cast3c-type-widths*)))
             (if w (cdr w) #f)))))
    ((memq (car expr) '(div add sub mul exp))
     (let ((a (cast3c-eval-const-expr (cadr expr)))
           (b (cast3c-eval-const-expr (caddr expr))))
       (if (and (number? a) (number? b))
           (case (car expr)
             ((div) (quotient a b))
             ((add) (+ a b))
             ((sub) (- a b))
             ((mul) (* a b))
             ((exp) (expt a b))
             (else #f))
           #f)))
    (else #f)))

;; Resolve the bit width of a type expression.
;; Works on raw CHP-3 type S-expressions (before adapter conversion).
(define (cast3c-resolve-type-width ty)
  (cond
    ((not (pair? ty)) 32)

    ;; bits[N]: (bits-type (int-lit N)) or (bits-type expr)
    ((eq? (car ty) 'bits-type)
     (let ((w (cadr ty)))
       (cond ((and (pair? w) (eq? (car w) 'int-lit)) (cadr w))
             ((number? w) w)
             (else (let ((ev (cast3c-eval-const-expr w)))
                     (if (number? ev) ev 32))))))

    ;; sbits[N]: (sbits-type (int-lit N))
    ((eq? (car ty) 'sbits-type)
     (if (and (pair? (cadr ty)) (eq? (car (cadr ty)) 'int-lit))
         (cadr (cadr ty))
         (if (number? (cadr ty)) (cadr ty) 32)))

    ;; nat[N]: (nat-sugar-type (int-lit N))
    ((eq? (car ty) 'nat-sugar-type)
     (if (and (pair? (cadr ty)) (eq? (car (cadr ty)) 'int-lit))
         (cadr (cadr ty))
         (if (number? (cadr ty)) (cadr ty) 32)))

    ;; nat[lo..hi]: (nat-type lo hi)
    ((eq? (car ty) 'nat-type)
     (let ((lo (if (and (pair? (cadr ty)) (eq? (car (cadr ty)) 'int-lit))
                   (cadr (cadr ty)) (cadr ty)))
           (hi (if (and (pair? (caddr ty)) (eq? (car (caddr ty)) 'int-lit))
                   (cadr (caddr ty)) (caddr ty))))
       (if (and (number? lo) (number? hi))
           (cast3c-ceiling-log2 (+ hi 1))
           32)))

    ;; int[lo..hi]: (int-type lo hi)
    ((eq? (car ty) 'int-type)
     (let ((lo (if (and (pair? (cadr ty)) (eq? (car (cadr ty)) 'int-lit))
                   (cadr (cadr ty)) (cadr ty)))
           (hi (if (and (pair? (caddr ty)) (eq? (car (caddr ty)) 'int-lit))
                   (cadr (caddr ty)) (caddr ty))))
       (if (and (number? lo) (number? hi))
           (cast3c-signed-width lo hi)
           32)))

    ;; bool: 1 bit
    ((eq? (car ty) 'bool-type) 1)

    ;; nil: 0 bits (synchronization-only channel)
    ((eq? (car ty) 'nil-type) 0)

    ;; string: not fixed-width
    ((eq? (car ty) 'string-type) -1)

    ;; Named type: look up in the type-widths table
    ;; Also handle (ident "name") — parser format for named types.
    ((memq (car ty) '(named-type ident))
     (let ((entry (assoc (cadr ty) *cast3c-type-widths*)))
       (if entry
           (cdr entry)
           ;; Try looking up in type-defs for resolution
           (let ((td (assoc (cadr ty) *cast3c-type-defs-table*)))
             (if td
                 (cast3c-resolve-type-width (cdr td))
                 (begin
                   (display (string-append "cast3c-records: warning — unknown type width for '"
                                           (cadr ty) "', assuming 32"))
                   (newline)
                   32))))))

    ;; Enum type: width is ceiling-log2 of the number of values
    ((eq? (car ty) 'enum-type)
     (let ((count (length (cdr ty))))
       (cast3c-ceiling-log2 count)))

    ;; Record type: sum of field widths
    ((eq? (car ty) 'record-type)
     (let ((fields (filter (lambda (f)
                             (and (pair? f) (eq? (car f) 'field)))
                           (cdr ty))))
       (apply + (map (lambda (f) (cast3c-resolve-type-width (caddr f)))
                     fields))))

    ;; Array type: element_width * length.
    ;; Handles both new format (array-type (subrange-type lo hi) elem)
    ;; and old format (array-type lo hi elem).
    ((eq? (car ty) 'array-type)
     (let* ((bounds (array-type-bounds ty))
            (lo-node (car bounds))
            (hi-node (cadr bounds))
            (elem    (caddr bounds))
            (lo (if (and (pair? lo-node) (eq? (car lo-node) 'int-lit))
                    (cadr lo-node) lo-node))
            (hi (if (and (pair? hi-node) (eq? (car hi-node) 'int-lit))
                    (cadr hi-node) hi-node))
            (elem-width (cast3c-resolve-type-width elem)))
       (if (and (number? lo) (number? hi) (number? elem-width))
           (* elem-width (+ 1 (- hi lo)))
           32)))

    (else 32)))


;; ===================================================================
;; 3. Enum type registry
;; ===================================================================

;; Global table of enum types.
;; Each entry: (name . ((value-name . integer) ...))
(define *cast3c-enum-types* '())

;; Register an enum type.
;; Input: name (string), values (list of strings), encoding info.
;;
;; Encoding can be:
;;   'ord    — sequential: 0, 1, 2, ...
;;   'onehot — one-hot: 1, 2, 4, 8, ...
;;   'gray   — gray code: 0, 1, 3, 2, 6, 7, 5, 4, ...
;;   alist   — explicit: (("VAL1" . 0) ("VAL2" . 5) ...)
(define (cast3c-register-enum-type! name values encoding)
  (let* ((value-map
          (cond
            ;; Explicit encoding: alist already provided
            ((and (pair? encoding) (pair? (car encoding))
                  (string? (caar encoding)))
             encoding)

            ;; Ordinal encoding
            ((eq? encoding 'ord)
             (let loop ((vs values) (i 0) (acc '()))
               (if (null? vs)
                   (reverse acc)
                   (loop (cdr vs) (+ i 1)
                         (cons (cons (car vs) i) acc)))))

            ;; One-hot encoding
            ((eq? encoding 'onehot)
             (let loop ((vs values) (i 0) (acc '()))
               (if (null? vs)
                   (reverse acc)
                   (loop (cdr vs) (+ i 1)
                         (cons (cons (car vs) (expt 2 i)) acc)))))

            ;; Gray code encoding
            ((eq? encoding 'gray)
             (let loop ((vs values) (i 0) (acc '()))
               (if (null? vs)
                   (reverse acc)
                   (let ((gray (cast3c-to-gray i)))
                     (loop (cdr vs) (+ i 1)
                           (cons (cons (car vs) gray) acc))))))

            ;; Default: ordinal
            (else
             (let loop ((vs values) (i 0) (acc '()))
               (if (null? vs)
                   (reverse acc)
                   (loop (cdr vs) (+ i 1)
                         (cons (cons (car vs) i) acc)))))))
         (entry (cons name value-map)))

    (set! *cast3c-enum-types*
          (cons entry
                (filter (lambda (e) (not (equal? (car e) name)))
                        *cast3c-enum-types*)))

    (display (string-append "cast3c-records: registered enum '"
                            name "' (" (number->string (length value-map))
                            " values, encoding="
                            (cond ((eq? encoding 'ord) "ord")
                                  ((eq? encoding 'onehot) "onehot")
                                  ((eq? encoding 'gray) "gray")
                                  (else "explicit"))
                            ")"))
    (newline)
    entry))

;; Gray code: n XOR (n >> 1)
(define (cast3c-to-gray n)
  (let ((half (quotient n 2)))
    (if (even? (+ n half))
        ;; XOR via arithmetic: works for small integers
        ;; n XOR (n >> 1)
        (cast3c-bitwise-xor n half)
        (cast3c-bitwise-xor n half))))

;; Simple bitwise XOR for non-negative integers.
(define (cast3c-bitwise-xor a b)
  (if (and (= a 0) (= b 0))
      0
      (+ (* 2 (cast3c-bitwise-xor (quotient a 2) (quotient b 2)))
         (if (= (remainder a 2) (remainder b 2)) 0 1))))

;; Look up the integer value of an enum constant.
;; Returns the integer or #f if not found.
(define (cast3c-enum-lookup enum-name value-name)
  (let ((entry (assoc enum-name *cast3c-enum-types*)))
    (if entry
        (let ((val-entry (assoc value-name (cdr entry))))
          (if val-entry
              (cdr val-entry)
              #f))
        #f)))

;; Get the bit width needed for an enum type.
(define (cast3c-enum-width enum-name)
  (let ((entry (assoc enum-name *cast3c-enum-types*)))
    (if entry
        (let* ((values (cdr entry))
               (max-val (apply max (map cdr values))))
          (cast3c-ceiling-log2 (+ max-val 1)))
        0)))


;; ===================================================================
;; 4. M3 code generation for field access
;; ===================================================================

;; Generate M3 expression for reading a field from a packed record.
;; base-expr: M3 expression string for the record value
;; record-name: string, the record type name
;; field-name: string, the field name
;; Returns: "Word.Extract(<base>, <offset>, <width>)"
(define (cast3c-field-access-m3 base-expr record-name field-name)
  (let ((info (cast3c-record-field-info record-name field-name)))
    (if info
        (let ((offset (cadr info))
              (width (caddr info)))
          (string-append "Word.Extract("
                         base-expr ", "
                         (number->string offset) ", "
                         (number->string width) ")"))
        (begin
          (display (string-append "cast3c-records: warning — unknown field '"
                                  field-name "' in record '" record-name "'"))
          (newline)
          (string-append "(*?field:" field-name "*)")))))

;; Generate M3 expression for writing a field in a packed record.
;; base-expr: M3 expression for the current record value
;; record-name: string, the record type name
;; field-name: string, the field name
;; value-expr: M3 expression for the new field value
;; Returns: "Word.Insert(<base>, <value>, <offset>, <width>)"
(define (cast3c-field-assign-m3 base-expr record-name field-name value-expr)
  (let ((info (cast3c-record-field-info record-name field-name)))
    (if info
        (let ((offset (cadr info))
              (width (caddr info)))
          (string-append "Word.Insert("
                         base-expr ", "
                         value-expr ", "
                         (number->string offset) ", "
                         (number->string width) ")"))
        (begin
          (display (string-append "cast3c-records: warning — unknown field '"
                                  field-name "' in record '" record-name "'"))
          (newline)
          (string-append "(*?field-assign:" field-name "*)")))))


;; ===================================================================
;; 5. M3 code generation for pack/unpack
;; ===================================================================

;; Generate M3 expression that packs field values into a single Word.T.
;; record-name: string, the record type name
;; field-exprs: alist of (field-name . m3-expr-string)
;; Returns: "Word.Or(Word.LeftShift(f1, off1), Word.Or(...))"
(define (cast3c-pack-m3 record-name field-exprs)
  (let ((entry (assoc record-name *cast3c-record-types*)))
    (if (not entry)
        (begin
          (display (string-append "cast3c-records: warning — unknown record '"
                                  record-name "' for pack"))
          (newline)
          "0")
        (let* ((layout (cdr entry))
               ;; Build a shifted expression for each field
               (terms (map (lambda (fl)
                             (let* ((fname (car fl))
                                    (offset (cadr fl))
                                    (width (caddr fl))
                                    (val-entry (assoc fname field-exprs))
                                    (val-expr (if val-entry
                                                  (cdr val-entry)
                                                  "0"))
                                    ;; Mask to width bits, then shift to position
                                    (masked (string-append
                                             "Word.And("
                                             val-expr ", "
                                             (number->string (- (expt 2 width) 1))
                                             ")"))
                                    (shifted (if (= offset 0)
                                                 masked
                                                 (string-append
                                                  "Word.LeftShift("
                                                  masked ", "
                                                  (number->string offset) ")"))))
                               shifted))
                           layout)))
          ;; Combine all terms with Word.Or
          (cast3c-fold-or terms)))))

;; Fold a list of M3 expression strings with Word.Or.
(define (cast3c-fold-or terms)
  (cond
    ((null? terms) "0")
    ((null? (cdr terms)) (car terms))
    (else
     (string-append "Word.Or("
                    (car terms) ", "
                    (cast3c-fold-or (cdr terms)) ")"))))

;; Generate M3 expressions that unpack a Word.T into individual fields.
;; record-name: string, the record type name
;; word-expr: M3 expression string for the packed value
;; Returns: alist of (field-name . m3-extract-expr-string)
(define (cast3c-unpack-m3 record-name word-expr)
  (let ((entry (assoc record-name *cast3c-record-types*)))
    (if (not entry)
        (begin
          (display (string-append "cast3c-records: warning — unknown record '"
                                  record-name "' for unpack"))
          (newline)
          '())
        (map (lambda (fl)
               (let ((fname (car fl))
                     (offset (cadr fl))
                     (width (caddr fl)))
                 (cons fname
                       (string-append "Word.Extract("
                                      word-expr ", "
                                      (number->string offset) ", "
                                      (number->string width) ")"))))
             (cdr entry)))))


;; ===================================================================
;; 6. M3 code generation for enum constants
;; ===================================================================

;; Generate M3 expression for an enum constant reference.
;; Returns the integer value as a string.
(define (cast3c-enum-value-m3 enum-name value-name)
  (let ((val (cast3c-enum-lookup enum-name value-name)))
    (if val
        (number->string val)
        (begin
          (display (string-append "cast3c-records: warning — unknown enum value '"
                                  value-name "' in enum '" enum-name "'"))
          (newline)
          (string-append "(*?enum:" value-name "*)")))))


;; ===================================================================
;; 7. Extract type definitions from S-expression
;; ===================================================================

;; Walk a cast3-file S-expression and extract all type-def nodes.
;; Registers record types and enum types in the global tables.
;; Also populates *cast3c-type-widths* for named-type resolution
;; in record field layouts.
;;
;; S-expression format:
;;   (type-def "Name" type-expr)
;;
;; where type-expr can be:
;;   (record-type (field "f1" t1) (field "f2" t2) ...)
;;   (enum-type "V1" "V2" ...)
;;   (represents-type (enum-type "V1" ...) (encoding-named "ord"))
;;   (represents-type (enum-type "V1" ...) (encoding-explicit ("V1" 0) ...))
;;   (bits-type (int-lit N))
;;   (nat-sugar-type (int-lit N))
;;   etc.

(define (cast3c-extract-type-defs sexp)
  (cond
    ((not (pair? sexp)) '())
    ((eq? (car sexp) 'type-def)
     (list sexp))
    (else
     (apply append (map cast3c-extract-type-defs (cdr sexp))))))

;; Process all type definitions: register records, enums, and widths.
(define (cast3c-process-type-defs! sexp)
  (let ((type-defs (cast3c-extract-type-defs sexp)))
    (display (string-append "cast3c-records: found "
                            (number->string (length type-defs))
                            " type definition(s)"))
    (newline)

    ;; First pass: register simple type widths (bits, nat, etc.)
    ;; so that record fields referencing named types can be resolved.
    (for-each
     (lambda (td)
       (let ((name (cadr td))
             (ty   (caddr td)))
         ;; Remember the raw type sexp so the type intrinsics
         ;; (first, last, bitsize...) can unwrap named types.
         (cast3c-register-type-def! name ty)
         (let ((width (cast3c-resolve-type-width ty)))
           (if (number? width)
               (cast3c-register-type-width! name width)))))
     type-defs)

    ;; Second pass: register record types (may reference named types
    ;; from the first pass).
    (for-each
     (lambda (td)
       (let ((name (cadr td))
             (ty   (caddr td)))
         (cond
           ;; Record type
           ((and (pair? ty) (eq? (car ty) 'record-type))
            (cast3c-register-record-type! name (cdr ty))
            ;; Also register the total width for cross-references
            (cast3c-register-type-width! name
              (cast3c-record-total-width name)))

           ;; Plain enum type (no represents): ordinal encoding
           ((and (pair? ty) (eq? (car ty) 'enum-type))
            (cast3c-register-enum-type! name (cdr ty) 'ord)
            (cast3c-register-type-width! name
              (cast3c-enum-width name)))

           ;; Represents type: enum with explicit encoding
           ((and (pair? ty) (eq? (car ty) 'represents-type))
            (let ((base-type (cadr ty))
                  (enc-node  (caddr ty)))
              ;; base-type should be (enum-type "V1" "V2" ...) or
              ;; (named-type "EnumName")
              (let ((values
                     (cond
                       ((and (pair? base-type) (eq? (car base-type) 'enum-type))
                        (cdr base-type))
                       ((and (pair? base-type)
                             (memq (car base-type) '(named-type ident)))
                        ;; Look up the enum in the registry
                        ;; Parser uses (ident "name"), elaborator uses (named-type "name")
                        (let ((existing (assoc (cadr base-type) *cast3c-enum-types*)))
                          (if existing
                              (map car (cdr existing))
                              (begin
                                (display (string-append
                                          "cast3c-records: warning — represents references "
                                          "unknown enum '" (cadr base-type) "'"))
                                (newline)
                                '()))))
                       (else '())))
                    (encoding
                     (cond
                       ((and (pair? enc-node)
                             (eq? (car enc-node) 'encoding-named))
                        (let ((enc-name (cadr enc-node)))
                          (cond
                            ((equal? enc-name "ord") 'ord)
                            ((equal? enc-name "onehot") 'onehot)
                            ((equal? enc-name "gray") 'gray)
                            (else 'ord))))
                       ((and (pair? enc-node)
                             (eq? (car enc-node) 'encoding-explicit))
                        ;; Explicit: (encoding-explicit ("V1" 0) ("V2" 5) ...)
                        (map (lambda (pair)
                               (cons (car pair) (cadr pair)))
                             (cdr enc-node)))
                       (else 'ord))))
                (if (not (null? values))
                    (begin
                      (cast3c-register-enum-type! name values encoding)
                      (cast3c-register-type-width! name
                        (cast3c-enum-width name))))))))))
     type-defs)))


;; ===================================================================
;; 8. Integration with cast3c-emit-m3-expr (field access / enum refs)
;; ===================================================================

;; These functions extend cast3c-emit-m3-expr (in cast3c-procedures.scm)
;; to handle field-access and enum-value expressions.
;;
;; The integration works by providing helper functions that the main
;; emit function calls when it encounters these expression forms.

;; Emit M3 for a field-access expression.
;; (field-access base-expr "field-name")
;; The record type is determined from the variable's declared type
;; (stored in a context table).  For Phase E, we use a simple mapping
;; from variable name to record type name.
;;
;; *cast3c-var-types*: alist of (var-name . record-type-name)
(define *cast3c-var-types* '())

(define (cast3c-register-var-type! var-name record-type-name)
  (set! *cast3c-var-types*
        (cons (cons var-name record-type-name)
              (filter (lambda (e) (not (equal? (car e) var-name)))
                      *cast3c-var-types*))))

;; Look up the record type for a variable.
(define (cast3c-var-record-type var-name)
  (let ((entry (or (assoc var-name *cast3c-var-types*)
                   ;; Also check procedure-local variable types
                   (assoc var-name *cast3c-proc-var-types*))))
    (if entry
        (let ((type-sexp (cdr entry)))
          ;; Resolve named types and represents types to record names
          (cond
            ;; Already a record name (string)
            ((string? type-sexp) type-sexp)
            ;; (record-type ...) — extract name from registry
            ((and (pair? type-sexp) (eq? (car type-sexp) 'record-type))
             (cadr type-sexp))
            ;; (named-type "typename") — look up in record registry
            ((and (pair? type-sexp) (eq? (car type-sexp) 'named-type))
             (let ((name (cadr type-sexp)))
               (if (cast3c-lookup-record name) name #f)))
            ;; (represents-type base-type record-type) — use the record type
            ((and (pair? type-sexp) (eq? (car type-sexp) 'represents-type))
             (let ((rec-name (caddr type-sexp)))
               (if (string? rec-name) rec-name
                   (if (and (pair? rec-name) (eq? (car rec-name) 'named-type))
                       (cadr rec-name) #f))))
            (else #f)))
        #f)))

;; Emit M3 for field access.  Called from the extended emit-m3-expr.
;; base-sexp: the CHP-3 base expression S-expression
;; field-name: string
(define (cast3c-emit-field-access-m3 base-sexp field-name)
  (let* ((base-m3 (cast3c-emit-m3-expr base-sexp))
         ;; Try to determine the record type from the base expression
         (rec-type (cond
                     ;; (ident "x") — look up variable type
                     ((and (pair? base-sexp) (eq? (car base-sexp) 'ident))
                      (cast3c-var-record-type (cadr base-sexp)))
                     (else #f)))
         ;; If no record type found by variable lookup, try to find
         ;; a record type that has this field (search all registered records)
         (rec-type (or rec-type
                       (cast3c-find-record-with-field field-name))))
    (cond
      (rec-type
       (cast3c-field-access-m3 base-m3 rec-type field-name))
      ;; Check if this is a qualified constant: Module.CONST
      ((and (pair? base-sexp) (eq? (car base-sexp) 'ident))
       (let* ((qual-name (string-append (cadr base-sexp) "." field-name))
              (const-val (assoc qual-name *cast3c-constants*)))
         (if const-val
             (number->string (cdr const-val))
             ;; Also try unqualified
             (let ((uq-val (assoc field-name *cast3c-constants*)))
               (if uq-val
                   (number->string (cdr uq-val))
                   ;; True fallback
                   (string-append "(*field:" field-name "*)" base-m3))))))
      (else
       (string-append "(*field:" field-name "*)" base-m3)))))

;; Emit M3 for field assignment.
;; (assign (field-access (ident "x") "field") value)
;; → x := Word.Insert(x, <value>, offset, width)
(define (cast3c-emit-field-assign-m3 base-sexp field-name value-sexp)
  (let* ((base-m3 (cast3c-emit-m3-expr base-sexp))
         (value-m3 (cast3c-emit-m3-expr value-sexp))
         (rec-type (cond
                     ((and (pair? base-sexp) (eq? (car base-sexp) 'ident))
                      (cast3c-var-record-type (cadr base-sexp)))
                     (else #f)))
         (rec-type (or rec-type
                       (cast3c-find-record-with-field field-name))))
    (if rec-type
        (cast3c-field-assign-m3 base-m3 rec-type field-name value-m3)
        ;; Fallback
        (string-append "(*field-assign:" field-name "*)" base-m3))))

;; Check if a value name is a known enum constant (across all enums).
;; Returns (enum-name . integer-value) or #f.
(define (cast3c-lookup-enum-constant value-name)
  (let loop ((enums *cast3c-enum-types*))
    (if (null? enums)
        #f
        (let* ((entry (car enums))
               (enum-name (car entry))
               (val-entry (assoc value-name (cdr entry))))
          (if val-entry
              (cons enum-name (cdr val-entry))
              (loop (cdr enums)))))))


;; ===================================================================
;; 9. Reset all registries (for testing or re-compilation)
;; ===================================================================

(define (cast3c-reset-records!)
  (set! *cast3c-record-types* '())
  (set! *cast3c-enum-types* '())
  (set! *cast3c-type-widths* '())
  (set! *cast3c-type-defs-table* '())
  (set! *cast3c-var-types* '())
  'ok)


(display "cast3c-records.scm loaded.")
(newline)
