#!/bin/sh
# build-mips.sh — Compile MIPS through cast3c, generate M3 infrastructure, build
set -e

export PATH="/Users/mika/cm3/install/bin:$PATH"
export CM3=yes
export M3UTILS=/Users/cast3dev/repo/async-toolkit/m3utils/m3utils

CAST3C_DIR="$M3UTILS/cast3/cast3c"
CAST3C="$CAST3C_DIR/ARM64_DARWIN/cast3c"

echo "=== Step 1: Compile MIPS through cast3c ==="
cd "$CAST3C_DIR"
rm -rf build/src && mkdir -p build/src
M3UTILS="$M3UTILS" NOM3READLINE=1 "$CAST3C" -e \
  '(load "src/setup.scm") (cast3c-compile-file! "tests/mips-seq.sexp") (exit 0)' \
  2>&1 | grep "cast3c:\|ERROR"
echo ""

echo "=== Step 2: Generate build infrastructure ==="

# Extract unique widths
WIDTHS=$(python3 -c "
import re
with open('build/src/m3__MipsSeq.imports') as f:
    data = f.read()
nums = set(int(x) for x in re.findall(r'\. (\d+)', data))
for n in sorted(nums): print(n)
")

echo "UInt widths: $WIDTHS"

# Generate m3makefile
{
cat <<'MK'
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
MK
for W in $WIDTHS; do
    echo "Module (\"UInt${W}\")"
    if [ "$W" = "1" ]; then
        echo "Channel (\"UInt1\",\"UInt1\")"
        echo "Node (\"UInt1\",\"UInt1\")"
    fi
    if [ "$W" = "32" ]; then
        echo "Channel (\"UInt32\",\"UInt32\")"
    fi
    echo "NarrowIntOps (\"UInt${W}Ops\",\"UInt${W}\")"
done
cat <<'MK2'
Module ("m3__MipsSeq")
implementation ("SimMain")
program ("sim")
MK2
} > build/src/m3makefile

# Generate UInt modules
for W in $WIDTHS; do
    MAX_HEX=$(python3 -c "print('16_' + format((1<<${W})-1, 'X'))")
    cat > "build/src/UInt${W}.i3" <<IEOF
INTERFACE UInt${W};
IMPORT Mpz; IMPORT NativeInt, DynamicInt; <*NOWARN*>IMPORT Word;
CONST Width = ${W}; CONST Signed = FALSE;
VAR(*CONST*) Min, Max : Mpz.T; TYPE T = [ 16_0 .. ${MAX_HEX} ];
CONST Wide = FALSE; CONST Mask = Word.Minus(Word.Shift(1, Width), 1);
CONST NotMask = Word.Not(Mask); CONST Brand = "UInt${W}";
PROCEDURE ForceRange(VAR tgt : T; src : T);
END UInt${W}.
IEOF
    cat > "build/src/UInt${W}.m3" <<MEOF
MODULE UInt${W}; IMPORT Mpz; IMPORT Word; IMPORT CspDebug, Debug; IMPORT NativeInt, DynamicInt;
PROCEDURE ForceRange(VAR tgt : T; src : T) = BEGIN tgt := Word.And(src, Mask) END ForceRange;
VAR One : T;
BEGIN Min := Mpz.New(); Max := Mpz.New();
  Mpz.init_set_si(Min, 16_0); Mpz.init_set_si(Max, ${MAX_HEX}); One := 1;
END UInt${W}.
MEOF
done

# SimMain — MIPS test harness (standalone, no hex loading yet)
cat > build/src/SimMain.m3 <<'MAINEOF'
MODULE SimMain EXPORTS Main;
IMPORT CspCompiledScheduler1 AS Scheduler;
IMPORT CspSim;
IMPORT TextSet;
IMPORT Thread;
IMPORT UInt32Chan;
IMPORT NodeUInt1 AS Node1;
IMPORT m3__MipsSeq;

<*FATAL Thread.Alerted*>

PROCEDURE BuildSimulation(<*UNUSED*> restrict : TextSet.T := NIL) =
  VAR
    LoadAddr := UInt32Chan.New("LoadAddr", id := 0, slack := 1);
    LoadData := UInt32Chan.New("LoadData", id := 1, slack := 1);
    Result   := UInt32Chan.New("Result",   id := 2, slack := 1);
  BEGIN
    EVAL m3__MipsSeq.Build("mips"
      , m3__LoadAddr := LoadAddr
      , m3__LoadData := LoadData
      , m3__Result   := Result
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

cat > build/src/m3overrides <<'OVEOF'
include("../../../../m3overrides")
OVEOF

echo "Infrastructure generated."
echo ""

echo "=== Step 3: Build M3 ==="
cd build/src && cm3 -override 2>&1 | tail -20
