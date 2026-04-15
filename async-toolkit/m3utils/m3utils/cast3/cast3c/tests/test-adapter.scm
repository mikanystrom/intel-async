;; test-adapter.scm — Unit tests for cast3c-adapter.scm
;;
;; Tests S-expression conversion from CHP-3 format to cspc format.
;;
;; Usage:
;;   mscheme -e '(load "cast3/cast3c/tests/test-adapter.scm")'
;;
;; April 15, 2026 — Agent A

(load "cast3/cast3c/src/cast3c-adapter.scm")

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

;; ===================================================================
;; Test 1: Expression conversion
;; ===================================================================

(display "=== Test: Expression conversion ===") (newline)

(check "int-lit"
  42
  (cast3c-convert-expr '(int-lit 42)))

(check "ident"
  '(id x)
  (cast3c-convert-expr '(ident "x")))

(check "add"
  '(+ (id a) (id b))
  (cast3c-convert-expr '(add (ident "a") (ident "b"))))

(check "eq"
  '(== (id x) 0)
  (cast3c-convert-expr '(eq (ident "x") (int-lit 0))))

(check "not"
  '(not (id flag))
  (cast3c-convert-expr '(not (ident "flag"))))

(check "bool-true"
  #t
  (cast3c-convert-expr '(bool-lit #t)))

(check "bool-false"
  #f
  (cast3c-convert-expr '(bool-lit #f)))

;; ===================================================================
;; Test 2: Type conversion
;; ===================================================================

(display "=== Test: Type conversion ===") (newline)

(check "nat-sugar-type"
  '(integer #f #f 8 ())
  (cast3c-convert-type '(nat-sugar-type (int-lit 8))))

(check "bool-type"
  '(boolean #f)
  (cast3c-convert-type '(bool-type)))

;; ===================================================================
;; Test 3: Statement conversion
;; ===================================================================

(display "=== Test: Statement conversion ===") (newline)

(check "send"
  '(send (id R) (id x))
  (cast3c-convert-stmt '(send (ident "R") (ident "x"))))

(check "recv"
  '(recv (id L) (id v))
  (cast3c-convert-stmt '(recv (ident "L") (ident "v"))))

(check "assign"
  '(assign (id x) 1)
  (cast3c-convert-stmt '(assign (ident "x") (int-lit 1))))

(check "skip"
  'skip
  (cast3c-convert-stmt '(skip)))

(check "seq"
  '(sequence skip skip)
  (cast3c-convert-stmt '(seq (skip) (skip))))

(check "par"
  '(parallel skip skip)
  (cast3c-convert-stmt '(par (skip) (skip))))

;; ===================================================================
;; Test 4: Port conversion
;; ===================================================================

(display "=== Test: Port conversion ===") (newline)

(check "input port"
  '(decl1 (id L) (integer #f #f 8 ()) in)
  (cast3c-convert-port '(port "L" - (nat-sugar-type (int-lit 8)))))

(check "output port"
  '(decl1 (id R) (integer #f #f 8 ()) out)
  (cast3c-convert-port '(port "R" + (nat-sugar-type (int-lit 8)))))

;; ===================================================================
;; Summary
;; ===================================================================

(newline)
(display "adapter: ") (display *test-pass*) (display " passed, ")
(display *test-fail*) (display " failed") (newline)
(if (> *test-fail* 0)
    (error "test-adapter FAILED"))
(display "=== All adapter tests passed ===") (newline)
