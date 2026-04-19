#!/bin/sh
# build-buffer.sh — Compile buffer topology through cast3c, build M3, run.
#
# Uses buf-e2e.sexp: a multi-process design with Source → Buffer → Sink.
# Source sends 0,1,2 on channel a; Buffer passes L→R through channel b;
# Sink receives from b and prints each value.
#
# Usage:
#   cd cast3/cast3c/tests && bash build-buffer.sh

set -e

export PATH="/Users/mika/cm3/install/bin:$PATH"
export CM3=yes

CAST3C_DIR="$(cd "$(dirname "$0")/.." && pwd)"
CAST3C="$CAST3C_DIR/ARM64_DARWIN/cast3c"
M3UTILS="$(cd "$CAST3C_DIR/../.." && pwd)"

echo "=== Step 1: Compile topology through cast3c ==="
cd "$CAST3C_DIR"
rm -rf build/src
mkdir -p build/src

M3UTILS="$M3UTILS" NOM3READLINE=1 "$CAST3C" -e \
  '(load "src/setup.scm") (cast3c-compile-design-file! "tests/buf-e2e.sexp") (exit 0)' \
  2>&1 | grep -E "cast3c:|generated|M3 code|ERROR"

echo ""
echo "=== Step 2: Generated files ==="
ls -la build/src/

echo ""
echo "=== Step 3: Generate build infrastructure ==="

# Write the m3makefile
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
Channel     ("UInt1" , "UInt1")
Node        ("UInt1" , "UInt1")
NarrowIntOps ("UInt1Ops","UInt1")

Module      ("UInt8")
Channel     ("UInt8" , "UInt8")
NarrowIntOps ("UInt8Ops","UInt8")

Module      ("UInt9")
NarrowIntOps ("UInt9Ops","UInt9")

Module ("m3__Source")
Module ("m3__Buffer")
Module ("m3__Sink")

implementation ("BufTest")
program ("sim")
MKEOF

# Write the UInt interface + module files
for W in 1 8 9; do
  MAX_HEX=$(printf "16_%X" $(( (1 << W) - 1 )))
  cat > "build/src/UInt${W}.i3" <<IEOF
INTERFACE UInt${W};
IMPORT Mpz;
IMPORT NativeInt, DynamicInt;
<*NOWARN*>IMPORT Word;
CONST Width    = ${W};
CONST Signed   = FALSE;
VAR(*CONST*)   Min, Max : Mpz.T;
TYPE T = [ 16_0 .. ${MAX_HEX} ];
CONST Wide     = FALSE;
CONST Mask     = Word.Minus(Word.Shift(1, Width), 1);
CONST NotMask  = Word.Not(Mask);
CONST Brand = "UInt${W}";
PROCEDURE ForceRange(VAR tgt : T;  src : T);
END UInt${W}.
IEOF
  cat > "build/src/UInt${W}.m3" <<UEOF
MODULE UInt${W};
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
  Mpz.init_set_si(Max, $MAX_HEX);
  One := 1;
END UInt${W}.
UEOF
done

# Write m3overrides for the build directory
cat > build/src/m3overrides <<OVEOF
include("../../../../m3overrides")
OVEOF

echo "Build infrastructure generated."
echo ""

echo "=== Step 4: Build M3 ==="
cd build/src
cm3 -override 2>&1 | tail -5

echo ""
echo "=== Step 5: Run simulation ==="
if [ -x ../ARM64_DARWIN/sim ]; then
    echo "Running sim..."
    perl -e 'alarm 10; exec @ARGV' ../ARM64_DARWIN/sim 2>&1
    echo ""
    echo "=== SUCCESS ==="
else
    echo "Binary not found at ../ARM64_DARWIN/sim"
    ls ../ARM64_DARWIN/ 2>/dev/null
    exit 1
fi
