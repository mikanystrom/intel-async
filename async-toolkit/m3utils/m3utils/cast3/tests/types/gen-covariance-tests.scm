;; gen-covariance-tests.scm -- Covariance/invariance tests.
;;
;; Tests that copy assignment is covariant (nat[8] <-> bits[8])
;; and VAR parameters are invariant (exact type match).

(define *test-count* 0)

(define (write-file path lines)
  (call-with-output-file path
    (lambda (port)
      (for-each (lambda (line)
                  (display line port)
                  (newline port))
                lines))))

(define (n->s n) (number->string n))

(define (make-test name mod-name lines expected)
  (let ((dir (string-append "./" name "/src")))
    (system (string-append "mkdir -p " dir))
    (write-file (string-append dir "/" mod-name ".cast3") lines)
    (write-file (string-append dir "/" mod-name "Test.cast3")
      (list
        (string-append "interface " mod-name "Test;")
        "  type T <: process ();"
        (string-append "end " mod-name "Test.")
        ""
        (string-append "module " mod-name "Test;")
        (string-append "  import " mod-name ";")
        ""
        (string-append "  reveal T = process () =")
        "  subcells {"
        (string-append "    var p := new(" mod-name ".T);")
        "  }"
        "  end;"
        "begin"
        (string-append "end " mod-name "Test.")))
    (write-file (string-append dir "/m3makefile")
      (list
        (string-append "% m3makefile -- " name)
        "import(\"cast3\")"
        "import(\"libm3\")"
        "import(\"cit_util\")"
        "import(\"cspsimlib\")"
        ""
        (string-append "cast3_process(\"" mod-name "\")")
        (string-append "cast3_topology(\"" mod-name "Test\")")
        "cast3_simulation(\"test\")"))
    (write-file (string-append dir "/m3overrides")
      (list "include(\"../../../../../m3overrides\")"))
    (write-file (string-append "./" name "/expected") expected)
    (set! *test-count* (+ *test-count* 1))
    (display (string-append "  " name))
    (newline)))

(define (make-error-test name mod-name lines)
  (let ((dir (string-append "./" name "/src")))
    (system (string-append "mkdir -p " dir))
    (write-file (string-append dir "/" mod-name ".cast3") lines)
    (write-file (string-append "./" name "/expected")
      (list "COMPILE-ERROR"))
    (set! *test-count* (+ *test-count* 1))
    (display (string-append "  " name))
    (newline)))

;; ============================================================
;; Covariant copy: nat[8] := bits[8] (legal)
;; ============================================================

(make-test "covar-nat-from-bits" "CovarNatFromBits"
  (list
    "(* nat[8] := bits[8] is legal — range checked at assignment *)"
    "interface CovarNatFromBits;"
    "  type T <: process ();"
    "end CovarNatFromBits."
    ""
    "module CovarNatFromBits;"
    "  reveal T = process"
    "    chp {"
    "      var b : bits[8];"
    "      var n : nat[8];"
    "      begin"
    "        b := 42;"
    "        n := b;"
    "        print(n)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end CovarNatFromBits.")
  (list "42"))

;; ============================================================
;; Covariant copy: bits[8] := nat[8] (legal)
;; ============================================================

(make-test "covar-bits-from-nat" "CovarBitsFromNat"
  (list
    "(* bits[8] := nat[8] is legal — truncated at assignment *)"
    "interface CovarBitsFromNat;"
    "  type T <: process ();"
    "end CovarBitsFromNat."
    ""
    "module CovarBitsFromNat;"
    "  reveal T = process"
    "    chp {"
    "      var n : nat[8];"
    "      var b : bits[8];"
    "      begin"
    "        n := 200;"
    "        b := n;"
    "        print(b)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end CovarBitsFromNat.")
  (list "200"))

;; ============================================================
;; Covariant array copy: array of nat[8] := array of bits[8]
;; ============================================================

(make-test "covar-array-nat-bits" "CovarArrayNatBits"
  (list
    "(* array of nat[8] := array of bits[8] — covariant copy *)"
    "interface CovarArrayNatBits;"
    "  type T <: process ();"
    "end CovarArrayNatBits."
    ""
    "module CovarArrayNatBits;"
    "  reveal T = process"
    "    chp {"
    "      var a : array[0..3] of bits[8];"
    "      var b : array[0..3] of nat[8];"
    "      begin"
    "        a[0] := 10; a[1] := 20; a[2] := 30; a[3] := 40;"
    "        b := a;"
    "        print(b[0]); print(b[3])"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end CovarArrayNatBits.")
  (list "10" "40"))

;; ============================================================
;; Covariant value param: procedure(-x : bits[8]) called with nat[8]
;; ============================================================

(make-test "covar-value-param" "CovarValueParam"
  (list
    "(* Value param: nat[8] actual for bits[8] formal — covariant *)"
    "interface CovarValueParam;"
    "  procedure show(-x : bits[8]);"
    "  type T <: process ();"
    "end CovarValueParam."
    ""
    "module CovarValueParam;"
    "  procedure show(-x : bits[8]) ="
    "  begin"
    "    print(x)"
    "  end show;"
    ""
    "  reveal T = process"
    "    chp {"
    "      var n : nat[8];"
    "      begin"
    "        n := 42;"
    "        show(n)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end CovarValueParam.")
  (list "42"))

;; ============================================================
;; Invariant VAR param: procedure(+-x : nat[8]) called with bits[8] — ERROR
;; ============================================================

(make-error-test "typerr-var-param-mismatch" "TypeerrVarParamMismatch"
  (list
    "(* ERROR: VAR param requires exact type match *)"
    "interface TypeerrVarParamMismatch;"
    "  procedure inc(+-x : nat[8]);"
    "  type T <: process ();"
    "end TypeerrVarParamMismatch."
    ""
    "module TypeerrVarParamMismatch;"
    "  procedure inc(+-x : nat[8]) ="
    "  begin"
    "    x := x + 1"
    "  end inc;"
    ""
    "  reveal T = process"
    "    chp {"
    "      var b : bits[8];"
    "      begin"
    "        b := 42;"
    "        inc(b)   (* ERROR: bits[8] != nat[8] for VAR *)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end TypeerrVarParamMismatch."))

;; ============================================================
;; Invariant VAR param: same type works
;; ============================================================

(make-test "invar-var-param-ok" "InvarVarParamOk"
  (list
    "(* VAR param with exact type match — OK *)"
    "interface InvarVarParamOk;"
    "  procedure inc(+-x : nat[8]);"
    "  type T <: process ();"
    "end InvarVarParamOk."
    ""
    "module InvarVarParamOk;"
    "  procedure inc(+-x : nat[8]) ="
    "  begin"
    "    x := x + 1"
    "  end inc;"
    ""
    "  reveal T = process"
    "    chp {"
    "      var n : nat[8];"
    "      begin"
    "        n := 42;"
    "        inc(n);"
    "        print(n)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end InvarVarParamOk.")
  (list "43"))

;; ============================================================
;; Covariant record copy with mixed field types
;; ============================================================

(make-test "covar-record-mixed" "CovarRecordMixed"
  (list
    "(* Record copy with bits/nat fields — covariant *)"
    "interface CovarRecordMixed;"
    "  type r1 = record x : bits[8]; y : bits[8]; end;"
    "  type r2 = record x : nat[8]; y : nat[8]; end;"
    "  type T <: process ();"
    "end CovarRecordMixed."
    ""
    "module CovarRecordMixed;"
    "  reveal T = process"
    "    chp {"
    "      var a : r1;"
    "      var b : r2;"
    "      begin"
    "        a.x := 10; a.y := 20;"
    "        b := a;"
    "        print(b.x); print(b.y)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end CovarRecordMixed.")
  (list "10" "20"))

;; ============================================================
;; Invariant: enum array VAR param
;; ============================================================

(make-error-test "typerr-var-array-enum" "TypeerrVarArrayEnum"
  (list
    "(* ERROR: VAR param array of enum — different enum types *)"
    "interface TypeerrVarArrayEnum;"
    "  type color = { red, green, blue };"
    "  type fruit = { apple, banana, cherry };"
    "  procedure process_colors(+-arr : array[0..2] of color);"
    "  type T <: process ();"
    "end TypeerrVarArrayEnum."
    ""
    "module TypeerrVarArrayEnum;"
    "  procedure process_colors(+-arr : array[0..2] of color) ="
    "  begin"
    "    arr[0] := color.red"
    "  end process_colors;"
    ""
    "  reveal T = process"
    "    chp {"
    "      var fruits : array[0..2] of fruit;"
    "      begin"
    "        fruits[0] := fruit.apple;"
    "        process_colors(fruits)   (* ERROR: array of fruit for array of color *)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end TypeerrVarArrayEnum."))

;; ============================================================
;; Done
;; ============================================================

(display (string-append (n->s *test-count*) " covariance tests generated"))
(newline)
