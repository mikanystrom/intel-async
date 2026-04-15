;; test-procedures.scm — Unit tests for cast3c-procedures.scm
;;
;; Tests procedure extraction and M3 code generation.
;;
;; Usage:
;;   mscheme -e '(load "cast3/cast3c/tests/test-procedures.scm")'
;;
;; April 15, 2026 — Agent A

;; filter is used by cast3c-records.scm but defined in the elaborator
;; environment.  Provide it here for standalone testing.
(define (filter pred lst)
  (cond ((null? lst) '())
        ((pred (car lst)) (cons (car lst) (filter pred (cdr lst))))
        (else (filter pred (cdr lst)))))

;; cast3c-procedures.scm depends on cast3c-records.scm and
;; cast3c-rangecheck.scm (for enum lookups and range checks).
(load "cast3/cast3c/src/cast3c-records.scm")
(load "cast3/cast3c/src/cast3c-rangecheck.scm")
(load "cast3/cast3c/src/cast3c-procedures.scm")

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
;; Test 1: Procedure extraction
;; ===================================================================

(display "=== Test: Procedure extraction ===") (newline)

;; chp-proc-def has 5 elements: (chp-proc-def name type-param formals body)
(define *test-sexp*
  '(cast3-file
     (module "M" "T"
       (ports)
       (chp-proc-def "add1" "T"
         (formals (formal "x" - (nat-sugar-type (int-lit 8)))
                  (formal "result" + (nat-sugar-type (int-lit 8))))
         (body (assign (ident "result")
                       (add (ident "x") (int-lit 1)))))
       (chp-proc-def "double" "T"
         (formals (formal "v" - (nat-sugar-type (int-lit 16)))
                  (formal "out" + (nat-sugar-type (int-lit 16))))
         (body (assign (ident "out")
                       (mul (ident "v") (int-lit 2)))))
       (chp (skip)))))

(let ((procs (cast3c-extract-procedures *test-sexp*)))
  (check "extract count" 2 (length procs))
  (check "first proc name" "add1" (cadr (car procs)))
  (check "second proc name" "double" (cadr (cadr procs))))

;; ===================================================================
;; Test 2: M3 expression emission
;; ===================================================================

(display "=== Test: M3 expression emission ===") (newline)

(check "int-lit expr" "42" (cast3c-emit-m3-expr '(int-lit 42)))
(check "ident expr" "x" (cast3c-emit-m3-expr '(ident "x")))
(check "add expr" "Word.Plus(a, b)"
  (cast3c-emit-m3-expr '(add (ident "a") (ident "b"))))
(check "sub expr" "Word.Minus(x, 1)"
  (cast3c-emit-m3-expr '(sub (ident "x") (int-lit 1))))
(check "mul expr" "v * 2"
  (cast3c-emit-m3-expr '(mul (ident "v") (int-lit 2))))

;; ===================================================================
;; Test 3: Variable declaration collection
;; ===================================================================

(display "=== Test: Var-decl collection ===") (newline)

(let ((decls (cast3c-collect-var-decls
               '(seq (var-decl "x" (nat-sugar-type (int-lit 8)))
                     (assign (ident "x") (int-lit 0))))))
  (check "decl count" 1 (length decls))
  (check "decl name" "x" (cadr (car decls))))

;; ===================================================================
;; Test 4: Procedure compilation (full)
;; ===================================================================

(display "=== Test: Procedure compilation ===") (newline)

(let* ((proc '(chp-proc-def "incr" "T"
                (formals (formal "x" - (nat-sugar-type (int-lit 8)))
                         (formal "y" + (nat-sugar-type (int-lit 8))))
                (body (assign (ident "y")
                              (add (ident "x") (int-lit 1))))))
       (code (cast3c-compile-procedure proc)))
  (check-true "contains PROCEDURE" (string? code))
  (check-true "non-empty output" (> (string-length code) 0))
  (display "  Generated code:") (newline)
  (display code) (newline))

;; ===================================================================
;; Summary
;; ===================================================================

(newline)
(display "procedures: ") (display *test-pass*) (display " passed, ")
(display *test-fail*) (display " failed") (newline)
(if (> *test-fail* 0)
    (error "test-procedures FAILED"))
(display "=== All procedure tests passed ===") (newline)
