;; gen-record-tests.scm -- Record type test generator for CHP-3.
;;
;; Generates tests for records containing every CHP-3 base type,
;; nesting patterns, array combinations, and procedure/task boundaries.
;;
;; Usage:
;;   cast3interp eval '(load "gen-record-tests.scm")'

(define *test-count* 0)

(define (write-file path lines)
  (call-with-output-file path
    (lambda (port)
      (for-each (lambda (line)
                  (display line port)
                  (newline port))
                lines))))

(define (n->s n) (number->string n))

;; Remove hyphens from a string (for valid M3 identifiers)
(define (dehyphen s)
  (list->string (filter (lambda (c) (not (char=? c #\-)))
                        (string->list s))))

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
;; Base type descriptors
;; Each: (tag cast3-decl assign-expr print-expr expected-val)
;; tag is a short name for test naming
;; ============================================================

(define *base-types*
  '(;; Unsigned truncating
    (bits1    "bits[1]"    "1"      "r.F"      "1"       #f)
    (bits4    "bits[4]"    "15"     "r.F"      "15"      #f)
    (bits8    "bits[8]"    "200"    "r.F"      "200"     #f)
    (bits16   "bits[16]"   "50000"  "r.F"      "50000"   #f)
    (bits32   "bits[32]"   "3000000000" "r.F"  "3000000000" #f)
    ;; Signed truncating
    (sbits8   "sbits[8]"   "-100"   "r.F"      "-100"    #f)
    (sbits16  "sbits[16]"  "-30000" "r.F"      "-30000"  #f)
    ;; Checked unsigned
    (nat8     "nat[8]"     "200"    "r.F"      "200"     #f)
    (nat-rng  "nat[0..100]" "50"   "r.F"      "50"      #f)
    ;; Checked signed
    (int8     "int[8]"     "-100"   "r.F"      "-100"    #f)
    (int-rng  "int[-50..50]" "-25"  "r.F"      "-25"     #f)
    ;; Unbounded
    (nat-unb  "nat"        "999999" "r.F"      "999999"  #f)
    (int-unb  "int"        "-999999" "r.F"     "-999999" #f)
    ;; Boolean
    (bool-t   "bool"       "true"   "b2i(r.F)" "1"       #t)
    (bool-f   "bool"       "false"  "b2i(r.F)" "0"       #t)
    ))

;; ============================================================
;; Category 1: Single field of each base type
;; ============================================================

(for-each
 (lambda (bt)
   (let* ((tag     (car bt))
          (ty-str  (cadr bt))
          (val     (caddr bt))
          (prn     (cadddr bt))
          (expect  (car (cddddr bt)))
          (name    (string-append "rec-1f-" (symbol->string tag)))
          (mod     (string-append "Rec1f" (dehyphen (symbol->string tag)))))
     (make-test name mod
       (list
         (string-append "(* Record with single " ty-str " field *)")
         (string-append "interface " mod ";")
         (string-append "  type R = record F : " ty-str "; end;")
         "  type T <: process ();"
         (string-append "end " mod ".")
         ""
         (string-append "module " mod ";")
         "  reveal T = process"
         "    chp {"
         "      var r : R;"
         "      begin"
         (string-append "        r.F := " val ";")
         (string-append "        print(" prn ")")
         "      end"
         "    }"
         "  end;"
         "begin"
         (string-append "end " mod "."))
       (list expect))))
 *base-types*)

;; ============================================================
;; Category 2: Two fields of different types (pairwise)
;; ============================================================

(define (make-pair-test bt1 bt2)
  (let* ((tag1 (car bt1)) (tag2 (car bt2))
         (ty1  (cadr bt1)) (ty2  (cadr bt2))
         (val1 (caddr bt1)) (val2 (caddr bt2))
         (prn1 (cadddr bt1)) (prn2 (cadddr bt2))
         (exp1 (car (cddddr bt1))) (exp2 (car (cddddr bt2)))
         (name (string-append "rec-2f-" (symbol->string tag1)
                              "-" (symbol->string tag2)))
         (mod  (string-append "Rec2f" (dehyphen (symbol->string tag1))
                              (dehyphen (symbol->string tag2)))))
    ;; Replace F with F1/F2 in print expressions
    (let ((prn1x (if (string=? prn1 "r.F") "r.F1"
                     (string-append "b2i(r.F1)")))
          (prn2x (if (string=? prn2 "r.F") "r.F2"
                     (string-append "b2i(r.F2)"))))
      (make-test name mod
        (list
          (string-append "(* Record: " ty1 " + " ty2 " *)")
          (string-append "interface " mod ";")
          (string-append "  type R = record F1 : " ty1 "; F2 : " ty2 "; end;")
          "  type T <: process ();"
          (string-append "end " mod ".")
          ""
          (string-append "module " mod ";")
          "  reveal T = process"
          "    chp {"
          "      var r : R;"
          "      begin"
          (string-append "        r.F1 := " val1 ";")
          (string-append "        r.F2 := " val2 ";")
          (string-append "        print(" prn1x ");")
          (string-append "        print(" prn2x ")")
          "      end"
          "    }"
          "  end;"
          "begin"
          (string-append "end " mod "."))
        (list exp1 exp2)))))

;; Generate pairs: each type with bits[8], bool, nat (unbounded), sbits[8]
(let ((partners (list
        (list-ref *base-types* 2)   ;; bits8
        (list-ref *base-types* 13)  ;; bool-t
        (list-ref *base-types* 11)  ;; nat-unb
        (list-ref *base-types* 5)   ;; sbits8
        )))
  (for-each
   (lambda (bt)
     (for-each
      (lambda (partner)
        (if (not (eq? (car bt) (car partner)))
            (make-pair-test bt partner)))
      partners))
   *base-types*))

;; ============================================================
;; Category 3: Enum fields
;; ============================================================

(make-test "rec-enum-field" "RecEnumField"
  (list
    "(* Record with enum field *)"
    "interface RecEnumField;"
    "  type color = { red, green, blue };"
    "  type R = record c : color; x : bits[8]; end;"
    "  type T <: process ();"
    "end RecEnumField."
    ""
    "module RecEnumField;"
    "  reveal T = process"
    "    chp {"
    "      var r : R;"
    "      begin"
    "        r.c := color.green;"
    "        r.x := 42;"
    "        print(ord(r.c));"
    "        print(r.x)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end RecEnumField.")
  (list "1" "42"))

;; ============================================================
;; Category 4: Represents fields
;; ============================================================

(make-test "rec-represents-field" "RecRepresentsField"
  (list
    "(* Record with represents-encoded enum field *)"
    "interface RecRepresentsField;"
    "  type state = { idle, run, halt };"
    "  type state_enc = represents state as { state.idle = 0, state.run = 5, state.halt = 7 };"
    "  type R = record mode : state_enc; data : bits[8]; end;"
    "  type T <: process ();"
    "end RecRepresentsField."
    ""
    "module RecRepresentsField;"
    "  reveal T = process"
    "    chp {"
    "      var r : R;"
    "      begin"
    "        r.mode := rep(state.run, state_enc);"
    "        r.data := 99;"
    "        print(ord(abstract(r.mode)));"
    "        print(r.data)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end RecRepresentsField.")
  (list "1" "99"))

(make-test "rec-represents-onehot" "RecRepresentsOnehot"
  (list
    "(* Record with onehot-encoded enum *)"
    "interface RecRepresentsOnehot;"
    "  type phase = { fetch, decode, execute, writeback };"
    "  type phase_oh = represents phase as onehot;"
    "  type R = record p : phase_oh; valid : bool; end;"
    "  type T <: process ();"
    "end RecRepresentsOnehot."
    ""
    "module RecRepresentsOnehot;"
    "  reveal T = process"
    "    chp {"
    "      var r : R;"
    "      begin"
    "        r.p := rep(phase.execute, phase_oh);"
    "        r.valid := true;"
    "        print(ord(abstract(r.p)));"
    "        print(b2i(r.valid))"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end RecRepresentsOnehot.")
  (list "2" "1"))

;; ============================================================
;; Category 5: Set fields
;; ============================================================

(make-test "rec-set-field" "RecSetField"
  (list
    "(* Record with set field *)"
    "interface RecSetField;"
    "  type color = { red, green, blue };"
    "  type colorset = set of color;"
    "  type R = record flags : colorset; tag : bits[8]; end;"
    "  type T <: process ();"
    "end RecSetField."
    ""
    "module RecSetField;"
    "  reveal T = process"
    "    chp {"
    "      var r : R;"
    "      begin"
    "        r.flags := set of color { color.red, color.blue };"
    "        r.tag := 7;"
    "        print(b2i(color.red in r.flags));"
    "        print(b2i(color.green in r.flags));"
    "        print(b2i(color.blue in r.flags));"
    "        print(r.tag)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end RecSetField.")
  (list "1" "0" "1" "7"))

;; ============================================================
;; Category 6: String fields
;; ============================================================

(make-test "rec-string-field" "RecStringField"
  (list
    "(* Record with string field *)"
    "interface RecStringField;"
    "  type R = record msg : string; code : bits[8]; end;"
    "  type T <: process ();"
    "end RecStringField."
    ""
    "module RecStringField;"
    "  reveal T = process"
    "    chp {"
    "      var r : R;"
    "      begin"
    "        r.msg := \"hello\";"
    "        r.code := 42;"
    "        print(r.msg);"
    "        print(r.code)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end RecStringField.")
  (list "hello" "42"))

;; ============================================================
;; Category 7: Records in records (nesting)
;; ============================================================

(make-test "rec-nest-2" "RecNest2"
  (list
    "(* Two-level record nesting *)"
    "interface RecNest2;"
    "  type inner = record a : bits[8]; b : bool; end;"
    "  type outer = record tag : bits[4]; data : inner; end;"
    "  type T <: process ();"
    "end RecNest2."
    ""
    "module RecNest2;"
    "  reveal T = process"
    "    chp {"
    "      var o : outer;"
    "      begin"
    "        o.tag := 9;"
    "        o.data.a := 42;"
    "        o.data.b := true;"
    "        print(o.tag);"
    "        print(o.data.a);"
    "        print(b2i(o.data.b))"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end RecNest2.")
  (list "9" "42" "1"))

(make-test "rec-nest-3" "RecNest3"
  (list
    "(* Three-level record nesting *)"
    "interface RecNest3;"
    "  type L1 = record x : bits[8]; end;"
    "  type L2 = record a : L1; y : sbits[8]; end;"
    "  type L3 = record data : L2; tag : bits[4]; end;"
    "  type T <: process ();"
    "end RecNest3."
    ""
    "module RecNest3;"
    "  reveal T = process"
    "    chp {"
    "      var r : L3;"
    "      begin"
    "        r.tag := 5;"
    "        r.data.y := -42;"
    "        r.data.a.x := 99;"
    "        print(r.tag);"
    "        print(r.data.y);"
    "        print(r.data.a.x)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end RecNest3.")
  (list "5" "-42" "99"))

(make-test "rec-nest-unbounded" "RecNestUnbounded"
  (list
    "(* Nested record with unbounded nat field *)"
    "interface RecNestUnbounded;"
    "  type payload = record big : nat; tag : bits[8]; end;"
    "  type wrapper = record hdr : bits[4]; body : payload; end;"
    "  type T <: process ();"
    "end RecNestUnbounded."
    ""
    "module RecNestUnbounded;"
    "  reveal T = process"
    "    chp {"
    "      var w : wrapper;"
    "      begin"
    "        w.hdr := 3;"
    "        w.body.tag := 7;"
    "        w.body.big := 1;"
    "        w.body.big := w.body.big << 100;"
    "        print(w.hdr);"
    "        print(w.body.tag);"
    "        print(w.body.big)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end RecNestUnbounded.")
  (list "3" "7" "1267650600228229401496703205376"))

(make-test "rec-nest-bool-deep" "RecNestBoolDeep"
  (list
    "(* Boolean survives 3 levels of nesting *)"
    "interface RecNestBoolDeep;"
    "  type L1 = record flag : bool; end;"
    "  type L2 = record inner : L1; end;"
    "  type L3 = record deep : L2; end;"
    "  type T <: process ();"
    "end RecNestBoolDeep."
    ""
    "module RecNestBoolDeep;"
    "  reveal T = process"
    "    chp {"
    "      var r : L3;"
    "      begin"
    "        r.deep.inner.flag := true;"
    "        print(b2i(r.deep.inner.flag));"
    "        r.deep.inner.flag := false;"
    "        print(b2i(r.deep.inner.flag))"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end RecNestBoolDeep.")
  (list "1" "0"))

;; ============================================================
;; Category 8: Arrays of records
;; ============================================================

(make-test "rec-array-basic" "RecArrayBasic"
  (list
    "(* Array of records *)"
    "interface RecArrayBasic;"
    "  type entry = record key : bits[8]; value : bits[16]; end;"
    "  type T <: process ();"
    "end RecArrayBasic."
    ""
    "module RecArrayBasic;"
    "  reveal T = process"
    "    chp {"
    "      var tbl : array[0..3] of entry;"
    "      begin"
    "        tbl[0].key := 1; tbl[0].value := 100;"
    "        tbl[1].key := 2; tbl[1].value := 200;"
    "        tbl[2].key := 3; tbl[2].value := 300;"
    "        tbl[3].key := 4; tbl[3].value := 400;"
    "        print(tbl[2].key);"
    "        print(tbl[2].value)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end RecArrayBasic.")
  (list "3" "300"))

(make-test "rec-array-loop" "RecArrayLoop"
  (list
    "(* Array of records filled in a loop *)"
    "interface RecArrayLoop;"
    "  type pair = record a : bits[8]; b : bits[8]; end;"
    "  type T <: process ();"
    "end RecArrayLoop."
    ""
    "module RecArrayLoop;"
    "  reveal T = process"
    "    chp {"
    "      var arr : array[0..7] of pair;"
    "      var i : bits[8];"
    "      begin"
    "        i := 0;"
    "        *[ i < 8 ->"
    "          arr[i].a := i;"
    "          arr[i].b := i * 10;"
    "          i := i + 1"
    "        ];"
    "        print(arr[0].a); print(arr[0].b);"
    "        print(arr[7].a); print(arr[7].b)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end RecArrayLoop.")
  (list "0" "0" "7" "70"))

(make-test "rec-array-nested" "RecArrayNested"
  (list
    "(* Array of nested records *)"
    "interface RecArrayNested;"
    "  type inner = record x : bits[8]; end;"
    "  type outer = record tag : bits[4]; data : inner; end;"
    "  type T <: process ();"
    "end RecArrayNested."
    ""
    "module RecArrayNested;"
    "  reveal T = process"
    "    chp {"
    "      var arr : array[0..3] of outer;"
    "      begin"
    "        arr[0].tag := 1; arr[0].data.x := 10;"
    "        arr[1].tag := 2; arr[1].data.x := 20;"
    "        arr[2].tag := 3; arr[2].data.x := 30;"
    "        arr[3].tag := 4; arr[3].data.x := 40;"
    "        print(arr[2].tag);"
    "        print(arr[2].data.x)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end RecArrayNested.")
  (list "3" "30"))

;; ============================================================
;; Category 9: Records with array fields
;; ============================================================

(make-test "rec-with-array" "RecWithArray"
  (list
    "(* Record containing an array field *)"
    "interface RecWithArray;"
    "  type block = record tag : bits[8]; data : array[0..3] of bits[8]; end;"
    "  type T <: process ();"
    "end RecWithArray."
    ""
    "module RecWithArray;"
    "  reveal T = process"
    "    chp {"
    "      var b : block;"
    "      begin"
    "        b.tag := 99;"
    "        b.data[0] := 10; b.data[1] := 20;"
    "        b.data[2] := 30; b.data[3] := 40;"
    "        print(b.tag);"
    "        print(b.data[0]);"
    "        print(b.data[3])"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end RecWithArray.")
  (list "99" "10" "40"))

(make-test "rec-with-array-of-rec" "RecWithArrayOfRec"
  (list
    "(* Record containing array of records *)"
    "interface RecWithArrayOfRec;"
    "  type entry = record key : bits[8]; value : bits[8]; end;"
    "  type table = record count : bits[8]; entries : array[0..3] of entry; end;"
    "  type T <: process ();"
    "end RecWithArrayOfRec."
    ""
    "module RecWithArrayOfRec;"
    "  reveal T = process"
    "    chp {"
    "      var t : table;"
    "      begin"
    "        t.count := 2;"
    "        t.entries[0].key := 10; t.entries[0].value := 100;"
    "        t.entries[1].key := 20; t.entries[1].value := 200;"
    "        print(t.count);"
    "        print(t.entries[0].key);"
    "        print(t.entries[1].value)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end RecWithArrayOfRec.")
  (list "2" "10" "200"))

;; ============================================================
;; Category 10: Record as procedure parameter (all directions)
;; ============================================================

(make-test "rec-proc-value-param" "RecProcValueParam"
  (list
    "(* Record as value (-) procedure parameter *)"
    "interface RecProcValueParam;"
    "  type pair = record x : bits[16]; y : bits[16]; end;"
    "  procedure sum(-p : pair) : bits[16];"
    "  type T <: process ();"
    "end RecProcValueParam."
    ""
    "module RecProcValueParam;"
    "  procedure sum(-p : pair) : bits[16] ="
    "  begin"
    "    sum := p.x + p.y"
    "  end sum;"
    "  reveal T = process"
    "    chp {"
    "      var p : pair; var s : bits[16];"
    "      begin"
    "        p.x := 100; p.y := 200;"
    "        s := sum(p);"
    "        print(s)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end RecProcValueParam.")
  (list "300"))

(make-test "rec-proc-var-param" "RecProcVarParam"
  (list
    "(* Record as VAR (+-) procedure parameter *)"
    "interface RecProcVarParam;"
    "  type pair = record x : bits[16]; y : bits[16]; end;"
    "  procedure swap(+-p : pair);"
    "  type T <: process ();"
    "end RecProcVarParam."
    ""
    "module RecProcVarParam;"
    "  procedure swap(+-p : pair) ="
    "  var tmp : bits[16];"
    "  begin"
    "    tmp := p.x; p.x := p.y; p.y := tmp"
    "  end swap;"
    "  reveal T = process"
    "    chp {"
    "      var p : pair;"
    "      begin"
    "        p.x := 111; p.y := 222;"
    "        swap(p);"
    "        print(p.x); print(p.y)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end RecProcVarParam.")
  (list "222" "111"))

(make-test "rec-proc-out-param" "RecProcOutParam"
  (list
    "(* Record as out (+) procedure parameter *)"
    "interface RecProcOutParam;"
    "  type pair = record x : bits[16]; y : bits[16]; end;"
    "  procedure make(+p : pair; -a : bits[16]; -b : bits[16]);"
    "  type T <: process ();"
    "end RecProcOutParam."
    ""
    "module RecProcOutParam;"
    "  procedure make(+p : pair; -a : bits[16]; -b : bits[16]) ="
    "  begin"
    "    p.x := a; p.y := b"
    "  end make;"
    "  reveal T = process"
    "    chp {"
    "      var p : pair;"
    "      begin"
    "        make(p, 42, 99);"
    "        print(p.x); print(p.y)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end RecProcOutParam.")
  (list "42" "99"))

(make-test "rec-proc-return" "RecProcReturn"
  (list
    "(* Procedure returning a record *)"
    "interface RecProcReturn;"
    "  type pair = record x : bits[16]; y : bits[16]; end;"
    "  procedure make_pair(-a : bits[16]; -b : bits[16]) : pair;"
    "  type T <: process ();"
    "end RecProcReturn."
    ""
    "module RecProcReturn;"
    "  procedure make_pair(-a : bits[16]; -b : bits[16]) : pair ="
    "  begin"
    "    make_pair.x := a; make_pair.y := b"
    "  end make_pair;"
    "  reveal T = process"
    "    chp {"
    "      var p : pair;"
    "      begin"
    "        p := make_pair(42, 99);"
    "        print(p.x); print(p.y)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end RecProcReturn.")
  (list "42" "99"))

(make-test "rec-proc-bool-field" "RecProcBoolField"
  (list
    "(* Procedure reads boolean field from record — type must survive *)"
    "interface RecProcBoolField;"
    "  type result = record value : bits[8]; valid : bool; end;"
    "  procedure is_valid(-r : result) : bool;"
    "  type T <: process ();"
    "end RecProcBoolField."
    ""
    "module RecProcBoolField;"
    "  procedure is_valid(-r : result) : bool ="
    "  begin"
    "    is_valid := r.valid"
    "  end is_valid;"
    "  reveal T = process"
    "    chp {"
    "      var r : result; var ok : bool;"
    "      begin"
    "        r.value := 42; r.valid := true;"
    "        ok := is_valid(r);"
    "        print(r.value); print(b2i(ok))"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end RecProcBoolField.")
  (list "42" "1"))

;; ============================================================
;; Category 11: Record in task parameter
;; ============================================================

(make-test "rec-task-var-param" "RecTaskVarParam"
  (list
    "(* Record as VAR task parameter *)"
    "interface RecTaskVarParam;"
    "  type pair = record x : bits[8]; y : bits[8]; end;"
    "  type T <: process ();"
    "end RecTaskVarParam."
    ""
    "module RecTaskVarParam;"
    "  reveal T = process"
    "    chp {"
    "      task fill(+-p : pair; -a : bits[8]; -b : bits[8]) ="
    "      begin"
    "        p.x := a; p.y := b"
    "      end fill;"
    "      var r : pair;"
    "      begin"
    "        fill(r, 11, 22);"
    "        print(r.x); print(r.y)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end RecTaskVarParam.")
  (list "11" "22"))

;; ============================================================
;; Category 12: Whole record copy
;; ============================================================

(make-test "rec-copy" "RecCopy"
  (list
    "(* Whole record assignment *)"
    "interface RecCopy;"
    "  type triple = record a : bits[8]; b : bits[8]; c : bits[8]; end;"
    "  type T <: process ();"
    "end RecCopy."
    ""
    "module RecCopy;"
    "  reveal T = process"
    "    chp {"
    "      var x : triple; var y : triple;"
    "      begin"
    "        x.a := 1; x.b := 2; x.c := 3;"
    "        y := x;"
    "        print(y.a); print(y.b); print(y.c)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end RecCopy.")
  (list "1" "2" "3"))

;; ============================================================
;; Category 13: Overflow in record fields
;; ============================================================

(make-test "rec-bits-wrap" "RecBitsWrap"
  (list
    "(* bits field wraps *)"
    "interface RecBitsWrap;"
    "  type R = record cnt : bits[8]; end;"
    "  type T <: process ();"
    "end RecBitsWrap."
    ""
    "module RecBitsWrap;"
    "  reveal T = process"
    "    chp {"
    "      var r : R;"
    "      begin"
    "        r.cnt := 255;"
    "        r.cnt := r.cnt + 1;"
    "        print(r.cnt)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end RecBitsWrap.")
  (list "0"))

(make-test "rec-sbits-wrap" "RecSbitsWrap"
  (list
    "(* sbits field wraps *)"
    "interface RecSbitsWrap;"
    "  type R = record x : sbits[8]; end;"
    "  type T <: process ();"
    "end RecSbitsWrap."
    ""
    "module RecSbitsWrap;"
    "  reveal T = process"
    "    chp {"
    "      var r : R;"
    "      begin"
    "        r.x := 127; r.x := r.x + 1;"
    "        print(r.x)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end RecSbitsWrap.")
  (list "-128"))

(make-test "rec-nat-overflow" "RecNatOverflow"
  (list
    "(* nat field in record — overflow must abort *)"
    "interface RecNatOverflow;"
    "  type R = record x : nat[0..255]; end;"
    "  type T <: process ();"
    "end RecNatOverflow."
    ""
    "module RecNatOverflow;"
    "  reveal T = process"
    "    chp {"
    "      var r : R;"
    "      begin"
    "        r.x := 255;"
    "        r.x := r.x + 1"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end RecNatOverflow.")
  (list "ABORT"))

;; ============================================================
;; Done
;; ============================================================

(display (string-append (n->s *test-count*) " record tests generated"))
(newline)
