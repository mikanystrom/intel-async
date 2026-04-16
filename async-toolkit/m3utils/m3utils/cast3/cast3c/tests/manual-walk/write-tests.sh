#!/bin/sh
# write-tests.sh — Generate minimal feature test files for manual walk
# Each file tests exactly ONE CAST-3/CHP-3 feature.

set -e
D="$(cd "$(dirname "$0")" && pwd)"

write() {
  local name="$1"; shift
  cat > "$D/$name.cast3"
}

# =========================================================
# STRUCTURAL (CAST-3)
# =========================================================

write s01-interface <<'EOF'
interface S01Interface;
  type T <: process (port -L : nat[8]; port +R : nat[8]);
end S01Interface.
EOF

write s02-module-exports <<'EOF'
interface S02ModuleExports;
  type T <: process (port -L : nat[8]; port +R : nat[8]);
end S02ModuleExports.

module S02ModuleExports;
  reveal T = process
    chp { *[ var x : nat[8]; L?x; R!x ] }
  end;
begin
end S02ModuleExports.
EOF

write s03-reveal-process <<'EOF'
interface S03RevealProcess;
  type T <: process (port -L : nat[8]; port +R : nat[8]);
end S03RevealProcess.

module S03RevealProcess;
  reveal T = process
    chp { *[ var x : nat[8]; L?x; R!x ] }
  end;
begin
end S03RevealProcess.
EOF

write s04-subcells-channel <<'EOF'
interface S04SubcellsChannel;
  type T <: process (port -L : nat[8]; port +R : nat[8]);
end S04SubcellsChannel.

module S04SubcellsChannel;
  reveal T = process
    subcells {
      var mid : channel(nat[8]);
    }
  end;
begin
end S04SubcellsChannel.
EOF

write s05-env-block <<'EOF'
interface S05EnvBlock;
  type T <: process (port -L : nat[8]; port +R : nat[8]);
end S05EnvBlock.

module S05EnvBlock;
  reveal T = process
    chp { *[ var x : nat[8]; L?x; R!x ] }
    env {
      test_basic {
        chp { var i : nat[8]; i := 0; *[ L!i; i := i + 1 ] }
      }
    }
  end;
begin
end S05EnvBlock.
EOF

write s06-prs-block <<'EOF'
interface S06PrsBlock;
  type T <: process (port -A : bool; port -B : bool; port +Y : bool);
end S06PrsBlock.

module S06PrsBlock;
  reveal T = process
    prs {
      A & B -> Y+
      ~A | ~B -> Y-
    }
  end;
begin
end S06PrsBlock.
EOF

write s07-import-simple <<'EOF'
interface S07ImportSimple;
  import Buffer;
  type T <: process (port -L : nat[8]; port +R : nat[8]);
end S07ImportSimple.
EOF

write s08-import-as <<'EOF'
interface S08ImportAs;
  import Buffer as B;
  type T <: process (port -L : nat[8]; port +R : nat[8]);
end S08ImportAs.
EOF

write s09-import-from <<'EOF'
interface S09ImportFrom;
  from Buffer import T;
  type S <: process (port -L : nat[8]; port +R : nat[8]);
end S09ImportFrom.
EOF

write s10-generic-interface <<'EOF'
interface S10GenericInterface(W : nat);
  type T <: process (port -L : nat[W]; port +R : nat[W]);
end S10GenericInterface.
EOF

write s11-generic-module <<'EOF'
interface S11GenericModule(W : nat);
  type T <: process (port -L : nat[W]; port +R : nat[W]);
end S11GenericModule.

module S11GenericModule(W : nat);
  reveal T = process
    chp { *[ var x : nat[W]; L?x; R!x ] }
  end;
begin
end S11GenericModule.
EOF

write s12-generic-inst-inline <<'EOF'
interface Stage(W : nat);
  type T <: process (port -L : nat[W]; port +R : nat[W]);
end Stage.

interface S12GenericInstInline = Stage(8) end S12GenericInstInline.
EOF

write s13-generic-inst-named <<'EOF'
interface Stage(W : nat);
  type T <: process (port -L : nat[W]; port +R : nat[W]);
end Stage.

interface S13GenericInstNamed = Stage(W := 8) end S13GenericInstNamed.
EOF

write s14-elab-loop <<'EOF'
interface S14ElabLoop;
  type T <: process (port -L : nat[8]; port +R : nat[8]);
end S14ElabLoop.

module S14ElabLoop;
  reveal T = process
    subcells {
      <i : 4 :
        var c[i] : channel(nat[8]);
      >
    }
  end;
begin
end S14ElabLoop.
EOF

write s15-elab-if <<'EOF'
interface S15ElabIf(N : nat);
  type T <: process (port -L : nat[8]; port +R : nat[8]);
end S15ElabIf.

module S15ElabIf(N : nat);
  reveal T = process
    subcells {
      [ N = 1 -> var buf : channel(nat[8]) ]
    }
  end;
begin
end S15ElabIf.
EOF

# =========================================================
# BEHAVIORAL (CHP-3)
# =========================================================

write b01-send <<'EOF'
interface B01Send;
  type T <: process (port +R : nat[8]);
end B01Send.

module B01Send;
  reveal T = process
    chp { R!42 }
  end;
begin
end B01Send.
EOF

write b02-recv <<'EOF'
interface B02Recv;
  type T <: process (port -L : nat[8]);
end B02Recv.

module B02Recv;
  reveal T = process
    chp { var x : nat[8]; L?x }
  end;
begin
end B02Recv.
EOF

write b03-assign <<'EOF'
interface B03Assign;
  type T <: process (port +R : nat[8]);
end B03Assign.

module B03Assign;
  reveal T = process
    chp { var x : nat[8]; x := 42; R!x }
  end;
begin
end B03Assign.
EOF

write b04-skip <<'EOF'
interface B04Skip;
  type T <: process (port +R : nat[8]);
end B04Skip.

module B04Skip;
  reveal T = process
    chp { skip; R!0 }
  end;
begin
end B04Skip.
EOF

write b05-seq <<'EOF'
interface B05Seq;
  type T <: process (port -L : nat[8]; port +R : nat[8]);
end B05Seq.

module B05Seq;
  reveal T = process
    chp { var x : nat[8]; L?x; R!x }
  end;
begin
end B05Seq.
EOF

write b06-par <<'EOF'
interface B06Par;
  type T <: process (port -A : nat[8]; port -B : nat[8]; port +R : nat[8]);
end B06Par.

module B06Par;
  reveal T = process
    chp { var a, b : nat[8]; A?a, B?b; R!(a + b) }
  end;
begin
end B06Par.
EOF

write b07-sel-det <<'EOF'
interface B07SelDet;
  type T <: process (port -L : nat[8]; port +R : nat[8]);
end B07SelDet.

module B07SelDet;
  reveal T = process
    chp { var x : nat[8]; L?x;
          [ x > 0 -> R!x
          [] else -> R!0 ]
        }
  end;
begin
end B07SelDet.
EOF

write b08-sel-nondet <<'EOF'
interface B08SelNondet;
  type T <: process (port -A : nat[8]; port -B : nat[8]; port +R : nat[8]);
end B08SelNondet.

module B08SelNondet;
  reveal T = process
    chp { var x : nat[8];
          *[
            [ #A -> A?x : #B -> B?x ];
            R!x
          ]
        }
  end;
begin
end B08SelNondet.
EOF

write b09-sel-else <<'EOF'
interface B09SelElse;
  type T <: process (port -L : nat[8]; port +R : nat[8]);
end B09SelElse.

module B09SelElse;
  reveal T = process
    chp { var x : nat[8]; L?x;
          [ x = 0 -> R!1
          [] else -> R!0 ]
        }
  end;
begin
end B09SelElse.
EOF

write b10-loop-infinite <<'EOF'
interface B10LoopInfinite;
  type T <: process (port -L : nat[8]; port +R : nat[8]);
end B10LoopInfinite.

module B10LoopInfinite;
  reveal T = process
    chp { *[ var x : nat[8]; L?x; R!x ] }
  end;
begin
end B10LoopInfinite.
EOF

write b11-loop-seq-counted <<'EOF'
interface B11LoopSeqCounted;
  type T <: process (port +R : nat[8]);
end B11LoopSeqCounted.

module B11LoopSeqCounted;
  reveal T = process
    chp { <i : 4 : R!i> }
  end;
begin
end B11LoopSeqCounted.
EOF

write b12-loop-par <<'EOF'
interface B12LoopPar(N : nat);
  type T <: process (port -L : nat[8]; port +R : nat[8]);
end B12LoopPar.

module B12LoopPar(N : nat);
  reveal T = process
    chp { <,i : N : var x : nat[8]; L?x; R!x> }
  end;
begin
end B12LoopPar.
EOF

write b13-ghost-var <<'EOF'
interface B13GhostVar;
  type T <: process (port -L : nat[8]);
end B13GhostVar.

module B13GhostVar;
  reveal T = process
    chp {
      ghost var total : nat;
      var x : nat[8]; L?x;
      ghost total := total + x
    }
  end;
begin
end B13GhostVar.
EOF

write b14-procedure <<'EOF'
interface B14Procedure;
  procedure dbl(x : nat[8]) : nat[8]
    = begin dbl := x + x end;
  type T <: process (port -L : nat[8]; port +R : nat[8]);
end B14Procedure.

module B14Procedure;
  reveal T = process
    chp { var x : nat[8]; L?x; R!dbl(x) }
  end;
begin
end B14Procedure.
EOF

write b15-pragma <<'EOF'
interface B15Pragma;
  type T <: process (port -L : nat[8]; port -M : nat[8]; port +R : nat[8]);
end B15Pragma.

module B15Pragma;
  reveal T = process
    chp {
      pragma schedule_together(L, M);
      var x, y : nat[8];
      L?x, M?y;
      R!(x + y)
    }
  end;
begin
end B15Pragma.
EOF

write b16-assert <<'EOF'
interface B16Assert;
  type T <: process (port -L : nat[8]; port +R : nat[8]);
end B16Assert.

module B16Assert;
  reveal T = process
    chp {
      var x : nat[8]; L?x;
      assert(x = x);
      R!x
    }
  end;
begin
end B16Assert.
EOF

write b17-print <<'EOF'
interface B17Print;
  type T <: process (port -L : nat[8]);
end B17Print.

module B17Print;
  reveal T = process
    chp { var x : nat[8]; L?x; print(x) }
  end;
begin
end B17Print.
EOF

# =========================================================
# TYPES
# =========================================================

write t01-natW <<'EOF'
interface T01NatW;
  type T <: process (port -L : nat[8]);
end T01NatW.

module T01NatW;
  reveal T = process
    chp { var x : nat[8]; L?x }
  end;
begin
end T01NatW.
EOF

write t02-bitsW <<'EOF'
interface T02BitsW;
  type T <: process (port -L : bits[16]);
end T02BitsW.

module T02BitsW;
  reveal T = process
    chp { var x : bits[16]; L?x }
  end;
begin
end T02BitsW.
EOF

write t03-sbitsW <<'EOF'
interface T03SbitsW;
  type T <: process (port -L : sbits[16]);
end T03SbitsW.

module T03SbitsW;
  reveal T = process
    chp { var x : sbits[16]; L?x }
  end;
begin
end T03SbitsW.
EOF

write t04-nat-subrange <<'EOF'
interface T04NatSubrange;
  type T <: process (port +R : nat[0..99]);
end T04NatSubrange.

module T04NatSubrange;
  reveal T = process
    chp { var x : nat[0..99]; x := 42; R!x }
  end;
begin
end T04NatSubrange.
EOF

write t05-int-subrange <<'EOF'
interface T05IntSubrange;
  type T <: process (port +R : int[-50..50]);
end T05IntSubrange.

module T05IntSubrange;
  reveal T = process
    chp { var x : int[-50..50]; x := 0; R!x }
  end;
begin
end T05IntSubrange.
EOF

write t06-bool <<'EOF'
interface T06Bool;
  type T <: process (port +R : bool);
end T06Bool.

module T06Bool;
  reveal T = process
    chp { var x : bool; x := true; R!x }
  end;
begin
end T06Bool.
EOF

write t07-named-type <<'EOF'
interface T07NamedType;
  type word = bits[32];
  type T <: process (port -L : word; port +R : word);
end T07NamedType.

module T07NamedType;
  reveal T = process
    chp { var x : word; L?x; R!x }
  end;
begin
end T07NamedType.
EOF

write t08-record <<'EOF'
interface T08Record;
  type pair = record
    a : nat[8];
    b : nat[8]
  end;
  type T <: process (port +R : nat[8]);
end T08Record.

module T08Record;
  reveal T = process
    chp { var p : pair; p.a := 1; p.b := 2; R!(p.a + p.b) }
  end;
begin
end T08Record.
EOF

write t09-enum <<'EOF'
interface T09Enum;
  type state = { idle, busy, done };
  type T <: process (port +R : nat[8]);
end T09Enum.

module T09Enum;
  reveal T = process
    chp { var s : state; s := idle; R!ord(s) }
  end;
begin
end T09Enum.
EOF

write t10-represents-ord <<'EOF'
interface T10RepresentsOrd;
  type state = { idle, busy, done };
  type s_ord = represents state as ord;
  type T <: process (port +R : nat[8]);
end T10RepresentsOrd.

module T10RepresentsOrd;
  reveal T = process
    chp { var s : state; s := idle; R!ord(s) }
  end;
begin
end T10RepresentsOrd.
EOF

write t11-represents-onehot <<'EOF'
interface T11RepresentsOnehot;
  type state = { idle, busy, done };
  type s_oh = represents state as onehot;
  type T <: process (port +R : nat[8]);
end T11RepresentsOnehot.

module T11RepresentsOnehot;
  reveal T = process
    chp { var s : state; s := idle; R!ord(s) }
  end;
begin
end T11RepresentsOnehot.
EOF

write t12-represents-gray <<'EOF'
interface T12RepresentsGray;
  type state = { idle, busy, done };
  type s_gray = represents state as gray;
  type T <: process (port +R : nat[8]);
end T12RepresentsGray.

module T12RepresentsGray;
  reveal T = process
    chp { var s : state; s := idle; R!ord(s) }
  end;
begin
end T12RepresentsGray.
EOF

write t13-represents-explicit <<'EOF'
interface T13RepresentsExplicit;
  type state = { idle, busy, done };
  type s_cust = represents state as { idle = 0, busy = 1, done = 3 };
  type T <: process (port +R : nat[8]);
end T13RepresentsExplicit.

module T13RepresentsExplicit;
  reveal T = process
    chp { var s : state; s := idle; R!ord(s) }
  end;
begin
end T13RepresentsExplicit.
EOF

write t14-set-of <<'EOF'
interface T14SetOf;
  type state = { idle, busy, done };
  type s_set = set of state;
  type T <: process (port +R : nat[8]);
end T14SetOf.

module T14SetOf;
  reveal T = process
    chp { R!0 }
  end;
begin
end T14SetOf.
EOF

write t15-array <<'EOF'
interface T15Array;
  type T <: process (port +R : nat[8]);
end T15Array.

module T15Array;
  reveal T = process
    chp { var a : array [0..3] of nat[8]; a[0] := 42; R!a[0] }
  end;
begin
end T15Array.
EOF

write t16-channel <<'EOF'
interface T16Channel;
  type T <: process (port -L : nat[8]; port +R : nat[8]);
end T16Channel.

module T16Channel;
  reveal T = process
    subcells { var c : channel(nat[8]); }
  end;
begin
end T16Channel.
EOF

write t17-ghost-seq <<'EOF'
interface T17GhostSeq;
  type T <: process (port -L : nat[8]);
end T17GhostSeq.

module T17GhostSeq;
  reveal T = process
    chp {
      ghost var trace : seq of nat;
      var x : nat[8]; L?x
    }
  end;
begin
end T17GhostSeq.
EOF

write t18-ghost-set <<'EOF'
interface T18GhostSet;
  type T <: process (port -L : nat[8]);
end T18GhostSet.

module T18GhostSet;
  reveal T = process
    chp {
      ghost var seen : set of nat[0..31];
      var x : nat[8]; L?x
    }
  end;
begin
end T18GhostSet.
EOF

write t19-ghost-map <<'EOF'
interface T19GhostMap;
  type T <: process (port -L : nat[8]);
end T19GhostMap.

module T19GhostMap;
  reveal T = process
    chp {
      ghost var m : map from nat[0..15] to nat[8];
      var x : nat[8]; L?x
    }
  end;
begin
end T19GhostMap.
EOF

write t20-ghost-option <<'EOF'
interface T20GhostOption;
  type T <: process (port -L : nat[8]);
end T20GhostOption.

module T20GhostOption;
  reveal T = process
    chp {
      ghost var opt : option nat;
      var x : nat[8]; L?x
    }
  end;
begin
end T20GhostOption.
EOF

# =========================================================
# EXPRESSIONS
# =========================================================

write e01-arith <<'EOF'
interface E01Arith;
  type T <: process (port +R : nat[32]);
end E01Arith.

module E01Arith;
  reveal T = process
    chp {
      var a, b : nat[32];
      a := 10; b := 3;
      R!(a + b);
      R!(a - b);
      R!(a * b);
      R!(a div b);
      R!(a mod b);
      R!(a ** 2)
    }
  end;
begin
end E01Arith.
EOF

write e02-compare <<'EOF'
interface E02Compare;
  type T <: process (port +R : bool);
end E02Compare.

module E02Compare;
  reveal T = process
    chp {
      var a, b : nat[8]; a := 1; b := 2;
      R!(a = b); R!(a # b); R!(a < b); R!(a > b); R!(a <= b); R!(a >= b)
    }
  end;
begin
end E02Compare.
EOF

write e03-bitwise <<'EOF'
interface E03Bitwise;
  type T <: process (port +R : bits[8]);
end E03Bitwise.

module E03Bitwise;
  reveal T = process
    chp {
      var a, b : bits[8]; a := 0xFF; b := 0x0F;
      R!(a and b); R!(a or b); R!(a xor b); R!(not a)
    }
  end;
begin
end E03Bitwise.
EOF

write e04-field-access <<'EOF'
interface E04FieldAccess;
  type pair = record a : nat[8]; b : nat[8] end;
  type T <: process (port +R : nat[8]);
end E04FieldAccess.

module E04FieldAccess;
  reveal T = process
    chp { var p : pair; p.a := 42; R!p.a }
  end;
begin
end E04FieldAccess.
EOF

write e05-array-index <<'EOF'
interface E05ArrayIndex;
  type T <: process (port +R : nat[8]);
end E05ArrayIndex.

module E05ArrayIndex;
  reveal T = process
    chp { var a : array [0..3] of nat[8]; a[2] := 42; R!a[2] }
  end;
begin
end E05ArrayIndex.
EOF

write e06-bit-range <<'EOF'
interface E06BitRange;
  type T <: process (port +R : bits[8]);
end E06BitRange.

module E06BitRange;
  reveal T = process
    chp { var x : bits[32]; x := 0xDEADBEEF; R!x{7:0} }
  end;
begin
end E06BitRange.
EOF

write e07-function-call <<'EOF'
interface E07FunctionCall;
  procedure sq(x : nat[16]) : nat[32] = begin sq := x * x end;
  type T <: process (port +R : nat[32]);
end E07FunctionCall.

module E07FunctionCall;
  reveal T = process
    chp { R!sq(7) }
  end;
begin
end E07FunctionCall.
EOF

write e08-probe <<'EOF'
interface E08Probe;
  type T <: process (port -L : nat[8]; port +R : nat[8]);
end E08Probe.

module E08Probe;
  reveal T = process
    chp { *[ [ #L -> var x : nat[8]; L?x; R!x ] ] }
  end;
begin
end E08Probe.
EOF

write e09-bitsize <<'EOF'
interface E09Bitsize;
  type T <: process (port +R : nat[8]);
end E09Bitsize.

module E09Bitsize;
  reveal T = process
    chp { R!bitsize(nat[8]) }
  end;
begin
end E09Bitsize.
EOF

write e10-first-last <<'EOF'
interface E10FirstLast;
  type state = { a, b, c };
  type T <: process (port +R : nat[8]);
end E10FirstLast.

module E10FirstLast;
  reveal T = process
    chp { R!ord(first(state)); R!ord(last(state)) }
  end;
begin
end E10FirstLast.
EOF

write e11-succ-pred <<'EOF'
interface E11SuccPred;
  type state = { a, b, c };
  type T <: process (port +R : nat[8]);
end E11SuccPred.

module E11SuccPred;
  reveal T = process
    chp { var s : state; s := a; R!ord(succ(s)); R!ord(pred(succ(s))) }
  end;
begin
end E11SuccPred.
EOF

write e12-ord-val <<'EOF'
interface E12OrdVal;
  type state = { a, b, c };
  type T <: process (port +R : nat[8]);
end E12OrdVal.

module E12OrdVal;
  reveal T = process
    chp { var s : state; s := val(1, state); R!ord(s) }
  end;
begin
end E12OrdVal.
EOF

write e13-rep-abstract <<'EOF'
interface E13RepAbstract;
  type state = { a, b, c };
  type s_oh = represents state as onehot;
  type T <: process (port +R : nat[8]);
end E13RepAbstract.

module E13RepAbstract;
  reveal T = process
    chp { var s : state; s := a; R!ord(abstract(rep(s, s_oh))) }
  end;
begin
end E13RepAbstract.
EOF

write e14-anon-array <<'EOF'
interface E14AnonArray;
  type T <: process (port +R : nat[8]);
end E14AnonArray.

module E14AnonArray;
  reveal T = process
    chp { var a : array [0..2] of nat[8]; a := {1, 2, 3}; R!a[0] }
  end;
begin
end E14AnonArray.
EOF

write e15-reduce-sum <<'EOF'
interface E15ReduceSum;
  type T <: process (port +R : nat[32]);
end E15ReduceSum.

module E15ReduceSum;
  reveal T = process
    chp { R!<+ i : 4 : i> }
  end;
begin
end E15ReduceSum.
EOF

write e16-shift <<'EOF'
interface E16Shift;
  type T <: process (port +R : bits[32]);
end E16Shift.

module E16Shift;
  reveal T = process
    chp { var x : bits[32]; x := 1; R!(x << 4); R!(x >> 1) }
  end;
begin
end E16Shift.
EOF

write e17-short-circuit <<'EOF'
interface E17ShortCircuit;
  type T <: process (port +R : bool);
end E17ShortCircuit.

module E17ShortCircuit;
  reveal T = process
    chp {
      var a, b : bool; a := true; b := false;
      R!(a && b); R!(a || b)
    }
  end;
begin
end E17ShortCircuit.
EOF

write e18-qualified-name <<'EOF'
interface E18QualifiedName;
  import Buffer;
  type T <: process (port -L : nat[8]; port +R : nat[8]);
end E18QualifiedName.
EOF

echo "Created all test files."
ls "$D"/*.cast3 | wc -l
