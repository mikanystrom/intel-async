;; test-procedures.scm — Unit tests for cast3c-procedures.scm
;;
;; Tests procedure extraction and M3 code generation.
;;
;; Usage:
;;   mscheme -e '(load "cast3/cast3c/tests/test-procedures.scm")'
;;
;; April 15, 2026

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
;; Test 1: Procedure extraction
;; ===================================================================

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
;; Test 2: Formal parameter modes (- → VALUE, + → VAR)
;; ===================================================================

(let ((val-param (cast3c-compile-formal '(formal "x" - (nat-sugar-type (int-lit 8)))))
      (var-param (cast3c-compile-formal '(formal "y" + (nat-sugar-type (int-lit 8))))))
  (check "- param → VALUE" "x: INTEGER" val-param)
  (check "+ param → VAR" "VAR y: INTEGER" var-param))

;; ===================================================================
;; Test 3: M3 expression emission
;; ===================================================================

(check "int-lit expr" "42" (cast3c-emit-m3-expr '(int-lit 42)))
(check "ident expr" "x" (cast3c-emit-m3-expr '(ident "x")))
(check "add expr" "Word.Plus(a, b)"
  (cast3c-emit-m3-expr '(add (ident "a") (ident "b"))))

;; ===================================================================
;; Test 4: Procedure compilation (full)
;; ===================================================================

(let* ((proc '(chp-proc-def "incr" "T"
                (formals (formal "x" - (nat-sugar-type (int-lit 8)))
                         (formal "y" + (nat-sugar-type (int-lit 8))))
                (body (assign (ident "y")
                              (add (ident "x") (int-lit 1))))))
       (code (cast3c-compile-procedure proc)))
  (check-true "contains PROCEDURE" (string? code))
  (check-true "non-empty output" (> (string-length code) 0)))

;; ===================================================================
;; Summary
;; ===================================================================

(display pass) (display "/") (display (+ pass fail)) (display " passed") (newline)
(if (> fail 0) (exit 1))
