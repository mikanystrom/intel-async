#!/bin/sh
# build-hello.sh — Compile hello through cast3c, build M3, run simulation.
set -e

export PATH="/Users/mika/cm3/install/bin:$PATH"
export CM3=yes

CAST3C_DIR="$(cd "$(dirname "$0")/.." && pwd)"
CAST3C="$CAST3C_DIR/ARM64_DARWIN/cast3c"
M3UTILS="$(cd "$CAST3C_DIR/../.." && pwd)"

echo "=== Step 1: Compile hello through cast3c ==="
cd "$CAST3C_DIR"
rm -rf build/src
mkdir -p build/src

M3UTILS="$M3UTILS" NOM3READLINE=1 "$CAST3C" -e \
  '(load "src/setup.scm") (cast3c-compile-file! "tests/hello.sexp") (exit 0)' \
  2>&1 | grep "cast3c:\|ERROR"

echo ""
echo "=== Step 2: Generate build infrastructure ==="

# m3makefile
cat > build/src/m3makefile <<'MKEOF'
import("libm3")
import("cit_util")
import("parseparams")
import("mscheme")
import("modula3scheme")
import("sstubgen")
import("cspsimlib")
import("cspgrammar")
m3_optimize("T")
interface("CspDebug")
build_generic_intf("CspChannelOps1", "CspChannelOps", [], VISIBLE)
build_generic_impl("CspChannelOps1", "CspChannelOps", ["CspDebug"])
build_generic_intf("CspCompiledScheduler1", "CspCompiledScheduler", [], VISIBLE)
build_generic_impl("CspCompiledScheduler1", "CspCompiledScheduler", ["CspDebug"])

Module      ("UInt1")
Node        ("UInt1" , "UInt1")
NarrowIntOps ("UInt1Ops","UInt1")

Module ("m3__HelloWorld")

implementation ("SimMain")
program ("sim")
MKEOF

# UInt1 interface
cat > build/src/UInt1.i3 <<'U1IEOF'
INTERFACE UInt1;
IMPORT Mpz;
IMPORT NativeInt, DynamicInt;
<*NOWARN*>IMPORT Word;
CONST Width    = 1;
CONST Signed   = FALSE;
VAR(*CONST*)   Min, Max : Mpz.T;
TYPE T = [ 16_0 .. 16_1 ];
CONST Wide     = FALSE;
CONST Mask     = Word.Minus(Word.Shift(1, Width), 1);
CONST NotMask  = Word.Not(Mask);
CONST Brand = "UInt1";
PROCEDURE ForceRange(VAR tgt : T;  src : T);
END UInt1.
U1IEOF

# UInt1 module
cat > build/src/UInt1.m3 <<'U1MEOF'
MODULE UInt1;
IMPORT Mpz;
IMPORT Word;
IMPORT CspDebug, Debug;
IMPORT NativeInt, DynamicInt;
PROCEDURE ForceRange(VAR tgt : T; src : T) =
  BEGIN tgt := Word.And(src, Mask) END ForceRange;
VAR One : T;
BEGIN
  Min := Mpz.New();
  Max := Mpz.New();
  Mpz.init_set_si(Min, 16_0);
  Mpz.init_set_si(Max, 16_1);
  One := 1;
END UInt1.
U1MEOF

# SimMain — builds a single HelloWorld process
cat > build/src/SimMain.m3 <<'MAINEOF'
MODULE SimMain EXPORTS Main;
IMPORT CspCompiledScheduler1 AS Scheduler;
IMPORT CspSim;
IMPORT TextSet;
IMPORT Thread;
IMPORT m3__HelloWorld;

<*FATAL Thread.Alerted*>

PROCEDURE BuildSimulation(<*UNUSED*> restrict : TextSet.T := NIL) =
  BEGIN
    EVAL m3__HelloWorld.Build("x"
      , m3__Vdd := NIL
      , m3__GND := NIL
      , m3___95_RESET := NIL
      , m3__START := NIL
      , m3__DLY := NIL
      , m3__CAPTURE := NIL
      , m3__PASSTHRU := NIL
      , m3__INJECT := NIL
    );
  END BuildSimulation;

BEGIN
  BuildSimulation();
  Scheduler.SchedulingLoop(0, FALSE, FALSE, FALSE, NIL)
END SimMain.
MAINEOF

# m3overrides
cat > build/src/m3overrides <<'OVEOF'
include("../../../../m3overrides")
OVEOF

echo "Infrastructure generated."
echo ""

echo "=== Step 3: Build M3 ==="
cd build/src
cm3 -override 2>&1 | tail -10

echo ""
echo "=== Step 4: Run simulation ==="
if [ -x ../ARM64_DARWIN/sim ]; then
    echo "Running sim..."
    # Use perl for timeout on macOS (no coreutils timeout)
    perl -e 'alarm 5; exec @ARGV' ../ARM64_DARWIN/sim 2>&1
    echo ""
    echo "=== SUCCESS ==="
else
    echo "Binary not found"
    exit 1
fi
