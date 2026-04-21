;; test-adapter.scm — Unit tests for cast3c-adapter.scm
;;
;; Tests S-expression conversion from CHP-3 format to cspc format.
;;
;; Usage:
;;   mscheme -e '(load "cast3/cast3c/tests/test-adapter.scm")'
;;
;; April 15, 2026

(load "cast3/cast3c/src/cast3c-adapter.scm")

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

;; ===================================================================
;; Statement conversion
;; ===================================================================

;; var-decl → var1
(check "var-decl"
  '(var1 (decl1 (id x) (integer #f #f 8 ()) none))
  (cast3c-convert-stmt '(var-decl "x" (nat-sugar-type (int-lit 8)))))

;; seq → sequence
(check "seq"
  '(sequence skip skip)
  (cast3c-convert-stmt '(seq (skip) (skip))))

;; send
(check "send"
  '(send (id R) (id x))
  (cast3c-convert-stmt '(send (ident "R") (ident "x"))))

;; recv
(check "recv"
  '(recv (id L) (id v))
  (cast3c-convert-stmt '(recv (ident "L") (ident "v"))))

;; ghost-assign → skip
(check "ghost-assign"
  'skip
  (cast3c-convert-stmt '(ghost-assign (ident "g") (int-lit 1))))

;; pragma → skip
(check "pragma"
  'skip
  (cast3c-convert-stmt '(pragma "timing" "relaxed")))

;; assign
(check "assign"
  '(assign (id x) 1)
  (cast3c-convert-stmt '(assign (ident "x") (int-lit 1))))

;; par → parallel
(check "par"
  '(parallel skip skip)
  (cast3c-convert-stmt '(par (skip) (skip))))

;; skip
(check "skip"
  'skip
  (cast3c-convert-stmt '(skip)))

;; ===================================================================
;; Expression conversion
;; ===================================================================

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

(check "bool-true"
  #t
  (cast3c-convert-expr '(bool-lit #t)))

;; ===================================================================
;; Type conversion
;; ===================================================================

(check "nat-sugar-type"
  '(integer #f #f 8 ())
  (cast3c-convert-type '(nat-sugar-type (int-lit 8))))

;; CHP-3 mode: bool → 1-bit unsigned integer (UInt1), true=1 false=0
(check "bool-type"
  '(integer #f #f 1 ())
  (cast3c-convert-type '(bool-type)))

;; ===================================================================
;; Port conversion
;; ===================================================================

(check "input port"
  '(decl1 (id L) (integer #f #f 8 ()) in)
  (cast3c-convert-port '(port "L" - (nat-sugar-type (int-lit 8)))))

(check "output port"
  '(decl1 (id R) (integer #f #f 8 ()) out)
  (cast3c-convert-port '(port "R" + (nat-sugar-type (int-lit 8)))))

;; ===================================================================
;; Summary
;; ===================================================================

(display pass) (display "/") (display (+ pass fail)) (display " passed") (newline)
(if (> fail 0) (exit 1))
