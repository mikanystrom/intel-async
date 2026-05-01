;; gen-enum-tests.scm -- Enumeration type test generator for CHP-3.
;;
;; Usage:
;;   cast3interp eval '(load "gen-enum-tests.scm")'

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

;; ============================================================
;; Basic enum: declare, assign, compare, print ordinal
;; ============================================================

(make-test "enum-basic" "EnumBasic"
  (list
    "(* Basic enum: declare, assign, compare *)"
    "interface EnumBasic;"
    "  type color = { red, green, blue };"
    "  type T <: process ();"
    "end EnumBasic."
    ""
    "module EnumBasic;"
    "  reveal T = process"
    "    chp {"
    "      var c : color;"
    "      begin"
    "        c := color.red;"
    "        print(ord(c));"
    "        c := color.green;"
    "        print(ord(c));"
    "        c := color.blue;"
    "        print(ord(c))"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end EnumBasic.")
  (list "0" "1" "2"))

;; ============================================================
;; Enum comparison in guards
;; ============================================================

(make-test "enum-guard" "EnumGuard"
  (list
    "(* Enum in selection guards *)"
    "interface EnumGuard;"
    "  type state = { idle, running, done };"
    "  type T <: process ();"
    "end EnumGuard."
    ""
    "module EnumGuard;"
    "  reveal T = process"
    "    chp {"
    "      var s : state;"
    "      begin"
    "        s := state.idle;"
    "        [ s = state.idle -> print(0)"
    "        [] s = state.running -> print(1)"
    "        [] s = state.done -> print(2)"
    "        ];"
    "        s := state.done;"
    "        [ s = state.idle -> print(0)"
    "        [] s = state.running -> print(1)"
    "        [] s = state.done -> print(2)"
    "        ]"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end EnumGuard.")
  (list "0" "2"))

;; ============================================================
;; Enum intrinsics: ord, val, first, last
;; ============================================================

(make-test "enum-ord-val" "EnumOrdVal"
  (list
    "(* ord() and val() conversions *)"
    "interface EnumOrdVal;"
    "  type fruit = { apple, banana, cherry, date };"
    "  type T <: process ();"
    "end EnumOrdVal."
    ""
    "module EnumOrdVal;"
    "  reveal T = process"
    "    chp {"
    "      var f : fruit;"
    "      var n : bits[8];"
    "      begin"
    "        f := fruit.cherry;"
    "        n := ord(f);"
    "        print(n);"
    "        f := val(0, fruit);"
    "        print(ord(f));"
    "        f := val(3, fruit);"
    "        print(ord(f))"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end EnumOrdVal.")
  (list "2" "0" "3"))

(make-test "enum-first-last" "EnumFirstLast"
  (list
    "(* first() and last() *)"
    "interface EnumFirstLast;"
    "  type dir = { north, south, east, west };"
    "  type T <: process ();"
    "end EnumFirstLast."
    ""
    "module EnumFirstLast;"
    "  reveal T = process"
    "    chp {"
    "      var d : dir;"
    "      begin"
    "        d := first(dir);"
    "        print(ord(d));"
    "        d := last(dir);"
    "        print(ord(d))"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end EnumFirstLast.")
  (list "0" "3"))

(make-test "enum-succ-pred" "EnumSuccPred"
  (list
    "(* succ() and pred() *)"
    "interface EnumSuccPred;"
    "  type phase = { fetch, exec, store };"
    "  type T <: process ();"
    "end EnumSuccPred."
    ""
    "module EnumSuccPred;"
    "  reveal T = process"
    "    chp {"
    "      var p : phase;"
    "      begin"
    "        p := phase.fetch;"
    "        p := succ(p);"
    "        print(ord(p));"
    "        p := succ(p);"
    "        print(ord(p));"
    "        p := pred(p);"
    "        print(ord(p))"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end EnumSuccPred.")
  (list "1" "2" "1"))

;; ============================================================
;; Enum as procedure parameter
;; ============================================================

(make-test "enum-proc-param" "EnumProcParam"
  (list
    "(* Enum as procedure parameter *)"
    "interface EnumProcParam;"
    "  type color = { red, green, blue };"
    "  procedure next_color(-c : color) : color;"
    "  type T <: process ();"
    "end EnumProcParam."
    ""
    "module EnumProcParam;"
    "  procedure next_color(-c : color) : color ="
    "  begin"
    "    [ c = color.red -> next_color := color.green"
    "    [] c = color.green -> next_color := color.blue"
    "    [] c = color.blue -> next_color := color.red"
    "    ]"
    "  end next_color;"
    ""
    "  reveal T = process"
    "    chp {"
    "      var c : color;"
    "      begin"
    "        c := color.red;"
    "        c := next_color(c);"
    "        print(ord(c));"
    "        c := next_color(c);"
    "        print(ord(c));"
    "        c := next_color(c);"
    "        print(ord(c))"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end EnumProcParam.")
  (list "1" "2" "0"))

(make-test "enum-proc-var-param" "EnumProcVarParam"
  (list
    "(* Enum as VAR procedure parameter *)"
    "interface EnumProcVarParam;"
    "  type state = { off, on };"
    "  procedure toggle(+-s : state);"
    "  type T <: process ();"
    "end EnumProcVarParam."
    ""
    "module EnumProcVarParam;"
    "  procedure toggle(+-s : state) ="
    "  begin"
    "    [ s = state.off -> s := state.on"
    "    [] s = state.on -> s := state.off"
    "    ]"
    "  end toggle;"
    ""
    "  reveal T = process"
    "    chp {"
    "      var s : state;"
    "      begin"
    "        s := state.off;"
    "        print(ord(s));"
    "        toggle(s);"
    "        print(ord(s));"
    "        toggle(s);"
    "        print(ord(s))"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end EnumProcVarParam.")
  (list "0" "1" "0"))

;; ============================================================
;; Enum with represents: ordinal encoding
;; ============================================================

(make-test "enum-repr-ord" "EnumReprOrd"
  (list
    "(* Represents with ordinal encoding *)"
    "interface EnumReprOrd;"
    "  type state = { idle, run, halt };"
    "  type state_enc = represents state as ord;"
    "  type T <: process ();"
    "end EnumReprOrd."
    ""
    "module EnumReprOrd;"
    "  reveal T = process"
    "    chp {"
    "      var s : state_enc;"
    "      var n : bits[8];"
    "      begin"
    "        s := rep(state.idle, state_enc);"
    "        n := ord(abstract(s));"
    "        print(n);"
    "        s := rep(state.halt, state_enc);"
    "        n := ord(abstract(s));"
    "        print(n)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end EnumReprOrd.")
  (list "0" "2"))

;; ============================================================
;; Enum with represents: custom encoding
;; ============================================================

(make-test "enum-repr-custom" "EnumReprCustom"
  (list
    "(* Represents with custom encoding *)"
    "interface EnumReprCustom;"
    "  type cmd = { nop, read, write, reset };"
    "  type cmd_enc = represents cmd as { cmd.nop = 0, cmd.read = 1, cmd.write = 2, cmd.reset = 7 };"
    "  type T <: process ();"
    "end EnumReprCustom."
    ""
    "module EnumReprCustom;"
    "  reveal T = process"
    "    chp {"
    "      var c : cmd_enc;"
    "      begin"
    "        c := rep(cmd.write, cmd_enc);"
    "        print(ord(abstract(c)));"
    "        c := rep(cmd.reset, cmd_enc);"
    "        print(ord(abstract(c)))"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end EnumReprCustom.")
  (list "2" "3"))

;; ============================================================
;; Enum with represents: onehot encoding
;; ============================================================

(make-test "enum-repr-onehot" "EnumReprOnehot"
  (list
    "(* Represents with onehot encoding *)"
    "interface EnumReprOnehot;"
    "  type ch = { a, b, c, d };"
    "  type ch_oh = represents ch as onehot;"
    "  type T <: process ();"
    "end EnumReprOnehot."
    ""
    "module EnumReprOnehot;"
    "  reveal T = process"
    "    chp {"
    "      var x : ch_oh;"
    "      begin"
    "        x := rep(ch.a, ch_oh);"
    "        print(ord(abstract(x)));"
    "        x := rep(ch.c, ch_oh);"
    "        print(ord(abstract(x)))"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end EnumReprOnehot.")
  (list "0" "2"))

;; ============================================================
;; Enum with represents: gray encoding
;; ============================================================

(make-test "enum-repr-gray" "EnumReprGray"
  (list
    "(* Represents with gray encoding *)"
    "interface EnumReprGray;"
    "  type level = { low, mid, high };"
    "  type level_g = represents level as gray;"
    "  type T <: process ();"
    "end EnumReprGray."
    ""
    "module EnumReprGray;"
    "  reveal T = process"
    "    chp {"
    "      var x : level_g;"
    "      begin"
    "        x := rep(level.low, level_g);"
    "        print(ord(abstract(x)));"
    "        x := rep(level.high, level_g);"
    "        print(ord(abstract(x)))"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end EnumReprGray.")
  (list "0" "2"))

;; ============================================================
;; Set of enum
;; ============================================================

(make-test "enum-set-basic" "EnumSetBasic"
  (list
    "(* Set of enum: membership, union, intersection *)"
    "interface EnumSetBasic;"
    "  type color = { red, green, blue, yellow };"
    "  type colorset = set of color;"
    "  type T <: process ();"
    "end EnumSetBasic."
    ""
    "module EnumSetBasic;"
    "  reveal T = process"
    "    chp {"
    "      var s : colorset;"
    "      begin"
    "        s := set of color { color.red, color.blue };"
    "        print(b2i(color.red in s));"
    "        print(b2i(color.green in s));"
    "        print(b2i(color.blue in s));"
    "        print(b2i(color.yellow in s))"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end EnumSetBasic.")
  (list "1" "0" "1" "0"))

(make-test "enum-set-ops" "EnumSetOps"
  (list
    "(* Set operations: union, intersection, difference *)"
    "interface EnumSetOps;"
    "  type flag = { a, b, c, d };"
    "  type flagset = set of flag;"
    "  type T <: process ();"
    "end EnumSetOps."
    ""
    "module EnumSetOps;"
    "  reveal T = process"
    "    chp {"
    "      var s1 : flagset;"
    "      var s2 : flagset;"
    "      var s3 : flagset;"
    "      begin"
    "        s1 := set of flag { flag.a, flag.b };"
    "        s2 := set of flag { flag.b, flag.c };"
    "        s3 := s1 + s2;"
    "        print(b2i(flag.a in s3));"
    "        print(b2i(flag.b in s3));"
    "        print(b2i(flag.c in s3));"
    "        print(b2i(flag.d in s3));"
    "        s3 := s1 * s2;"
    "        print(b2i(flag.a in s3));"
    "        print(b2i(flag.b in s3));"
    "        print(b2i(flag.c in s3));"
    "        s3 := s1 - s2;"
    "        print(b2i(flag.a in s3));"
    "        print(b2i(flag.b in s3))"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end EnumSetOps.")
  (list "1" "1" "1" "0" "0" "1" "0" "1" "0"))

;; ============================================================
;; Enum loop: iterate with succ
;; ============================================================

(make-test "enum-loop" "EnumLoop"
  (list
    "(* Loop over enum values using succ *)"
    "interface EnumLoop;"
    "  type digit = { zero, one, two, three, four };"
    "  type T <: process ();"
    "end EnumLoop."
    ""
    "module EnumLoop;"
    "  reveal T = process"
    "    chp {"
    "      var d : digit;"
    "      begin"
    "        d := first(digit);"
    "        *[ d # last(digit) ->"
    "          print(ord(d));"
    "          d := succ(d)"
    "        ];"
    "        print(ord(d))"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end EnumLoop.")
  (list "0" "1" "2" "3" "4"))

;; ============================================================
;; Enum equality and inequality
;; ============================================================

(make-test "enum-compare" "EnumCompare"
  (list
    "(* Enum equality and inequality *)"
    "interface EnumCompare;"
    "  type mode = { off, standby, active };"
    "  type T <: process ();"
    "end EnumCompare."
    ""
    "module EnumCompare;"
    "  reveal T = process"
    "    chp {"
    "      var m : mode;"
    "      begin"
    "        m := mode.standby;"
    "        print(b2i(m = mode.standby));"
    "        print(b2i(m # mode.standby));"
    "        print(b2i(m = mode.off));"
    "        print(b2i(m # mode.off))"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end EnumCompare.")
  (list "1" "0" "0" "1"))

;; ============================================================
;; Enum with many values (tests wider bit encoding)
;; ============================================================

(make-test "enum-wide" "EnumWide"
  (list
    "(* Enum with 16 values — needs 4 bits *)"
    "interface EnumWide;"
    "  type hex = { h0, h1, h2, h3, h4, h5, h6, h7,"
    "               h8, h9, hA, hB, hC, hD, hE, hF };"
    "  type T <: process ();"
    "end EnumWide."
    ""
    "module EnumWide;"
    "  reveal T = process"
    "    chp {"
    "      var h : hex;"
    "      begin"
    "        h := hex.h0;"
    "        print(ord(h));"
    "        h := hex.hF;"
    "        print(ord(h));"
    "        h := hex.h8;"
    "        print(ord(h))"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end EnumWide.")
  (list "0" "15" "8"))

;; ============================================================
;; Enum in record field
;; ============================================================

(make-test "enum-in-record" "EnumInRecord"
  (list
    "(* Enum as record field *)"
    "interface EnumInRecord;"
    "  type opcode = { add, sub, mul, halt };"
    "  type instr = record op : opcode; imm : bits[8]; end;"
    "  type T <: process ();"
    "end EnumInRecord."
    ""
    "module EnumInRecord;"
    "  reveal T = process"
    "    chp {"
    "      var i : instr;"
    "      begin"
    "        i.op := opcode.mul;"
    "        i.imm := 42;"
    "        print(ord(i.op));"
    "        print(i.imm);"
    "        [ i.op = opcode.add -> print(0)"
    "        [] i.op = opcode.sub -> print(1)"
    "        [] i.op = opcode.mul -> print(2)"
    "        [] i.op = opcode.halt -> print(3)"
    "        ]"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end EnumInRecord.")
  (list "2" "42" "2"))

;; ============================================================
;; Enum overflow: succ(last) should abort
;; ============================================================

(make-test "enum-succ-overflow" "EnumSuccOverflow"
  (list
    "(* succ(last(T)) must abort — out of range *)"
    "interface EnumSuccOverflow;"
    "  type tiny = { only, two };"
    "  type T <: process ();"
    "end EnumSuccOverflow."
    ""
    "module EnumSuccOverflow;"
    "  reveal T = process"
    "    chp {"
    "      var t : tiny;"
    "      begin"
    "        t := last(tiny);"
    "        t := succ(t)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end EnumSuccOverflow.")
  (list "ABORT"))

;; ============================================================
;; Enum pred underflow: pred(first) should abort
;; ============================================================

(make-test "enum-pred-underflow" "EnumPredUnderflow"
  (list
    "(* pred(first(T)) must abort — out of range *)"
    "interface EnumPredUnderflow;"
    "  type tiny = { only, two };"
    "  type T <: process ();"
    "end EnumPredUnderflow."
    ""
    "module EnumPredUnderflow;"
    "  reveal T = process"
    "    chp {"
    "      var t : tiny;"
    "      begin"
    "        t := first(tiny);"
    "        t := pred(t)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end EnumPredUnderflow.")
  (list "ABORT"))

;; ============================================================
;; Done
;; ============================================================

(display (string-append (n->s *test-count*) " enum tests generated"))
(newline)
