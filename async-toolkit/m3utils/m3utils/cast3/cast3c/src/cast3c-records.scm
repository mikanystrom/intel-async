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


;; Find the last index of '.' in a string.  Returns the index or #f.
(define (cast3c-string-rindex s)
  (let loop ((i (- (string-length s) 1)))
    (cond
      ((< i 0) #f)
      ((char=? (string-ref s i) #\.) i)
      (else (loop (- i 1))))))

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
  (let* ((name (if (string? name) (string->symbol name) name))
         (fields (filter (lambda (f)
                           (and (pair? f) (eq? (car f) 'field)))
                         fields-sexp))
         (layout (cast3c-compute-layout fields))
         (entry (cons name layout)))
    (set! *cast3c-record-types*
          (cons entry
                (filter (lambda (e) (not (eq? (car e) name)))
                        *cast3c-record-types*)))
    (let ((total (cast3c-record-total-width name)))
      (display (string-append "cast3c-records: registered record '"
                              (symbol->string name) "' (" (number->string (length layout))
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
         (if (number? n) n n)))
      ((eq? (caar rest) 'bits)
       ;; (bits HI LO) — LO is the LSB offset
       (let ((lo (caddar rest)))
         (if (number? lo) lo lo)))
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
  ;; Returns ((field-name offset width cspc-type) ...).
  ;; cspc-type is the field type converted via convert-type-to-csp
  ;; (e.g., (boolean #f) for bool, (integer #f #t 32 ()) for sbits[32]).
  (let* ((widths (map (lambda (f)
                        (cast3c-resolve-type-width (caddr f)))
                      fields))
         (types  (map (lambda (f) (convert-type-to-csp (caddr f))) fields))
         (positions (map cast3c-field-explicit-position fields))
         (any-explicit? (exists (lambda (p) p) positions))
         (all-explicit? (forall (lambda (p) p) positions)))
    (cond
      ;; Some fields have explicit positions but not all — error
      ((and any-explicit? (not all-explicit?))
       (display "cast3c-records: ERROR — partial explicit positions;")
       (display " either all fields must have (position N) or none")
       (newline)
       (cast3c-default-msb-layout fields widths types))

      ;; All fields have explicit positions — use them
      (all-explicit?
       (map (lambda (f pos width ty)
              (list (cadr f) pos width ty))
            fields positions widths types))

      ;; Default: MSB-first by declaration order (FCSP convention)
      (else
       (cast3c-default-msb-layout fields widths types)))))

;; Default MSB-first layout: first field at highest bits, matching
;; FCSP's "structures are packed into higher-order bits first" rule.
;; (forall/exists come from cspc's higher-order.scm.)
(define (cast3c-default-msb-layout fields widths types)
  (let ((total (apply + widths)))
    (let loop ((fs fields) (ws widths) (ts types) (offset total) (acc '()))
      (if (null? fs)
          (reverse acc)
          (let* ((f (car fs))
                 (fname (cadr f))
                 (width (car ws))
                 (ty (car ts))
                 (field-offset (- offset width)))
            (loop (cdr fs) (cdr ws) (cdr ts) field-offset
                  (cons (list fname field-offset width ty) acc)))))))

;; Total width of a record type.
(define (cast3c-record-total-width name)
  (let ((entry (assoc (if (string? name) (string->symbol name) name) *cast3c-record-types*)))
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
  (let ((entry (assoc (if (string? record-name) (string->symbol record-name) record-name) *cast3c-record-types*)))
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
  (let ((entry (assoc (if (string? record-name) (string->symbol record-name) record-name) *cast3c-record-types*)))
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
  (let ((name (if (string? name) (string->symbol name) name)))
    (set! *cast3c-type-widths*
          (cons (cons name width)
                (filter (lambda (e) (not (eq? (car e) name)))
                        *cast3c-type-widths*)))))

;; Table mapping type names to their underlying raw type S-expression.
;; Needed by the type intrinsics (first, last, bitsize, ...) to unwrap
;; named types (type word = bits[32]) back to their structural form.
(define *cast3c-type-defs-table* '())

(define (cast3c-register-type-def! name ty-sexp)
  (let ((name (if (string? name) (string->symbol name) name)))
    (set! *cast3c-type-defs-table*
          (cons (cons name ty-sexp)
                (filter (lambda (e) (not (eq? (car e) name)))
                        *cast3c-type-defs-table*)))))

(define (cast3c-lookup-type-def name)
  (let ((p (assoc (if (string? name) (string->symbol name) name) *cast3c-type-defs-table*)))
    (if p (cdr p) #f)))

;; Evaluate a constant expression (for type widths).
;; Handles bare numbers, (id sym), and arithmetic operators
;; (+, -, *, /, %, **).
(define (cast3c-eval-const-expr expr)
  (cond
    ((number? expr) expr)
    ((not (pair? expr)) #f)
    ;; (id sym) — identifier reference
    ((eq? (car expr) 'id)
     (let* ((name (if (string? (cadr expr))
                      (string->symbol (cadr expr))
                      (cadr expr)))
            (c (assoc name *cast3c-constants*)))
       (if (and c (number? (cdr c))) (cdr c)
           (let ((w (assoc name *cast3c-type-widths*)))
             (if w (cdr w) #f)))))
    ;; Arithmetic operators
    ((memq (car expr) '(div add sub mul exp / + - * ** %))
     (let ((a (cast3c-eval-const-expr (cadr expr)))
           (b (cast3c-eval-const-expr (caddr expr))))
       (if (and (number? a) (number? b))
           (case (car expr)
             ((div /) (quotient a b))
             ((add +) (+ a b))
             ((sub -) (- a b))
             ((mul *) (* a b))
             ((exp **) (expt a b))
             ((%) (remainder a b))
             (else #f))
           #f)))
    (else #f)))

;; Resolve the bit width of a type expression.
;; Works on raw CHP-3 type S-expressions (before adapter conversion).
(define (cast3c-resolve-type-width ty)
  (cond
    ((not (pair? ty))
     (error "cast3c-resolve-type-width: not a type expression" ty))

    ;; Named type: resolve through type-defs table
    ((memq (car ty) '(named-type id))
     (let* ((raw (cadr ty))
            (name (if (string? raw) (string->symbol raw) raw))
            (td (assoc name *cast3c-type-defs-table*)))
       (if td
           (cast3c-resolve-type-width (cdr td))
           (let ((w (assoc name *cast3c-type-widths*)))
             (if w (cdr w) #f)))))

    ;; Unbounded types
    ((memq (car ty) '(nat-unbounded int-unbounded)) #f)

    ;; New format: (integer CONST? SIGNED? WIDTH INTERVAL)
    ((eq? (car ty) 'integer)
     (let ((width (cadddr ty)))
       (cond ((number? width) width)
             ((null? width) #f)  ;; unbounded — no fixed width (DynamicInt at runtime)
             (else (let ((ev (cast3c-eval-const-expr width)))
                     (if (number? ev) ev
                         (error "cast3c-resolve-type-width: cannot evaluate integer width expression" width ty)))))))

    ;; New format: (boolean #f) → 1 bit
    ((eq? (car ty) 'boolean) 1)

    ;; New format: (string #f) → not fixed-width
    ((eq? (car ty) 'string) -1)

    ;; bits[N]: (bits-type N) or (bits-type expr)
    ((eq? (car ty) 'bits-type)
     (let ((w (cadr ty)))
       (cond ((number? w) w)
             (else (let ((ev (cast3c-eval-const-expr w)))
                     (if (number? ev) ev
                         (error "cast3c-resolve-type-width: cannot evaluate bits-type width expression" w ty)))))))

    ;; sbits[N]: (sbits-type N)
    ((eq? (car ty) 'sbits-type)
     (let ((w (cadr ty)))
       (if (number? w) w
           (error "cast3c-resolve-type-width: sbits-type width is not a number" w ty))))

    ;; Unbounded types: no fixed width
    ((memq (car ty) '(nat-unbounded int-unbounded)) #f)

    ;; nat[N]: (nat-sugar-type N)
    ((eq? (car ty) 'nat-sugar-type)
     (let ((w (cadr ty)))
       (if (number? w) w
           (error "cast3c-resolve-type-width: nat-sugar-type width is not a number" w ty))))

    ;; int[N]: (int-sugar-type N)
    ((eq? (car ty) 'int-sugar-type)
     (let ((w (cadr ty)))
       (if (number? w) w
           (error "cast3c-resolve-type-width: int-sugar-type width is not a number" w ty))))

    ;; nat[lo..hi]: (nat-type lo hi)
    ((eq? (car ty) 'nat-type)
     (let ((lo (cadr ty))
           (hi (caddr ty)))
       (if (and (number? lo) (number? hi))
           (cast3c-ceiling-log2 (+ hi 1))
           (error "cast3c-resolve-type-width: nat-type range bounds are not numbers" lo hi ty))))

    ;; int[lo..hi]: (int-type lo hi)
    ((eq? (car ty) 'int-type)
     (let ((lo (cadr ty))
           (hi (caddr ty)))
       (if (and (number? lo) (number? hi))
           (cast3c-signed-width lo hi)
           (error "cast3c-resolve-type-width: int-type range bounds are not numbers" lo hi ty))))

    ;; bool: 1 bit
    ((eq? (car ty) 'bool-type) 1)

    ;; nil: 0 bits (synchronization-only channel)
    ((eq? (car ty) 'nil-type) 0)

    ;; string: not fixed-width
    ((eq? (car ty) 'string-type) -1)

    ;; Named type: look up in the type-widths table
    ((memq (car ty) '(named-type id))
     (let* ((raw-name (cadr ty))
            (name (cond ((string? raw-name) (string->symbol raw-name))
                        ((symbol? raw-name) raw-name)
                        (else (display "??") '??))))
       (let ((entry (assoc name *cast3c-type-widths*)))
         (if entry
             (cdr entry)
             ;; Try looking up in type-defs for resolution
             (let ((td (assoc name *cast3c-type-defs-table*)))
               (if td
                   (cast3c-resolve-type-width (cdr td))
                   (error "cast3c-resolve-type-width: unknown named type, cannot determine width"
                          name ty)))))))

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

    ;; Represents type: width from encoding
    ((eq? (car ty) 'represents-type)
     (let* ((inner (cadr ty))
            (encoding (caddr ty))
            (inner-name (cond
                         ((string? inner) (string->symbol inner))
                         ((symbol? inner) inner)
                         ((and (pair? inner) (memq (car inner) '(id named-type)))
                          (let ((n (cadr inner)))
                            n))
                         (else #f)))
            (enum-entry (if inner-name
                            (assoc inner-name *cast3c-enum-types*)
                            #f))
            (enc-name (if (and (pair? encoding)
                               (eq? (car encoding) 'encoding-named))
                          (cadr encoding) #f)))
       (if (not enum-entry)
           ;; No named entry: compute width from inline enum + encoding
           (let ((count (if (and (pair? inner) (eq? (car inner) 'enum-type))
                            (length (cdr inner))
                            0)))
             (cond
              ((and (equal? enc-name "onehot") (> count 0)) count)
              ((and (or (equal? enc-name "ord") (equal? enc-name "gray"))
                    (> count 0))
               (cast3c-ceiling-log2 count))
              ((pair? inner) (cast3c-resolve-type-width inner))
              (else (error "cast3c: unresolved represents-type in cast3c-resolve-type-width: " ty))))
           (let* ((values (cdr enum-entry))
                  (count  (length values)))
             (cond
              ((equal? enc-name "onehot") count)
              ((or (equal? enc-name "ord") (equal? enc-name "gray"))
               (cast3c-ceiling-log2 count))
              (else
               (let ((max-val (apply max (map cdr values))))
                 (cast3c-ceiling-log2 (+ max-val 1)))))))))

    ;; Array type: element_width * length.
    ;; Handles both new format (array-type (subrange-type lo hi) elem)
    ;; and old format (array-type lo hi elem).
    ((eq? (car ty) 'array-type)
     (let* ((bounds (array-type-bounds ty))
            (lo-node (car bounds))
            (hi-node (cadr bounds))
            (elem    (caddr bounds))
            (lo lo-node)
            (hi hi-node)
            (elem-width (cast3c-resolve-type-width elem)))
       (if (and (number? lo) (number? hi) (number? elem-width))
           (* elem-width (+ 1 (- hi lo)))
           #f)))

    (else (error "cast3c-resolve-type-width: unhandled type expression" ty))))


;; ===================================================================
;; 3. Enum type registry
;; ===================================================================

;; Global table of enum types.
;; Each entry: (name . ((value-name . integer) ...))
(define *cast3c-enum-types* '())

;; Variable → represents-type name map (used by lowering pass).
(define *chp3-var-repr-types* '())

;; Register an enum type.
;; Input: name (string), values (list of strings), encoding info.
;;
;; Encoding can be:
;;   'ord    — sequential: 0, 1, 2, ...
;;   'onehot — one-hot: 1, 2, 4, 8, ...
;;   'gray   — gray code: 0, 1, 3, 2, 6, 7, 5, 4, ...
;;   alist   — explicit: (("VAL1" . 0) ("VAL2" . 5) ...)
(define (cast3c-register-enum-type! name values encoding)
  (let* ((name (if (string? name) (string->symbol name) name))
         (value-map
          (cond
            ;; Explicit encoding: alist already provided
            ((and (pair? encoding) (pair? (car encoding))
                  (or (string? (caar encoding))
                      (symbol? (caar encoding))))
             ;; Normalize keys to symbols
             (map (lambda (pair)
                    (cons (if (string? (car pair)) (string->symbol (car pair)) (car pair))
                          (cdr pair)))
                  encoding))

            ;; Ordinal encoding
            ((eq? encoding 'ord)
             (let loop ((vs values) (i 0) (acc '()))
               (if (null? vs)
                   (reverse acc)
                   (loop (cdr vs) (+ i 1)
                         (cons (cons (if (string? (car vs)) (string->symbol (car vs)) (car vs)) i) acc)))))

            ;; One-hot encoding
            ((eq? encoding 'onehot)
             (let loop ((vs values) (i 0) (acc '()))
               (if (null? vs)
                   (reverse acc)
                   (loop (cdr vs) (+ i 1)
                         (cons (cons (if (string? (car vs)) (string->symbol (car vs)) (car vs)) (expt 2 i)) acc)))))

            ;; Gray code encoding
            ((eq? encoding 'gray)
             (let loop ((vs values) (i 0) (acc '()))
               (if (null? vs)
                   (reverse acc)
                   (let ((gray (cast3c-to-gray i)))
                     (loop (cdr vs) (+ i 1)
                           (cons (cons (if (string? (car vs)) (string->symbol (car vs)) (car vs)) gray) acc))))))

            ;; Default: ordinal
            (else
             (let loop ((vs values) (i 0) (acc '()))
               (if (null? vs)
                   (reverse acc)
                   (loop (cdr vs) (+ i 1)
                         (cons (cons (if (string? (car vs)) (string->symbol (car vs)) (car vs)) i) acc)))))))
         (entry (cons name value-map)))

    (set! *cast3c-enum-types*
          (cons entry
                (filter (lambda (e) (not (eq? (car e) name)))
                        *cast3c-enum-types*)))

    (display (string-append "cast3c-records: registered enum '"
                            (symbol->string name) "' (" (number->string (length value-map))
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
  (let ((entry (assoc (if (string? enum-name) (string->symbol enum-name) enum-name) *cast3c-enum-types*)))
    (if entry
        (let ((val-entry (assoc (if (string? value-name) (string->symbol value-name) value-name) (cdr entry))))
          (if val-entry
              (cdr val-entry)
              #f))
        #f)))

;; Check if an enum type uses ordinal encoding (0, 1, 2, ...).
(define (cast3c-enum-is-ordinal? enum-name)
  (let ((entry (assoc (if (string? enum-name) (string->symbol enum-name) enum-name) *cast3c-enum-types*)))
    (if entry
        (let loop ((vs (cdr entry)) (i 0))
          (cond ((null? vs) #t)
                ((= (cdar vs) i) (loop (cdr vs) (+ i 1)))
                (else #f)))
        #f)))

;; Get the value count for an enum type.
(define (cast3c-enum-count enum-name)
  (let ((entry (assoc (if (string? enum-name) (string->symbol enum-name) enum-name) *cast3c-enum-types*)))
    (if entry (length (cdr entry)) 0)))

;; Map ordinal position → encoded value.
(define (cast3c-enum-ordinal-to-encoding enum-name ordinal)
  (let ((entry (assoc (if (string? enum-name) (string->symbol enum-name) enum-name) *cast3c-enum-types*)))
    (if (and entry (< ordinal (length (cdr entry))))
        (cdr (list-ref (cdr entry) ordinal))
        #f)))

;; Map encoded value → ordinal position.
(define (cast3c-enum-encoding-to-ordinal enum-name encoded)
  (let ((entry (assoc (if (string? enum-name) (string->symbol enum-name) enum-name) *cast3c-enum-types*)))
    (if entry
        (let loop ((vs (cdr entry)) (i 0))
          (cond ((null? vs) #f)
                ((= (cdar vs) encoded) i)
                (else (loop (cdr vs) (+ i 1)))))
        #f)))

;; Get the full encoding table as an alist of (ordinal . encoded).
(define (cast3c-enum-encoding-table enum-name)
  (let ((entry (assoc (if (string? enum-name) (string->symbol enum-name) enum-name) *cast3c-enum-types*)))
    (if entry
        (let loop ((vs (cdr entry)) (i 0) (acc '()))
          (if (null? vs) (reverse acc)
              (loop (cdr vs) (+ i 1)
                    (cons (cons i (cdar vs)) acc))))
        '())))

;; Get the bit width needed for an enum type.
(define (cast3c-enum-width enum-name)
  (let ((entry (assoc (if (string? enum-name) (string->symbol enum-name) enum-name) *cast3c-enum-types*)))
    (if entry
        (let* ((values (cdr entry))
               (max-val (apply max (map cdr values))))
          (cast3c-ceiling-log2 (+ max-val 1)))
        0)))


;; (Dead pack/unpack code removed — #32)



;; ===================================================================
;; 6. M3 code generation for enum constants
;; ===================================================================

;; Generate M3 expression for an enum constant reference.
;; Returns the integer value as a string.
(define (cast3c-enum-value-m3 enum-name value-name)
  (let* ((en enum-name)
         (vn value-name)
         (val (cast3c-enum-lookup en vn))
         (vn-str (if (symbol? vn) (symbol->string vn) vn))
         (en-str (if (symbol? en) (symbol->string en) en)))
    (if val
        (number->string val)
        (begin
          (display (string-append "cast3c-records: warning — unknown enum value '"
                                  vn-str "' in enum '" en-str "'"))
          (newline)
          (string-append "(*?enum:" vn-str "*)")))))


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
    ;; Skip non-data types (process-type, task-type) which have no bit width.
    (for-each
     (lambda (td)
       (let ((name (cadr td))
             (ty   (caddr td)))
         ;; Remember the raw type sexp so the type intrinsics
         ;; (first, last, bitsize...) can unwrap named types.
         (cast3c-register-type-def! name ty)
         (if (not (and (pair? ty)
                       (memq (car ty) '(process-type task-type func-def))))
             (let ((width (cast3c-resolve-type-width ty)))
               (if (number? width)
                   (cast3c-register-type-width! name width))))))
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
            ;; Update the type-def to have cspc-format field types so
            ;; codegen doesn't need to call convert-type-to-csp.
            (let ((lowered-fields
                   (map (lambda (f)
                          (if (and (pair? f) (eq? (car f) 'field))
                              (list 'field (cadr f) (convert-type-to-csp (caddr f)))
                              f))
                        (cdr ty))))
              (cast3c-register-type-def! name (cons 'record-type lowered-fields)))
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
                             (memq (car base-type) '(named-type id)))
                        ;; Look up the enum in the registry
                        (let* ((raw-name (cadr base-type))
                               (name (if (string? raw-name) (string->symbol raw-name) raw-name))
                               (existing (assoc name *cast3c-enum-types*)))
                          (if existing
                              (map car (cdr existing))
                              (begin
                                (display (string-append
                                          "cast3c-records: warning — represents references "
                                          "unknown enum '" (symbol->string name) "'"))
                                (newline)
                                '()))))
                       (else '())))
                    (encoding
                     (cond
                       ((and (pair? enc-node)
                             (eq? (car enc-node) 'encoding-named))
                        (let ((enc-name (if (symbol? (cadr enc-node))
                                            (symbol->string (cadr enc-node))
                                            (cadr enc-node))))
                          (cond
                            ((equal? enc-name "ord") 'ord)
                            ((equal? enc-name "onehot") 'onehot)
                            ((equal? enc-name "gray") 'gray)
                            (else 'ord))))
                       ((and (pair? enc-node)
                             (eq? (car enc-node) 'encoding-explicit))
                        ;; Explicit: (encoding-explicit ("V1" 0) ("V2" 5) ...)
                        ;; Keys may be qualified ("T.V1") — strip the prefix
                        ;; so the value-map uses bare names for lookup.
                        ;; Keys may be strings or symbols.
                        (map (lambda (pair)
                               (let* ((raw-key (car pair))
                                      (key-str (if (symbol? raw-key) (symbol->string raw-key) raw-key))
                                      (bare-key
                                       (let ((dot (cast3c-string-rindex key-str)))
                                         (if dot
                                             (substring key-str (+ dot 1)
                                                        (string-length key-str))
                                             key-str))))
                                 (cons bare-key (cadr pair))))
                             (cdr enc-node)))
                       (else 'ord))))
                (if (not (null? values))
                    (begin
                      (cast3c-register-enum-type! name values encoding)
                      (cast3c-register-type-width! name
                        (cast3c-enum-width name))))))))))
     type-defs)))



;; Check if a value name is a known enum constant (across all enums).
;; Returns (enum-name . integer-value) or #f.
(define (cast3c-lookup-enum-constant value-name)
  (let ((vn (if (string? value-name) (string->symbol value-name) value-name)))
    (let loop ((enums *cast3c-enum-types*))
      (if (null? enums)
          #f
          (let* ((entry (car enums))
                 (enum-name (car entry))
                 (val-entry (assoc vn (cdr entry))))
            (if val-entry
                (cons enum-name (cdr val-entry))
                (loop (cdr enums))))))))


;; ===================================================================
;; 9. Reset all registries (for testing or re-compilation)
;; ===================================================================

(define (cast3c-reset-records!)
  (set! *cast3c-record-types* '())
  (set! *cast3c-enum-types* '())
  (set! *cast3c-type-widths* '())
  (set! *cast3c-type-defs-table* '())
  (set! *chp3-var-repr-types* '())
  'ok)


(display "cast3c-records.scm loaded.")
(newline)
