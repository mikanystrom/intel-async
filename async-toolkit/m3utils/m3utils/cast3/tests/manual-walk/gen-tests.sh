#!/bin/sh
# gen-tests.sh — Generate all manual-walk tests for ch06-ch19.
set -e
D="$(cd "$(dirname "$0")" && pwd)"
w() { local name="$1"; shift; cat > "$D/$name.cast3"; }
we() { local name="$1"; shift; cat > "$D/$name.cast3"; touch "$D/$name.expected-error"; }

# ============================================================
# CH06: INTERFACES (~20 tests)
# ============================================================

w ch06-interfaces/ch06-empty-intf <<'EOF'
interface EmptyIntf;
end EmptyIntf.
EOF

w ch06-interfaces/ch06-intf-with-params <<'EOF'
interface ParamIntf(W : nat; E : interface);
  type T <: process (-L : port bits[W]);
end ParamIntf.
EOF

w ch06-interfaces/ch06-intf-no-params <<'EOF'
interface NoParamIntf;
  type T <: process (-L : port nat[8]; +R : port nat[8]);
end NoParamIntf.
EOF

we ch06-interfaces/ch06-name-mismatch-err <<'EOF'
interface Foo;
end Bar.
EOF

we ch06-interfaces/ch06-missing-period-err <<'EOF'
interface Foo;
end Foo
EOF

w ch06-interfaces/ch06-type-concrete <<'EOF'
interface TypeConcrete;
  type word = bits[32];
  type half = bits[16];
end TypeConcrete.
EOF

w ch06-interfaces/ch06-type-opaque-process <<'EOF'
interface TypeOpaqueProc;
  type T <: process (-L : port nat[8]; +R : port nat[8]);
end TypeOpaqueProc.
EOF

w ch06-interfaces/ch06-const-decl <<'EOF'
interface ConstDecl;
  const WIDTH = 32;
  const MASK = 2**WIDTH - 1;
end ConstDecl.
EOF

w ch06-interfaces/ch06-proc-signature <<'EOF'
interface ProcSig;
  procedure add(-a : nat; -b : nat) : nat;
  procedure nop();
end ProcSig.
EOF

w ch06-interfaces/ch06-task-signature <<'EOF'
interface TaskSig;
  type T <: process (-L : port nat[8]; +R : port nat[8]);
  task drain(-L : port nat[8]);
end TaskSig.
EOF

w ch06-interfaces/ch06-external-proc <<'EOF'
interface ExtProc;
  external procedure log2(-n : nat) : nat;
end ExtProc.
EOF

w ch06-interfaces/ch06-external-task <<'EOF'
interface ExtTask;
  external task monitor(-L : port nat[8]);
end ExtTask.
EOF

w ch06-interfaces/ch06-ghost-var <<'EOF'
interface GhostVarIntf;
  ghost var total : nat;
  type T <: process (-L : port nat[8]);
end GhostVarIntf.
EOF

w ch06-interfaces/ch06-assume-guarantee <<'EOF'
interface Contracts;
  ghost var n : nat;
  assume bounded : n < 256;
  guarantee positive : n >= 0;
  invariant stable : n = n;
  type T <: process (-L : port nat[8]);
end Contracts.
EOF

w ch06-interfaces/ch06-reveal-partial <<'EOF'
interface Base;
  type T <: process (-L : port nat[8]; +R : port nat[8]);
end Base.

interface Derived;
  import Base;
  reveal T <: Base.T;
end Derived.
EOF

w ch06-interfaces/ch06-record-in-intf <<'EOF'
interface RecordIntf;
  type pair = record
    first : nat[8];
    second : nat[8]
  end;
  type T <: process (-L : port pair; +R : port pair);
end RecordIntf.
EOF

w ch06-interfaces/ch06-enum-in-intf <<'EOF'
interface EnumIntf;
  type state = { idle, busy, done };
  type T <: process (+R : port nat[8]);
end EnumIntf.
EOF

w ch06-interfaces/ch06-multiple-decls <<'EOF'
interface MultiDecl;
  const W = 8;
  type word = bits[W];
  type T <: process (-L : port word; +R : port word);
  procedure id(-x : word) : word;
end MultiDecl.
EOF

w ch06-interfaces/ch06-intf-empty-parens <<'EOF'
interface EmptyParens();
  type T <: process (-L : port nat[8]);
end EmptyParens.
EOF

w ch06-interfaces/ch06-intf-set-of <<'EOF'
interface SetIntf;
  type op = { ADD, SUB, MUL };
  const arith_ops = set of op { ADD, SUB, MUL };
  type T <: process (+R : port nat[8]);
end SetIntf.
EOF

# ============================================================
# CH07: MODULES (~22 tests)
# ============================================================

w ch07-modules/ch07-basic-module <<'EOF'
interface BasicMod;
  type T <: process (-L : port nat[8]; +R : port nat[8]);
end BasicMod.

module BasicMod;
  reveal T = process (-L : port nat[8]; +R : port nat[8]) =
  chp { *[ var x : nat[8]; L?x; R!x ] }
  end;
end BasicMod.
EOF

w ch07-modules/ch07-module-exports <<'EOF'
interface Iface;
  type T <: process (+R : port nat[8]);
end Iface.

module Impl exports Iface;
  reveal T = process (+R : port nat[8]) =
  chp { R!42 }
  end;
end Impl.
EOF

w ch07-modules/ch07-reveal-concrete <<'EOF'
interface RevealConc;
  type word = bits[32];
  type T <: process (+R : port word);
end RevealConc.

module RevealConc;
  reveal T = process (+R : port bits[32]) =
  chp { R!0 }
  end;
end RevealConc.
EOF

w ch07-modules/ch07-reveal-process-body <<'EOF'
interface RevealBody;
  type T <: process (-L : port nat[8]; +R : port nat[8]);
end RevealBody.

module RevealBody;
  reveal T = process (-L : port nat[8]; +R : port nat[8]) =
  chp {
    var
      var x : nat[8];
    begin
      *[ L?x; R!x ]
    end
  }
  end;
end RevealBody.
EOF

w ch07-modules/ch07-proc-impl <<'EOF'
interface ProcImpl;
  procedure dbl(-x : nat[8]) : nat[8];
  type T <: process (-L : port nat[8]; +R : port nat[8]);
end ProcImpl.

module ProcImpl;
  procedure dbl(-x : nat[8]) : nat[8] =
  begin
    dbl := x + x
  end dbl;

  reveal T = process (-L : port nat[8]; +R : port nat[8]) =
  chp { var x : nat[8]; L?x; R!dbl(x) }
  end;
end ProcImpl.
EOF

w ch07-modules/ch07-subcells <<'EOF'
interface Sub;
  type T <: process (-L : port nat[8]; +R : port nat[8]);
end Sub.

module Sub;
  reveal T = process (-L : port nat[8]; +R : port nat[8]) =
  subcells {
    var mid : channel(nat[8]);
  }
  end;
end Sub.
EOF

w ch07-modules/ch07-env-block <<'EOF'
interface EnvBlock;
  type T <: process (-L : port nat[8]; +R : port nat[8]);
end EnvBlock.

module EnvBlock;
  reveal T = process (-L : port nat[8]; +R : port nat[8]) =
  chp { *[ var x : nat[8]; L?x; R!x ] }
  env {
    test1 {
      chp { L!42 }
    }
  }
  end;
end EnvBlock.
EOF

w ch07-modules/ch07-prs-block <<'EOF'
interface PrsBlock;
  type T <: process ();
end PrsBlock.

module PrsBlock;
  reveal T = process () =
  prs {
  }
  end;
end PrsBlock.
EOF

w ch07-modules/ch07-module-with-begin <<'EOF'
interface WithBegin;
  type T <: process (+R : port nat[8]);
end WithBegin.

module WithBegin;
  reveal T = process (+R : port nat[8]) =
  chp { R!0 }
  end;
begin
end WithBegin.
EOF

w ch07-modules/ch07-module-no-begin <<'EOF'
interface NoBegin;
  type T <: process (+R : port nat[8]);
end NoBegin.

module NoBegin;
  reveal T = process (+R : port nat[8]) =
  chp { R!0 }
  end;
end NoBegin.
EOF

w ch07-modules/ch07-proc-var-begin-end <<'EOF'
interface ProcVarBegin;
  procedure compute(-x : nat) : nat;
  type T <: process (+R : port nat[8]);
end ProcVarBegin.

module ProcVarBegin;
  procedure compute(-x : nat) : nat =
  var
    var temp : nat;
  begin
    temp := x * 2;
    compute := temp
  end compute;

  reveal T = process (+R : port nat[8]) =
  chp { R!compute(21) }
  end;
end ProcVarBegin.
EOF

w ch07-modules/ch07-task-impl <<'EOF'
interface TaskImpl;
  type T <: process (-L : port nat[8]; +R : port nat[8]);
end TaskImpl.

module TaskImpl;
  reveal T = process (-L : port nat[8]; +R : port nat[8]) =
  chp { *[ var x : nat[8]; L?x; R!x ] }
  end;
end TaskImpl.
EOF

w ch07-modules/ch07-const-in-module <<'EOF'
interface ConstMod;
  const WIDTH = 8;
  type T <: process (+R : port nat[WIDTH]);
end ConstMod.

module ConstMod;
  const HALF = WIDTH / 2;

  reveal T = process (+R : port nat[WIDTH]) =
  chp { R!HALF }
  end;
end ConstMod.
EOF

w ch07-modules/ch07-multi-exports <<'EOF'
interface IfA;
  type T <: process (+R : port nat[8]);
end IfA.

interface IfB;
  const VAL = 42;
end IfB.

module Multi exports IfA, IfB;
  reveal T = process (+R : port nat[8]) =
  chp { R!VAL }
  end;
end Multi.
EOF

# ============================================================
# CH08: GENERICS (~18 tests)
# ============================================================

w ch08-generics/ch08-generic-intf <<'EOF'
interface GenIntf(W : nat);
  type T <: process (-L : port bits[W]; +R : port bits[W]);
end GenIntf.
EOF

w ch08-generics/ch08-generic-module <<'EOF'
interface GenMod(W : nat);
  type T <: process (-L : port bits[W]; +R : port bits[W]);
end GenMod.

module GenMod(W : nat);
  reveal T = process (-L : port bits[W]; +R : port bits[W]) =
  chp { *[ var x : bits[W]; L?x; R!x ] }
  end;
end GenMod.
EOF

w ch08-generics/ch08-inst-positional <<'EOF'
interface Stage(W : nat);
  type T <: process (-L : port bits[W]; +R : port bits[W]);
end Stage.

interface Stage8 = Stage(8);
EOF

w ch08-generics/ch08-inst-named <<'EOF'
interface Stage(W : nat);
  type T <: process (-L : port bits[W]; +R : port bits[W]);
end Stage.

interface Stage16 = Stage(W := 16);
EOF

w ch08-generics/ch08-intf-as-param <<'EOF'
interface Elem(W : nat);
  type T = bits[W];
end Elem.

interface TypedBuf(E : interface);
  type T <: process (-L : port E.T; +R : port E.T);
end TypedBuf.
EOF

w ch08-generics/ch08-nested-inst <<'EOF'
interface Inner(W : nat);
  type T <: process (-L : port bits[W]; +R : port bits[W]);
end Inner.

interface Outer(W : nat; B : interface);
  type T <: process ();
end Outer.

interface Concrete = Outer(8, Inner(8));
EOF

w ch08-generics/ch08-two-params <<'EOF'
interface TwoParam(W : nat; D : nat);
  type T <: process (-L : port bits[W]; +R : port bits[W]);
end TwoParam.
EOF

w ch08-generics/ch08-param-nat <<'EOF'
interface ParamNat(N : nat);
  const DOUBLE = N * 2;
end ParamNat.
EOF

w ch08-generics/ch08-param-bool <<'EOF'
interface ParamBool(EN : bool);
  type T <: process (+R : port nat[8]);
end ParamBool.
EOF

w ch08-generics/ch08-param-interface <<'EOF'
interface ParamIntf(Types : interface);
  type T <: process (-L : port Types.T; +R : port Types.T);
end ParamIntf.
EOF

w ch08-generics/ch08-multi-inst <<'EOF'
interface G(W : nat);
  type T <: process (-L : port bits[W]; +R : port bits[W]);
end G.

interface G8 = G(8);
interface G16 = G(16);
interface G32 = G(32);
EOF

w ch08-generics/ch08-semicolons-in-params <<'EOF'
interface SemiParams(W : nat; D : nat; E : interface);
  type T <: process (-L : port bits[W]);
end SemiParams.
EOF

w ch08-generics/ch08-commas-in-actuals <<'EOF'
interface G(W : nat);
  type T <: process (-L : port bits[W]);
end G.

interface Outer(W : nat; B : interface);
  type T <: process ();
end Outer.

interface C = Outer(8, G(16));
EOF

w ch08-generics/ch08-bounded-param <<'EOF'
interface BoundedParam(W : nat[1..64]);
  type T <: process (-L : port bits[W]);
end BoundedParam.
EOF

w ch08-generics/ch08-qualified-dot <<'EOF'
interface G(W : nat);
  type T <: process (-L : port bits[W]; +R : port bits[W]);
end G.

interface User;
  import G;
  type S = G(8).T;
end User.
EOF

w ch08-generics/ch08-reveal-subtype-generic <<'EOF'
interface Base(W : nat);
  type T <: process (-L : port bits[W]; +R : port bits[W]);
end Base.

interface Derived(W : nat);
  import Base;
  reveal T <: Base(W).T;
end Derived.
EOF

# ============================================================
# CH09: IMPORTS (~14 tests)
# ============================================================

w ch09-imports/ch09-import-simple <<'EOF'
interface Lib;
  const VAL = 42;
end Lib.

interface User;
  import Lib;
  type T <: process (+R : port nat[8]);
end User.
EOF

w ch09-imports/ch09-import-multiple <<'EOF'
interface A;
  const X = 1;
end A.

interface B;
  const Y = 2;
end B.

interface User;
  import A, B;
  type T <: process (+R : port nat[8]);
end User.
EOF

w ch09-imports/ch09-import-as <<'EOF'
interface LongName;
  const VAL = 99;
end LongName.

interface User;
  import LongName as L;
  type T <: process (+R : port nat[8]);
end User.
EOF

w ch09-imports/ch09-from-import <<'EOF'
interface Lib;
  const VAL = 42;
  type word = bits[32];
end Lib.

interface User;
  from Lib import VAL;
  type T <: process (+R : port nat[8]);
end User.
EOF

w ch09-imports/ch09-from-import-multi <<'EOF'
interface Lib;
  const A = 1;
  const B = 2;
  const C = 3;
end Lib.

interface User;
  from Lib import A, B, C;
  type T <: process (+R : port nat[8]);
end User.
EOF

w ch09-imports/ch09-qualified-access <<'EOF'
interface Types;
  type word = bits[32];
end Types.

interface User;
  import Types;
  type T <: process (-L : port Types.word);
end User.
EOF

w ch09-imports/ch09-import-in-module <<'EOF'
interface Lib;
  const VAL = 42;
end Lib.

interface M;
  type T <: process (+R : port nat[8]);
end M.

module M;
  import Lib;
  reveal T = process (+R : port nat[8]) =
  chp { R!0 }
  end;
end M.
EOF

w ch09-imports/ch09-import-generic <<'EOF'
interface G(W : nat);
  type T <: process (-L : port bits[W]);
end G.

interface User;
  import G;
  type S = G(8).T;
end User.
EOF

# ============================================================
# CH17: COMPILATION UNIT (~6 tests)
# ============================================================

w ch17-compile-unit/ch17-single-intf <<'EOF'
interface SingleIntf;
  type T <: process (+R : port nat[8]);
end SingleIntf.
EOF

w ch17-compile-unit/ch17-single-module <<'EOF'
interface SM;
  type T <: process (+R : port nat[8]);
end SM.

module SM;
  reveal T = process (+R : port nat[8]) =
  chp { R!0 }
  end;
end SM.
EOF

w ch17-compile-unit/ch17-multi-intf <<'EOF'
interface A;
  const X = 1;
end A.

interface B;
  const Y = 2;
end B.
EOF

w ch17-compile-unit/ch17-intf-plus-module <<'EOF'
interface IP;
  type T <: process (+R : port nat[8]);
end IP.

module IP;
  reveal T = process (+R : port nat[8]) =
  chp { R!0 }
  end;
end IP.
EOF

w ch17-compile-unit/ch17-empty-file <<'EOF'
EOF

w ch17-compile-unit/ch17-module-before-intf <<'EOF'
module MBI;
  reveal T = process (+R : port nat[8]) =
  chp { R!0 }
  end;
end MBI.

interface MBI;
  type T <: process (+R : port nat[8]);
end MBI.
EOF

# ============================================================
# CH19: GRAMMAR EDGE CASES (~10 tests)
# ============================================================

w ch19-grammar/ch19-empty-param-list <<'EOF'
interface EmptyParamList();
  type T <: process (+R : port nat[8]);
end EmptyParamList.
EOF

w ch19-grammar/ch19-empty-port-list <<'EOF'
interface EmptyPortList;
  type T <: process ();
end EmptyPortList.
EOF

w ch19-grammar/ch19-empty-formal-list <<'EOF'
interface EmptyFormal;
  procedure nop();
  type T <: process (+R : port nat[8]);
end EmptyFormal.
EOF

w ch19-grammar/ch19-empty-chp-body <<'EOF'
interface EmptyChp;
  type T <: process (+R : port nat[8]);
end EmptyChp.

module EmptyChp;
  reveal T = process (+R : port nat[8]) =
  chp { begin end }
  end;
end EmptyChp.
EOF

w ch19-grammar/ch19-nested-type-expr <<'EOF'
interface NestedType;
  type T = array [0..3] of array [0..7] of bits[8];
end NestedType.
EOF

w ch19-grammar/ch19-qualified-chain <<'EOF'
interface A;
  type T = bits[8];
end A.

interface B;
  import A;
  type S = A.T;
end B.
EOF

w ch19-grammar/ch19-record-trailing-semi <<'EOF'
interface TrailingSemi;
  type T = record
    a : nat[8];
    b : nat[8];
  end;
end TrailingSemi.
EOF

w ch19-grammar/ch19-empty-record <<'EOF'
interface EmptyRecord;
  type T = record end;
end EmptyRecord.
EOF

w ch19-grammar/ch19-empty-enum <<'EOF'
interface EmptyEnum;
  type T = {};
end EmptyEnum.
EOF

w ch19-grammar/ch19-field-init <<'EOF'
interface FieldInit;
  type T = record
    x : nat[8] := 0;
    y : nat[8] := 255
  end;
end FieldInit.
EOF

echo "Generated $(find "$D" -name '*.cast3' | wc -l | tr -d ' ') test files"
