;; gen-type-error-tests.scm -- Type error tests for CHP-3.
;;
;; Tests that the semantic checker rejects illegal type assignments.
;; Each test should fail at elaboration/compilation with a type error.
;;
;; Usage:
;;   cast3interp eval '(load "gen-type-error-tests.scm")'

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
    ;; Expected: compilation error (not ABORT, not output)
    (write-file (string-append "./" name "/expected")
      (list "COMPILE-ERROR"))
    (set! *test-count* (+ *test-count* 1))
    (display (string-append "  " name))
    (newline)))

;; ============================================================
;; Enum := integer (must use val())
;; ============================================================

(make-error-test "typerr-enum-from-int" "TypeerrEnumFromInt"
  (list
    "(* ERROR: cannot assign integer to enum *)"
    "interface TypeerrEnumFromInt;"
    "  type color = { red, green, blue };"
    "  type T <: process ();"
    "end TypeerrEnumFromInt."
    ""
    "module TypeerrEnumFromInt;"
    "  reveal T = process"
    "    chp {"
    "      var c : color;"
    "      begin"
    "        c := 1   (* ERROR: integer to enum *)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end TypeerrEnumFromInt."))

;; ============================================================
;; integer := enum (must use ord())
;; ============================================================

(make-error-test "typerr-int-from-enum" "TypeerrIntFromEnum"
  (list
    "(* ERROR: cannot assign enum to integer *)"
    "interface TypeerrIntFromEnum;"
    "  type color = { red, green, blue };"
    "  type T <: process ();"
    "end TypeerrIntFromEnum."
    ""
    "module TypeerrIntFromEnum;"
    "  reveal T = process"
    "    chp {"
    "      var c : color;"
    "      var n : bits[8];"
    "      begin"
    "        c := color.green;"
    "        n := c   (* ERROR: enum to integer *)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end TypeerrIntFromEnum."))

;; ============================================================
;; enum_A := enum_B (different enum types)
;; ============================================================

(make-error-test "typerr-enum-cross" "TypeerrEnumCross"
  (list
    "(* ERROR: cannot assign between different enum types *)"
    "interface TypeerrEnumCross;"
    "  type color = { red, green, blue };"
    "  type fruit = { apple, banana, cherry };"
    "  type T <: process ();"
    "end TypeerrEnumCross."
    ""
    "module TypeerrEnumCross;"
    "  reveal T = process"
    "    chp {"
    "      var c : color;"
    "      var f : fruit;"
    "      begin"
    "        c := color.red;"
    "        f := c   (* ERROR: color to fruit *)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end TypeerrEnumCross."))

;; ============================================================
;; represents := enum (must use rep())
;; ============================================================

(make-error-test "typerr-repr-from-enum" "TypeerrReprFromEnum"
  (list
    "(* ERROR: cannot assign enum to represents directly *)"
    "interface TypeerrReprFromEnum;"
    "  type state = { idle, run, halt };"
    "  type state_enc = represents state as { state.idle = 0, state.run = 5, state.halt = 7 };"
    "  type T <: process ();"
    "end TypeerrReprFromEnum."
    ""
    "module TypeerrReprFromEnum;"
    "  reveal T = process"
    "    chp {"
    "      var s : state;"
    "      var e : state_enc;"
    "      begin"
    "        s := state.idle;"
    "        e := s   (* ERROR: must use rep(s, state_enc) *)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end TypeerrReprFromEnum."))

;; ============================================================
;; enum := represents (must use abstract())
;; ============================================================

(make-error-test "typerr-enum-from-repr" "TypeerrEnumFromRepr"
  (list
    "(* ERROR: cannot assign represents to enum directly *)"
    "interface TypeerrEnumFromRepr;"
    "  type state = { idle, run, halt };"
    "  type state_enc = represents state as { state.idle = 0, state.run = 5, state.halt = 7 };"
    "  type T <: process ();"
    "end TypeerrEnumFromRepr."
    ""
    "module TypeerrEnumFromRepr;"
    "  reveal T = process"
    "    chp {"
    "      var s : state;"
    "      var e : state_enc;"
    "      begin"
    "        e := rep(state.idle, state_enc);"
    "        s := e   (* ERROR: must use abstract(e) *)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end TypeerrEnumFromRepr."))

;; ============================================================
;; represents_A := represents_B (different represents types)
;; ============================================================

(make-error-test "typerr-repr-cross" "TypeerrReprCross"
  (list
    "(* ERROR: cannot assign between different represents types *)"
    "interface TypeerrReprCross;"
    "  type state = { idle, run, halt };"
    "  type enc_a = represents state as ord;"
    "  type enc_b = represents state as onehot;"
    "  type T <: process ();"
    "end TypeerrReprCross."
    ""
    "module TypeerrReprCross;"
    "  reveal T = process"
    "    chp {"
    "      var a : enc_a;"
    "      var b : enc_b;"
    "      begin"
    "        a := rep(state.idle, enc_a);"
    "        b := a   (* ERROR: different represents types *)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end TypeerrReprCross."))

;; ============================================================
;; integer := represents (must use ord(abstract()))
;; ============================================================

(make-error-test "typerr-int-from-repr" "TypeerrIntFromRepr"
  (list
    "(* ERROR: cannot assign represents to integer *)"
    "interface TypeerrIntFromRepr;"
    "  type state = { idle, run, halt };"
    "  type state_enc = represents state as ord;"
    "  type T <: process ();"
    "end TypeerrIntFromRepr."
    ""
    "module TypeerrIntFromRepr;"
    "  reveal T = process"
    "    chp {"
    "      var e : state_enc;"
    "      var n : bits[8];"
    "      begin"
    "        e := rep(state.idle, state_enc);"
    "        n := e   (* ERROR: represents to integer *)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end TypeerrIntFromRepr."))

;; ============================================================
;; represents := integer (must use decode())
;; ============================================================

(make-error-test "typerr-repr-from-int" "TypeerrReprFromInt"
  (list
    "(* ERROR: cannot assign integer to represents *)"
    "interface TypeerrReprFromInt;"
    "  type state = { idle, run, halt };"
    "  type state_enc = represents state as ord;"
    "  type T <: process ();"
    "end TypeerrReprFromInt."
    ""
    "module TypeerrReprFromInt;"
    "  reveal T = process"
    "    chp {"
    "      var e : state_enc;"
    "      begin"
    "        e := 0   (* ERROR: integer to represents *)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end TypeerrReprFromInt."))

;; ============================================================
;; set := integer
;; ============================================================

(make-error-test "typerr-set-from-int" "TypeerrSetFromInt"
  (list
    "(* ERROR: cannot assign integer to set *)"
    "interface TypeerrSetFromInt;"
    "  type color = { red, green, blue };"
    "  type colorset = set of color;"
    "  type T <: process ();"
    "end TypeerrSetFromInt."
    ""
    "module TypeerrSetFromInt;"
    "  reveal T = process"
    "    chp {"
    "      var s : colorset;"
    "      begin"
    "        s := 5   (* ERROR: integer to set *)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end TypeerrSetFromInt."))

;; ============================================================
;; enum comparison with wrong type
;; ============================================================

(make-error-test "typerr-enum-cmp-int" "TypeerrEnumCmpInt"
  (list
    "(* ERROR: cannot compare enum with integer *)"
    "interface TypeerrEnumCmpInt;"
    "  type color = { red, green, blue };"
    "  type T <: process ();"
    "end TypeerrEnumCmpInt."
    ""
    "module TypeerrEnumCmpInt;"
    "  reveal T = process"
    "    chp {"
    "      var c : color;"
    "      begin"
    "        c := color.red;"
    "        [ c = 0 -> print(1) ]   (* ERROR: comparing enum with int *)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end TypeerrEnumCmpInt."))

;; ============================================================
;; enum comparison with different enum type
;; ============================================================

(make-error-test "typerr-enum-cmp-cross" "TypeerrEnumCmpCross"
  (list
    "(* ERROR: cannot compare different enum types *)"
    "interface TypeerrEnumCmpCross;"
    "  type color = { red, green, blue };"
    "  type fruit = { apple, banana, cherry };"
    "  type T <: process ();"
    "end TypeerrEnumCmpCross."
    ""
    "module TypeerrEnumCmpCross;"
    "  reveal T = process"
    "    chp {"
    "      var c : color;"
    "      var f : fruit;"
    "      begin"
    "        c := color.red; f := fruit.apple;"
    "        [ c = f -> print(1) ]   (* ERROR: color vs fruit *)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end TypeerrEnumCmpCross."))

;; ============================================================
;; enum arithmetic (must use ord() first)
;; ============================================================

(make-error-test "typerr-enum-arith" "TypeerrEnumArith"
  (list
    "(* ERROR: cannot do arithmetic on enums *)"
    "interface TypeerrEnumArith;"
    "  type color = { red, green, blue };"
    "  type T <: process ();"
    "end TypeerrEnumArith."
    ""
    "module TypeerrEnumArith;"
    "  reveal T = process"
    "    chp {"
    "      var c : color;"
    "      var n : bits[8];"
    "      begin"
    "        c := color.red;"
    "        n := c + 1   (* ERROR: arithmetic on enum *)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end TypeerrEnumArith."))

;; ============================================================
;; bare enum value (must be qualified)
;; ============================================================

(make-error-test "typerr-bare-enum" "TypeerrBareEnum"
  (list
    "(* ERROR: bare enum value not allowed *)"
    "interface TypeerrBareEnum;"
    "  type color = { red, green, blue };"
    "  type T <: process ();"
    "end TypeerrBareEnum."
    ""
    "module TypeerrBareEnum;"
    "  reveal T = process"
    "    chp {"
    "      var c : color;"
    "      begin"
    "        c := red   (* ERROR: must be color.red *)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end TypeerrBareEnum."))

;; ============================================================
;; bool := integer (must use i2b())
;; ============================================================

(make-error-test "typerr-bool-from-int" "TypeerrBoolFromInt"
  (list
    "(* ERROR: cannot assign integer to bool *)"
    "interface TypeerrBoolFromInt;"
    "  type T <: process ();"
    "end TypeerrBoolFromInt."
    ""
    "module TypeerrBoolFromInt;"
    "  reveal T = process"
    "    chp {"
    "      var b : bool;"
    "      begin"
    "        b := 1   (* ERROR: must use i2b(1) *)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end TypeerrBoolFromInt."))

;; ============================================================
;; integer := bool (must use b2i())
;; ============================================================

(make-error-test "typerr-int-from-bool" "TypeerrIntFromBool"
  (list
    "(* ERROR: cannot assign bool to integer *)"
    "interface TypeerrIntFromBool;"
    "  type T <: process ();"
    "end TypeerrIntFromBool."
    ""
    "module TypeerrIntFromBool;"
    "  reveal T = process"
    "    chp {"
    "      var b : bool;"
    "      var n : bits[8];"
    "      begin"
    "        b := true;"
    "        n := b   (* ERROR: must use b2i(b) *)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end TypeerrIntFromBool."))

;; ============================================================
;; bits := nat (different type semantics, same width)
;; ============================================================

(make-error-test "typerr-bits-from-nat" "TypeerrBitsFromNat"
  (list
    "(* ERROR: cannot assign nat to bits — different semantics *)"
    "interface TypeerrBitsFromNat;"
    "  type T <: process ();"
    "end TypeerrBitsFromNat."
    ""
    "module TypeerrBitsFromNat;"
    "  reveal T = process"
    "    chp {"
    "      var b : bits[8];"
    "      var n : nat[8];"
    "      begin"
    "        n := 42;"
    "        b := n   (* ERROR: nat[8] is not bits[8] *)"
    "      end"
    "    }"
    "  end;"
    "begin"
    "end TypeerrBitsFromNat."))

;; ============================================================
;; Done
;; ============================================================

(display (string-append (n->s *test-count*) " type error tests generated"))
(newline)
