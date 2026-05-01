;; gen-random-tests.scm -- Random arithmetic test generator for CHP-3.
;;
;; Generates .cast3 test files with random expressions, computes
;; the expected result using Scheme (unbounded) arithmetic with
;; type-specific truncation/wrapping, and writes the expected output.
;;
;; Usage:
;;   cast3interp eval '(load "gen-random-tests.scm")'

;; ============================================================
;; Helpers
;; ============================================================

(define (write-file path lines)
  ;; Write a list of strings as lines to a file.
  (call-with-output-file path
    (lambda (port)
      (for-each (lambda (line)
                  (display line port)
                  (newline port))
                lines))))

(define (n->s n) (number->string n))

;; ============================================================
;; Random number generation (simple LCG)
;; ============================================================

(define *rng-state* 12345)
(define (rng-seed! s) (set! *rng-state* s))
(define (rng-next)
  (set! *rng-state*
        (modulo (+ (* *rng-state* 1103515245) 12345) 2147483648))
  *rng-state*)
(define (rng-range lo hi) (+ lo (modulo (rng-next) (+ 1 (- hi lo)))))
(define (rng-choice lst) (list-ref lst (modulo (rng-next) (length lst))))

;; ============================================================
;; Type semantics
;; ============================================================

(define (bits-truncate val width)
  (bitwise-and val (- (expt 2 width) 1)))

;; ============================================================
;; Expression generation
;; ============================================================

(define *bin-ops* '(+ - * & | ^ / %))

(define (eval-binop op a b)
  (case op
    ((+) (+ a b)) ((-) (- a b)) ((*) (* a b))
    ((&) (bitwise-and a b)) ((|) (bitwise-ior a b))
    ((^) (bitwise-xor a b))
    ((/) (if (= b 0) 0 (quotient a b)))
    ((%) (if (= b 0) 0 (remainder a b)))
    (else (error "unknown op" op))))

(define (chp3-op op)
  (case op
    ((+) "+") ((-) "-") ((*) "*")
    ((&) "&") ((|) "|") ((^) "^")
    ((/) "/") ((%) "%")
    (else (error "unknown op" op))))

(define (gen-const width)
  (if (<= width 16)
      (rng-range 0 (- (expt 2 width) 1))
      (rng-choice (list 0 1 (- (expt 2 width) 1)
                        (expt 2 (- width 1))
                        (rng-range 0 65535)))))

;; ============================================================
;; Emitters -- write .cast3 files as line lists
;; ============================================================

(define (w s) s)  ;; identity, for readability

(define (emit-direct mod width a b op-str expected)
  (list
   (w (string-append "interface " mod ";"))
   (w "  type T <: process ();")
   (w (string-append "end " mod "."))
   (w "")
   (w (string-append "module " mod ";"))
   (w "  reveal T = process")
   (w "    chp {")
   (w (string-append "      var x : bits[" (n->s width) "];"))
   (w "      begin")
   (w (string-append "        x := " (n->s a) " " op-str " " (n->s b) ";"))
   (w "        print(x)")
   (w "      end")
   (w "    }")
   (w "  end;")
   (w "begin")
   (w (string-append "end " mod "."))))

(define (emit-proc mod width a b op-str expected)
  (list
   (w (string-append "interface " mod ";"))
   (w (string-append "  procedure compute(-a : bits[" (n->s width)
                     "]; -b : bits[" (n->s width)
                     "]) : bits[" (n->s width) "];"))
   (w "  type T <: process ();")
   (w (string-append "end " mod "."))
   (w "")
   (w (string-append "module " mod ";"))
   (w (string-append "  procedure compute(-a : bits[" (n->s width)
                     "]; -b : bits[" (n->s width)
                     "]) : bits[" (n->s width) "] ="))
   (w "  begin")
   (w (string-append "    compute := a " op-str " b"))
   (w "  end compute;")
   (w "")
   (w "  reveal T = process")
   (w "    chp {")
   (w (string-append "      var r : bits[" (n->s width) "];"))
   (w "      begin")
   (w (string-append "        r := compute(" (n->s a) ", " (n->s b) ");"))
   (w "        print(r)")
   (w "      end")
   (w "    }")
   (w "  end;")
   (w "begin")
   (w (string-append "end " mod "."))))

;; Pattern 3: via task with VAR parameter (task is inlined)
;; Task uses +-result (VAR param) -- simpler than port-based,
;; exercises task inlining and CBR alias mechanism.
(define (emit-task mod width a b op-str expected)
  (list
   (w (string-append "interface " mod ";"))
   (w "  type T <: process ();")
   (w (string-append "end " mod "."))
   (w "")
   (w (string-append "module " mod ";"))
   (w "  reveal T = process")
   (w "    chp {")
   (w (string-append "      task do_op(-a : bits[" (n->s width)
                     "]; -b : bits[" (n->s width)
                     "]; +-result : bits[" (n->s width) "]) ="))
   (w "      begin")
   (w (string-append "        result := a " op-str " b"))
   (w "      end do_op;")
   (w (string-append "      var r : bits[" (n->s width) "];"))
   (w "      begin")
   (w "        r := 0;")
   (w (string-append "        do_op(" (n->s a) ", " (n->s b) ", r);"))
   (w "        print(r)")
   (w "      end")
   (w "    }")
   (w "  end;")
   (w "begin")
   (w (string-append "end " mod "."))))

;; Pattern 4: procedure called from within task body
(define (emit-proc-in-task mod width a b op-str expected)
  (list
   (w (string-append "interface " mod ";"))
   (w (string-append "  procedure compute(-a : bits[" (n->s width)
                     "]; -b : bits[" (n->s width)
                     "]) : bits[" (n->s width) "];"))
   (w "  type T <: process ();")
   (w (string-append "end " mod "."))
   (w "")
   (w (string-append "module " mod ";"))
   (w (string-append "  procedure compute(-a : bits[" (n->s width)
                     "]; -b : bits[" (n->s width)
                     "]) : bits[" (n->s width) "] ="))
   (w "  begin")
   (w (string-append "    compute := a " op-str " b"))
   (w "  end compute;")
   (w "")
   (w "  reveal T = process")
   (w "    chp {")
   (w (string-append "      task do_it(-a : bits[" (n->s width)
                     "]; -b : bits[" (n->s width)
                     "]; +-result : bits[" (n->s width) "]) ="))
   (w "      begin")
   (w "        result := compute(a, b)")
   (w "      end do_it;")
   (w (string-append "      var r : bits[" (n->s width) "];"))
   (w "      begin")
   (w "        r := 0;")
   (w (string-append "        do_it(" (n->s a) ", " (n->s b) ", r);"))
   (w "        print(r)")
   (w "      end")
   (w "    }")
   (w "  end;")
   (w "begin")
   (w (string-append "end " mod "."))))

;; Pattern 2: via VAR parameter
(define (emit-var-param mod width a b op-str expected)
  (list
   (w (string-append "interface " mod ";"))
   (w (string-append "  procedure compute(-a : bits[" (n->s width)
                     "]; -b : bits[" (n->s width)
                     "]; +-result : bits[" (n->s width) "]);"))
   (w "  type T <: process ();")
   (w (string-append "end " mod "."))
   (w "")
   (w (string-append "module " mod ";"))
   (w (string-append "  procedure compute(-a : bits[" (n->s width)
                     "]; -b : bits[" (n->s width)
                     "]; +-result : bits[" (n->s width) "]) ="))
   (w "  begin")
   (w (string-append "    result := a " op-str " b"))
   (w "  end compute;")
   (w "")
   (w "  reveal T = process")
   (w "    chp {")
   (w (string-append "      var r : bits[" (n->s width) "];"))
   (w "      begin")
   (w "        r := 0;")
   (w (string-append "        compute(" (n->s a) ", " (n->s b) ", r);"))
   (w "        print(r)")
   (w "      end")
   (w "    }")
   (w "  end;")
   (w "begin")
   (w (string-append "end " mod "."))))

(define (emit-topology mod)
  (list
   (w (string-append "interface " mod "Test;"))
   (w "  type T <: process ();")
   (w (string-append "end " mod "Test."))
   (w "")
   (w (string-append "module " mod "Test;"))
   (w (string-append "  import " mod ";"))
   (w "")
   (w (string-append "  reveal T = process () ="))
   (w "  subcells {")
   (w (string-append "    var p := new(" mod ".T);"))
   (w "  }")
   (w "  end;")
   (w "begin")
   (w (string-append "end " mod "Test."))))

(define (emit-m3makefile mod)
  (list
   (w "% m3makefile -- random arithmetic test")
   (w "import(\"cast3\")")
   (w "import(\"libm3\")")
   (w "import(\"cit_util\")")
   (w "import(\"cspsimlib\")")
   (w "")
   (w (string-append "cast3_process(\"" mod "\")"))
   (w (string-append "cast3_topology(\"" mod "Test\")"))
   (w "cast3_simulation(\"test\")")))

;; ============================================================
;; Main
;; ============================================================

(define (generate-tests n seed)
  (rng-seed! seed)
  (let ((base-dir ".")
        (widths '(8 8 8 16 16 32 32))  ;; weighted toward narrower
        (patterns '(direct direct proc proc var-param task proc-in-task)))
    (let loop ((i 0))
      (if (>= i n)
          (begin (display (string-append (n->s n) " tests generated"))
                 (newline))
          (let* ((width (rng-choice widths))
                 (pattern (rng-choice patterns))
                 (op (rng-choice *bin-ops*))
                 (a (gen-const width))
                 (b-raw (gen-const width))
                 ;; Avoid division by zero
                 (b (if (and (memq op '(/ %)) (= b-raw 0)) 1 b-raw))
                 (val (eval-binop op a b))
                 (expected (bits-truncate val width))
                 (name (string-append "rand-" (n->s i)))
                 (mod (string-append "Rand" (n->s i)))
                 (dir (string-append base-dir "/" name "/src"))
                 (op-str (chp3-op op))
                 (cast3-lines
                  (case pattern
                    ((direct) (emit-direct mod width a b op-str expected))
                    ((proc) (emit-proc mod width a b op-str expected))
                    ((var-param) (emit-var-param mod width a b op-str expected))
                    ((task) (emit-task mod width a b op-str expected))
                    ((proc-in-task) (emit-proc-in-task mod width a b op-str expected)))))
            ;; Create directory
            (system (string-append "mkdir -p " dir))
            ;; Write files
            (write-file (string-append dir "/" mod ".cast3") cast3-lines)
            (write-file (string-append dir "/" mod "Test.cast3") (emit-topology mod))
            (write-file (string-append dir "/m3makefile") (emit-m3makefile mod))
            (write-file (string-append dir "/m3overrides")
                        (list "include(\"../../../../../m3overrides\")"))
            (write-file (string-append base-dir "/" name "/expected")
                        (list (n->s expected)))
            ;; Report
            (display (string-append "  " name ": bits[" (n->s width)
                                    "] " (n->s a) " " op-str " " (n->s b)
                                    " = " (n->s expected)
                                    " (" (symbol->string pattern) ")"))
            (newline)
            (loop (+ i 1)))))))

;; Parse command line: (generate-tests N seed)
;; Default: 50 tests, seed 42
(define *num-tests* 1000)
(define *seed* 42)
(generate-tests *num-tests* *seed*)
