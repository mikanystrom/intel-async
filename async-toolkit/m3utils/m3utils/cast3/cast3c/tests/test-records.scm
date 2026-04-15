;; test-records.scm — Unit tests for cast3c-records.scm
;;
;; Tests record type registration, field layout, pack/unpack, and enum
;; type handling.
;;
;; Usage:
;;   mscheme -e '(load "cast3/cast3c/tests/test-records.scm")'
;;
;; April 15, 2026 — Agent A

;; filter is used by cast3c-records.scm but defined in the elaborator
;; environment.  Provide it here for standalone testing.
(define (filter pred lst)
  (cond ((null? lst) '())
        ((pred (car lst)) (cons (car lst) (filter pred (cdr lst))))
        (else (filter pred (cdr lst)))))

;; cast3c-records.scm uses cast3c-ceiling-log2 from the adapter.
(load "cast3/cast3c/src/cast3c-adapter.scm")
(load "cast3/cast3c/src/cast3c-records.scm")

;; ===================================================================
;; Helpers
;; ===================================================================

(define *test-pass* 0)
(define *test-fail* 0)

(define (check label expected actual)
  (if (equal? expected actual)
      (begin (set! *test-pass* (+ *test-pass* 1))
             (display "  PASS: ") (display label) (newline))
      (begin (set! *test-fail* (+ *test-fail* 1))
             (display "  FAIL: ") (display label) (newline)
             (display "    expected: ") (write expected) (newline)
             (display "    actual:   ") (write actual) (newline))))

(define (check-true label val)
  (if val
      (begin (set! *test-pass* (+ *test-pass* 1))
             (display "  PASS: ") (display label) (newline))
      (begin (set! *test-fail* (+ *test-fail* 1))
             (display "  FAIL: ") (display label) (newline))))

;; ===================================================================
;; Test 1: Record type registration and layout
;; ===================================================================

(display "=== Test: Record registration and layout ===") (newline)

;; Reset global state
(set! *cast3c-record-types* '())

;; Register a record type: rtype(op : bits[6], rs : bits[5], rt : bits[5])
(cast3c-register-record-type! "rtype"
  '((field "op" (bits-type (int-lit 6)))
    (field "rs" (bits-type (int-lit 5)))
    (field "rt" (bits-type (int-lit 5)))))

(check "total width" 16 (cast3c-record-total-width "rtype"))

;; field-info returns (name offset width)
(let ((info (cast3c-record-field-info "rtype" "op")))
  (check "op offset" 0 (cadr info))
  (check "op width" 6 (caddr info)))

(let ((info (cast3c-record-field-info "rtype" "rs")))
  (check "rs offset" 6 (cadr info))
  (check "rs width" 5 (caddr info)))

(let ((info (cast3c-record-field-info "rtype" "rt")))
  (check "rt offset" 11 (cadr info))
  (check "rt width" 5 (caddr info)))

(check "field names" '("op" "rs" "rt")
  (cast3c-record-field-names "rtype"))

;; ===================================================================
;; Test 2: Field access M3 code generation
;; ===================================================================

(display "=== Test: Field access code gen ===") (newline)

(let ((code (cast3c-field-access-m3 "instr" "rtype" "op")))
  (check-true "field access is string" (string? code))
  (check-true "field access non-empty" (> (string-length code) 0))
  (display "  access code: ") (display code) (newline))

(let ((code (cast3c-field-assign-m3 "instr" "rtype" "rs" "val")))
  (check-true "field assign is string" (string? code))
  (check-true "field assign non-empty" (> (string-length code) 0))
  (display "  assign code: ") (display code) (newline))

;; ===================================================================
;; Test 3: Pack/unpack
;; ===================================================================

(display "=== Test: Pack/unpack code gen ===") (newline)

(let ((code (cast3c-pack-m3 "rtype" '("op_val" "rs_val" "rt_val"))))
  (check-true "pack is string" (string? code))
  (check-true "pack non-empty" (> (string-length code) 0))
  (display "  pack code: ") (display code) (newline))

(let ((bindings (cast3c-unpack-m3 "rtype" "word")))
  (check-true "unpack is list" (pair? bindings))
  (check "unpack count" 3 (length bindings))
  (display "  unpack bindings: ") (write bindings) (newline))

;; ===================================================================
;; Test 4: Enum types
;; ===================================================================

(display "=== Test: Enum types ===") (newline)

(cast3c-register-enum-type! "opcode"
  '("OP_ADD" "OP_SUB" "OP_MUL" "OP_DIV")
  'sequential)

(check "enum OP_ADD" 0 (cast3c-enum-lookup "opcode" "OP_ADD"))
(check "enum OP_SUB" 1 (cast3c-enum-lookup "opcode" "OP_SUB"))
(check "enum OP_MUL" 2 (cast3c-enum-lookup "opcode" "OP_MUL"))
(check "enum OP_DIV" 3 (cast3c-enum-lookup "opcode" "OP_DIV"))
(check "enum width" 2 (cast3c-enum-width "opcode"))

(let ((code (cast3c-enum-value-m3 "opcode" "OP_SUB")))
  (check-true "enum value M3 is string" (string? code))
  (display "  enum M3 code: ") (display code) (newline))

;; ===================================================================
;; Test 5: Gray encoding
;; ===================================================================

(display "=== Test: Gray encoding ===") (newline)

(check "gray 0" 0 (cast3c-to-gray 0))
(check "gray 1" 1 (cast3c-to-gray 1))
(check "gray 2" 3 (cast3c-to-gray 2))
(check "gray 3" 2 (cast3c-to-gray 3))
(check "gray 4" 6 (cast3c-to-gray 4))

;; ===================================================================
;; Summary
;; ===================================================================

(newline)
(display "records: ") (display *test-pass*) (display " passed, ")
(display *test-fail*) (display " failed") (newline)
(if (> *test-fail* 0)
    (error "test-records FAILED"))
(display "=== All record tests passed ===") (newline)
