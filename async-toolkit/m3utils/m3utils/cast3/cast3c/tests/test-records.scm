;; test-records.scm — Unit tests for cast3c-records.scm
;;
;; Tests record type registration, field layout, pack/unpack, and enum
;; type handling.
;;
;; Usage:
;;   mscheme -e '(load "cast3/cast3c/tests/test-records.scm")'
;;
;; April 15, 2026

;; filter and exists are used by cast3c-records.scm but defined in the
;; cspc environment.  Provide them here for standalone testing.
(define (filter pred lst)
  (cond ((null? lst) '())
        ((pred (car lst)) (cons (car lst) (filter pred (cdr lst))))
        (else (filter pred (cdr lst)))))

(define (exists pred? lst)
  (cond ((null? lst) #f)
        ((pred? (car lst)) #t)
        (else (exists pred? (cdr lst)))))

(define (forall pred? lst)
  (cond ((null? lst) #t)
        ((not (pred? (car lst))) #f)
        (else (forall pred? (cdr lst)))))

;; cast3c-records.scm uses cast3c-ceiling-log2 from the adapter.
(load "cast3/cast3c/src/cast3c-adapter.scm")
(load "cast3/cast3c/src/cast3c-records.scm")

;; ===================================================================
;; Test harness
;; ===================================================================

(define pass 0)
(define fail 0)
(define (check name expected actual)
  (if (equal? expected actual)
      (set! pass (+ pass 1))
      (begin (set! fail (+ fail 1))
             (display "FAIL: ") (display name) (newline)
             (display "  expected: ") (write expected) (newline)
             (display "  actual:   ") (write actual) (newline))))

(define (check-true name val)
  (if val
      (set! pass (+ pass 1))
      (begin (set! fail (+ fail 1))
             (display "FAIL: ") (display name) (newline))))

;; ===================================================================
;; Test 1: Record type registration and layout
;; ===================================================================

;; Reset global state
(set! *cast3c-record-types* '())

;; Register a record type: rtype(op : bits[6], rs : bits[5], rt : bits[5])
(cast3c-register-record-type! "rtype"
  '((field "op" (bits-type (int-lit 6)))
    (field "rs" (bits-type (int-lit 5)))
    (field "rt" (bits-type (int-lit 5)))))

(check "total width" 16 (cast3c-record-total-width "rtype"))

;; field-info returns (name offset width)
;; Layout is MSB-first: op at top (offset 10), rs next (5), rt at 0.
(let ((info (cast3c-record-field-info "rtype" "op")))
  (check "op offset" 10 (cadr info))
  (check "op width" 6 (caddr info)))

(let ((info (cast3c-record-field-info "rtype" "rs")))
  (check "rs offset" 5 (cadr info))
  (check "rs width" 5 (caddr info)))

(let ((info (cast3c-record-field-info "rtype" "rt")))
  (check "rt offset" 0 (cadr info))
  (check "rt width" 5 (caddr info)))

(check "field names" '("op" "rs" "rt")
  (cast3c-record-field-names "rtype"))

;; ===================================================================
;; Test 2: Field access generates Word.Extract
;; ===================================================================

(let ((code (cast3c-field-access-m3 "instr" "rtype" "op")))
  (check-true "field access is string" (string? code))
  (check-true "field access contains Word.Extract"
    (let loop ((i 0))
      (cond
        ((> i (- (string-length code) 12)) #f)
        ((equal? (substring code i (+ i 12)) "Word.Extract") #t)
        (else (loop (+ i 1)))))))

(let ((code (cast3c-field-assign-m3 "instr" "rtype" "rs" "val")))
  (check-true "field assign is string" (string? code))
  (check-true "field assign non-empty" (> (string-length code) 0)))

;; ===================================================================
;; Test 3: Enum types
;; ===================================================================

(cast3c-register-enum-type! "opcode"
  '("OP_ADD" "OP_SUB" "OP_MUL" "OP_DIV")
  'sequential)

(check "enum OP_ADD" 0 (cast3c-enum-lookup "opcode" "OP_ADD"))
(check "enum OP_SUB" 1 (cast3c-enum-lookup "opcode" "OP_SUB"))
(check "enum OP_MUL" 2 (cast3c-enum-lookup "opcode" "OP_MUL"))
(check "enum OP_DIV" 3 (cast3c-enum-lookup "opcode" "OP_DIV"))
(check "enum width" 2 (cast3c-enum-width "opcode"))

;; ===================================================================
;; Summary
;; ===================================================================

(display pass) (display "/") (display (+ pass fail)) (display " passed") (newline)
(if (> fail 0) (exit 1))
