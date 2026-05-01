;; gen-scope-tests.scm -- Type aliasing and scoping tests for CHP-3.
;;
;; Tests type definitions in inner scopes, shadowing, and
;; type aliases at different nesting levels.
;;
;; Usage:
;;   cast3interp eval '(load "gen-scope-tests.scm")'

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
;; Module-level type alias
;; ============================================================

(make-test "scope-alias-basic" "ScopeAliasBasic"
  (list
    "(* Module-level type alias *)"
    "interface ScopeAliasBasic;"
    "  type word = bits[32];"
    "  type T <: process ();"
    "end ScopeAliasBasic."
    ""
    "module ScopeAliasBasic;"
    "  reveal T = process"
    "    chp {"
    "      var x : word;"
    "      begin"
    "        x := 4294967295;"
    "        x := x + 1;"
    "        print(x)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end ScopeAliasBasic.")
  (list "0"))

;; ============================================================
;; Multiple aliases for different widths
;; ============================================================

(make-test "scope-alias-multi" "ScopeAliasMulti"
  (list
    "(* Multiple type aliases *)"
    "interface ScopeAliasMulti;"
    "  type byte = bits[8];"
    "  type half = bits[16];"
    "  type word = bits[32];"
    "  type T <: process ();"
    "end ScopeAliasMulti."
    ""
    "module ScopeAliasMulti;"
    "  reveal T = process"
    "    chp {"
    "      var b : byte;"
    "      var h : half;"
    "      var w : word;"
    "      begin"
    "        b := 255; h := 1000; w := 100000;"
    "        print(b); print(h); print(w)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end ScopeAliasMulti.")
  (list "255" "1000" "100000"))

;; ============================================================
;; Type alias used in record
;; ============================================================

(make-test "scope-alias-record" "ScopeAliasRecord"
  (list
    "(* Type alias used in record field *)"
    "interface ScopeAliasRecord;"
    "  type word = bits[32];"
    "  type regidx = bits[5];"
    "  type instr = record"
    "    op   : bits[6];"
    "    dest : regidx;"
    "    val  : word;"
    "  end;"
    "  type T <: process ();"
    "end ScopeAliasRecord."
    ""
    "module ScopeAliasRecord;"
    "  reveal T = process"
    "    chp {"
    "      var i : instr;"
    "      begin"
    "        i.op := 7;"
    "        i.dest := 31;"
    "        i.val := 12345;"
    "        print(i.op); print(i.dest); print(i.val)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end ScopeAliasRecord.")
  (list "7" "31" "12345"))

;; ============================================================
;; Type alias used in procedure parameter
;; ============================================================

(make-test "scope-alias-proc" "ScopeAliasProc"
  (list
    "(* Type alias in procedure signature *)"
    "interface ScopeAliasProc;"
    "  type word = bits[32];"
    "  procedure double(-x : word) : word;"
    "  type T <: process ();"
    "end ScopeAliasProc."
    ""
    "module ScopeAliasProc;"
    "  procedure double(-x : word) : word ="
    "  begin"
    "    double := x + x"
    "  end double;"
    ""
    "  reveal T = process"
    "    chp {"
    "      var v : word;"
    "      begin"
    "        v := 100;"
    "        v := double(v);"
    "        print(v)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end ScopeAliasProc.")
  (list "200"))

;; ============================================================
;; Type def inside chp block (process-local type)
;; ============================================================

(make-test "scope-local-type" "ScopeLocalType"
  (list
    "(* Type defined inside chp body *)"
    "interface ScopeLocalType;"
    "  type T <: process ();"
    "end ScopeLocalType."
    ""
    "module ScopeLocalType;"
    "  reveal T = process"
    "    chp {"
    "      type counter = bits[16];"
    "      var c : counter;"
    "      begin"
    "        c := 1000;"
    "        c := c + 1;"
    "        print(c)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end ScopeLocalType.")
  (list "1001"))

;; ============================================================
;; Type def inside var..begin..end block
;; ============================================================

(make-test "scope-block-type" "ScopeBlockType"
  (list
    "(* Type defined inside a block *)"
    "interface ScopeBlockType;"
    "  type T <: process ();"
    "end ScopeBlockType."
    ""
    "module ScopeBlockType;"
    "  reveal T = process"
    "    chp {"
    "      begin"
    "        var"
    "          type narrow = bits[4];"
    "          x : narrow;"
    "        begin"
    "          x := 15;"
    "          x := x + 1;"
    "          print(x)"
    "        end"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end ScopeBlockType.")
  (list "0"))

;; ============================================================
;; Shadowing: inner scope redefines a type name
;; ============================================================

(make-test "scope-shadow-type" "ScopeShadowType"
  (list
    "(* Inner scope shadows outer type alias *)"
    "interface ScopeShadowType;"
    "  type word = bits[32];"
    "  type T <: process ();"
    "end ScopeShadowType."
    ""
    "module ScopeShadowType;"
    "  reveal T = process"
    "    chp {"
    "      var outer : word;  (* bits[32] *)"
    "      begin"
    "        outer := 4294967295;"
    "        print(outer);"
    "        var"
    "          type word = bits[8];  (* shadow! *)"
    "          inner : word;  (* now bits[8] *)"
    "        begin"
    "          inner := 255;"
    "          inner := inner + 1;"
    "          print(inner)"
    "        end"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end ScopeShadowType.")
  (list "4294967295" "0"))

;; ============================================================
;; Shadowing with different type kind (bits -> nat)
;; ============================================================

(make-test "scope-shadow-kind" "ScopeShadowKind"
  (list
    "(* Shadow type alias with different type kind *)"
    "interface ScopeShadowKind;"
    "  type num = bits[8];  (* wrapping *)"
    "  type T <: process ();"
    "end ScopeShadowKind."
    ""
    "module ScopeShadowKind;"
    "  reveal T = process"
    "    chp {"
    "      var x : num;  (* bits[8], wraps *)"
    "      begin"
    "        x := 200;"
    "        print(x);"
    "        var"
    "          type num = nat[0..100];  (* shadow with checked! *)"
    "          y : num;"
    "        begin"
    "          y := 50;"
    "          print(y)"
    "        end"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end ScopeShadowKind.")
  (list "200" "50"))

;; ============================================================
;; Nested shadowing: three levels
;; ============================================================

(make-test "scope-shadow-deep" "ScopeShadowDeep"
  (list
    "(* Three levels of type shadowing *)"
    "interface ScopeShadowDeep;"
    "  type val = bits[32];"
    "  type T <: process ();"
    "end ScopeShadowDeep."
    ""
    "module ScopeShadowDeep;"
    "  reveal T = process"
    "    chp {"
    "      var a : val;  (* bits[32] *)"
    "      begin"
    "        a := 100000;"
    "        print(a);"
    "        var"
    "          type val = bits[16];  (* shadow to 16 *)"
    "          b : val;"
    "        begin"
    "          b := 50000;"
    "          print(b);"
    "          var"
    "            type val = bits[8];  (* shadow to 8 *)"
    "            c : val;"
    "          begin"
    "            c := 200;"
    "            print(c)"
    "          end"
    "        end"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end ScopeShadowDeep.")
  (list "100000" "50000" "200"))

;; ============================================================
;; Type alias to record, shadowed with different record
;; ============================================================

(make-test "scope-shadow-record" "ScopeShadowRecord"
  (list
    "(* Shadow a record type alias with a different record *)"
    "interface ScopeShadowRecord;"
    "  type pair = record x : bits[8]; y : bits[8]; end;"
    "  type T <: process ();"
    "end ScopeShadowRecord."
    ""
    "module ScopeShadowRecord;"
    "  reveal T = process"
    "    chp {"
    "      var p1 : pair;"
    "      begin"
    "        p1.x := 10; p1.y := 20;"
    "        print(p1.x); print(p1.y);"
    "        var"
    "          type pair = record a : bits[16]; b : bits[16]; end;"
    "          p2 : pair;  (* different record! *)"
    "        begin"
    "          p2.a := 1000; p2.b := 2000;"
    "          print(p2.a); print(p2.b)"
    "        end"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end ScopeShadowRecord.")
  (list "10" "20" "1000" "2000"))

;; ============================================================
;; Type alias chain: type a = bits[8]; type b = a; var x : b
;; ============================================================

(make-test "scope-alias-chain" "ScopeAliasChain"
  (list
    "(* Chained type aliases *)"
    "interface ScopeAliasChain;"
    "  type byte = bits[8];"
    "  type octet = byte;"
    "  type T <: process ();"
    "end ScopeAliasChain."
    ""
    "module ScopeAliasChain;"
    "  reveal T = process"
    "    chp {"
    "      var x : octet;"
    "      begin"
    "        x := 255;"
    "        x := x + 1;"
    "        print(x)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end ScopeAliasChain.")
  (list "0"))

;; ============================================================
;; Type alias from imported interface
;; ============================================================

;; This needs two files -- skip for now, the multi-file
;; infrastructure handles it differently.

;; ============================================================
;; Type used before definition (M3 unordered declarations)
;; ============================================================

(make-test "scope-forward-type" "ScopeForwardType"
  (list
    "(* Type used before its definition in same scope *)"
    "interface ScopeForwardType;"
    "  procedure make(-x : bits[8]) : pair;"
    "  type pair = record a : bits[8]; b : bits[8]; end;"
    "  type T <: process ();"
    "end ScopeForwardType."
    ""
    "module ScopeForwardType;"
    "  procedure make(-x : bits[8]) : pair ="
    "  begin"
    "    make.a := x;"
    "    make.b := x + 1"
    "  end make;"
    ""
    "  reveal T = process"
    "    chp {"
    "      var p : pair;"
    "      begin"
    "        p := make(10);"
    "        print(p.a); print(p.b)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end ScopeForwardType.")
  (list "10" "11"))

;; ============================================================
;; Procedure-local type
;; ============================================================

(make-test "scope-proc-local-type" "ScopeProcLocalType"
  (list
    "(* Type defined inside a procedure *)"
    "interface ScopeProcLocalType;"
    "  procedure compute(-x : bits[8]) : bits[8];"
    "  type T <: process ();"
    "end ScopeProcLocalType."
    ""
    "module ScopeProcLocalType;"
    "  procedure compute(-x : bits[8]) : bits[8] ="
    "  type narrow = bits[4];"
    "  var lo : narrow;"
    "  begin"
    "    lo := x & 15;"
    "    compute := lo"
    "  end compute;"
    ""
    "  reveal T = process"
    "    chp {"
    "      var r : bits[8];"
    "      begin"
    "        r := compute(171);"
    "        print(r)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end ScopeProcLocalType.")
  (list "11"))

;; ============================================================
;; Done
;; ============================================================

(display (string-append (n->s *test-count*) " scope tests generated"))
(newline)
