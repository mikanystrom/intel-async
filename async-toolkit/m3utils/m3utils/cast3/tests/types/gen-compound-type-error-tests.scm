;; gen-compound-type-error-tests.scm -- Type error tests for compound types.
;;
;; Tests that the semantic checker rejects illegal operations involving
;; arrays, records, bit ranges, enums, and combinations thereof.
;;
;; Usage:
;;   cast3interp eval '(load "gen-compound-type-error-tests.scm")'

(define *test-count* 0)

(define (write-file path lines)
  (call-with-output-file path
    (lambda (port)
      (for-each (lambda (line)
                  (display line port)
                  (newline port))
                lines))))

(define (n->s n) (number->string n))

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
;; Array element type mismatch
;; ============================================================

(make-error-test "typerr-array-elem-type" "TypeerrArrayElemType"
  (list
    "(* ERROR: array of bits[8] is not array of nat[8] *)"
    "interface TypeerrArrayElemType;"
    "  type T <: process ();"
    "end TypeerrArrayElemType."
    ""
    "module TypeerrArrayElemType;"
    "  reveal T = process"
    "    chp {"
    "      var a : array[0..3] of bits[8];"
    "      var b : array[0..3] of nat[8];"
    "      begin"
    "        a := b   (* ERROR: different element types *)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end TypeerrArrayElemType."))

;; ============================================================
;; Array size mismatch
;; ============================================================

(make-error-test "typerr-array-size" "TypeerrArraySize"
  (list
    "(* ERROR: arrays of different sizes *)"
    "interface TypeerrArraySize;"
    "  type T <: process ();"
    "end TypeerrArraySize."
    ""
    "module TypeerrArraySize;"
    "  reveal T = process"
    "    chp {"
    "      var a : array[0..3] of bits[8];"
    "      var b : array[0..7] of bits[8];"
    "      begin"
    "        a := b   (* ERROR: different sizes *)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end TypeerrArraySize."))

;; ============================================================
;; Record field type mismatch
;; ============================================================

(make-error-test "typerr-record-field-type" "TypeerrRecordFieldType"
  (list
    "(* ERROR: records with different field types *)"
    "interface TypeerrRecordFieldType;"
    "  type r1 = record x : bits[8]; y : bits[8]; end;"
    "  type r2 = record x : bits[16]; y : bits[8]; end;"
    "  type T <: process ();"
    "end TypeerrRecordFieldType."
    ""
    "module TypeerrRecordFieldType;"
    "  reveal T = process"
    "    chp {"
    "      var a : r1;"
    "      var b : r2;"
    "      begin"
    "        a := b   (* ERROR: field x is different width *)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end TypeerrRecordFieldType."))

;; ============================================================
;; Record field count mismatch
;; ============================================================

(make-error-test "typerr-record-field-count" "TypeerrRecordFieldCount"
  (list
    "(* ERROR: records with different number of fields *)"
    "interface TypeerrRecordFieldCount;"
    "  type r1 = record x : bits[8]; end;"
    "  type r2 = record x : bits[8]; y : bits[8]; end;"
    "  type T <: process ();"
    "end TypeerrRecordFieldCount."
    ""
    "module TypeerrRecordFieldCount;"
    "  reveal T = process"
    "    chp {"
    "      var a : r1;"
    "      var b : r2;"
    "      begin"
    "        a := b   (* ERROR: different field count *)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end TypeerrRecordFieldCount."))

;; ============================================================
;; Bit range on non-integer type
;; ============================================================

(make-error-test "typerr-bitrange-bool" "TypeerrBitrangeBool"
  (list
    "(* ERROR: bit range on boolean *)"
    "interface TypeerrBitrangeBool;"
    "  type T <: process ();"
    "end TypeerrBitrangeBool."
    ""
    "module TypeerrBitrangeBool;"
    "  reveal T = process"
    "    chp {"
    "      var b : bool;"
    "      var n : bits[8];"
    "      begin"
    "        b := true;"
    "        n := b{3:0}   (* ERROR: bit range on bool *)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end TypeerrBitrangeBool."))

(make-error-test "typerr-bitrange-enum" "TypeerrBitrangeEnum"
  (list
    "(* ERROR: bit range on enum *)"
    "interface TypeerrBitrangeEnum;"
    "  type color = { red, green, blue };"
    "  type T <: process ();"
    "end TypeerrBitrangeEnum."
    ""
    "module TypeerrBitrangeEnum;"
    "  reveal T = process"
    "    chp {"
    "      var c : color;"
    "      var n : bits[8];"
    "      begin"
    "        c := color.red;"
    "        n := c{1:0}   (* ERROR: bit range on enum *)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end TypeerrBitrangeEnum."))

(make-error-test "typerr-bitrange-record" "TypeerrBitrangeRecord"
  (list
    "(* ERROR: bit range on record *)"
    "interface TypeerrBitrangeRecord;"
    "  type pair = record x : bits[8]; y : bits[8]; end;"
    "  type T <: process ();"
    "end TypeerrBitrangeRecord."
    ""
    "module TypeerrBitrangeRecord;"
    "  reveal T = process"
    "    chp {"
    "      var p : pair;"
    "      var n : bits[8];"
    "      begin"
    "        p.x := 42; p.y := 99;"
    "        n := p{7:0}   (* ERROR: bit range on record *)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end TypeerrBitrangeRecord."))

;; ============================================================
;; Array of enums: integer assignment to element
;; ============================================================

(make-error-test "typerr-array-enum-int" "TypeerrArrayEnumInt"
  (list
    "(* ERROR: cannot assign integer to array-of-enum element *)"
    "interface TypeerrArrayEnumInt;"
    "  type color = { red, green, blue };"
    "  type T <: process ();"
    "end TypeerrArrayEnumInt."
    ""
    "module TypeerrArrayEnumInt;"
    "  reveal T = process"
    "    chp {"
    "      var arr : array[0..3] of color;"
    "      begin"
    "        arr[0] := 1   (* ERROR: integer to enum element *)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end TypeerrArrayEnumInt."))

;; ============================================================
;; Record enum field: integer assignment
;; ============================================================

(make-error-test "typerr-rec-enum-field-int" "TypeerrRecEnumFieldInt"
  (list
    "(* ERROR: cannot assign integer to enum field in record *)"
    "interface TypeerrRecEnumFieldInt;"
    "  type color = { red, green, blue };"
    "  type item = record c : color; count : bits[8]; end;"
    "  type T <: process ();"
    "end TypeerrRecEnumFieldInt."
    ""
    "module TypeerrRecEnumFieldInt;"
    "  reveal T = process"
    "    chp {"
    "      var it : item;"
    "      begin"
    "        it.c := 0;      (* ERROR: integer to enum field *)"
    "        it.count := 42"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end TypeerrRecEnumFieldInt."))

;; ============================================================
;; Enum as array index without ord()
;; ============================================================

(make-error-test "typerr-enum-array-index" "TypeerrEnumArrayIndex"
  (list
    "(* ERROR: enum as array index without ord() *)"
    "interface TypeerrEnumArrayIndex;"
    "  type color = { red, green, blue };"
    "  type T <: process ();"
    "end TypeerrEnumArrayIndex."
    ""
    "module TypeerrEnumArrayIndex;"
    "  reveal T = process"
    "    chp {"
    "      var arr : array[0..2] of bits[8];"
    "      var c : color;"
    "      begin"
    "        c := color.green;"
    "        arr[c] := 42   (* ERROR: enum index, use arr[ord(c)] *)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end TypeerrEnumArrayIndex."))

;; ============================================================
;; Set type mismatch
;; ============================================================

(make-error-test "typerr-set-cross" "TypeerrSetCross"
  (list
    "(* ERROR: cannot assign between sets of different base types *)"
    "interface TypeerrSetCross;"
    "  type color = { red, green, blue };"
    "  type fruit = { apple, banana, cherry };"
    "  type colorset = set of color;"
    "  type fruitset = set of fruit;"
    "  type T <: process ();"
    "end TypeerrSetCross."
    ""
    "module TypeerrSetCross;"
    "  reveal T = process"
    "    chp {"
    "      var cs : colorset;"
    "      var fs : fruitset;"
    "      begin"
    "        cs := set of color { color.red };"
    "        fs := cs   (* ERROR: set of color vs set of fruit *)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end TypeerrSetCross."))

;; ============================================================
;; Set membership with wrong element type
;; ============================================================

(make-error-test "typerr-set-member-type" "TypeerrSetMemberType"
  (list
    "(* ERROR: testing membership of wrong type in set *)"
    "interface TypeerrSetMemberType;"
    "  type color = { red, green, blue };"
    "  type fruit = { apple, banana, cherry };"
    "  type colorset = set of color;"
    "  type T <: process ();"
    "end TypeerrSetMemberType."
    ""
    "module TypeerrSetMemberType;"
    "  reveal T = process"
    "    chp {"
    "      var cs : colorset;"
    "      var f : fruit;"
    "      begin"
    "        cs := set of color { color.red };"
    "        f := fruit.apple;"
    "        [ f in cs -> print(1) ]   (* ERROR: fruit in set of color *)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end TypeerrSetMemberType."))

;; ============================================================
;; Nested: record field enum vs integer through procedure
;; ============================================================

(make-error-test "typerr-proc-enum-field" "TypeerrProcEnumField"
  (list
    "(* ERROR: procedure returns integer, assigned to enum field *)"
    "interface TypeerrProcEnumField;"
    "  type color = { red, green, blue };"
    "  type item = record c : color; end;"
    "  procedure get_num() : bits[8];"
    "  type T <: process ();"
    "end TypeerrProcEnumField."
    ""
    "module TypeerrProcEnumField;"
    "  procedure get_num() : bits[8] ="
    "  begin"
    "    get_num := 1"
    "  end get_num;"
    ""
    "  reveal T = process"
    "    chp {"
    "      var it : item;"
    "      begin"
    "        it.c := get_num()   (* ERROR: bits[8] to color *)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end TypeerrProcEnumField."))

;; ============================================================
;; Enum arithmetic through record field
;; ============================================================

(make-error-test "typerr-rec-enum-arith" "TypeerrRecEnumArith"
  (list
    "(* ERROR: arithmetic on enum field of record *)"
    "interface TypeerrRecEnumArith;"
    "  type color = { red, green, blue };"
    "  type item = record c : color; end;"
    "  type T <: process ();"
    "end TypeerrRecEnumArith."
    ""
    "module TypeerrRecEnumArith;"
    "  reveal T = process"
    "    chp {"
    "      var it : item;"
    "      var n : bits[8];"
    "      begin"
    "        it.c := color.red;"
    "        n := it.c + 1   (* ERROR: arithmetic on enum field *)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end TypeerrRecEnumArith."))

;; ============================================================
;; Bool in integer arithmetic context
;; ============================================================

(make-error-test "typerr-bool-arith" "TypeerrBoolArith"
  (list
    "(* ERROR: boolean in arithmetic *)"
    "interface TypeerrBoolArith;"
    "  type T <: process ();"
    "end TypeerrBoolArith."
    ""
    "module TypeerrBoolArith;"
    "  reveal T = process"
    "    chp {"
    "      var b : bool;"
    "      var n : bits[8];"
    "      begin"
    "        b := true;"
    "        n := b + 1   (* ERROR: bool in arithmetic *)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end TypeerrBoolArith."))

;; ============================================================
;; Integer comparison with bool
;; ============================================================

(make-error-test "typerr-int-cmp-bool" "TypeerrIntCmpBool"
  (list
    "(* ERROR: comparing integer with boolean *)"
    "interface TypeerrIntCmpBool;"
    "  type T <: process ();"
    "end TypeerrIntCmpBool."
    ""
    "module TypeerrIntCmpBool;"
    "  reveal T = process"
    "    chp {"
    "      var b : bool;"
    "      var n : bits[8];"
    "      begin"
    "        b := true; n := 1;"
    "        [ n = b -> print(1) ]   (* ERROR: int = bool *)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end TypeerrIntCmpBool."))

;; ============================================================
;; Done
;; ============================================================

(display (string-append (n->s *test-count*) " compound type error tests generated"))
(newline)
