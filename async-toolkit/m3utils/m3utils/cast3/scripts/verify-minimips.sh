#!/bin/bash
#
# verify-minimips.sh — full clean rebuild + golden test
#
# Deletes ALL build artifacts for cast3 and cspc, rebuilds
# everything from source, and verifies MiniMIPS produces
# the correct output for the trivial.hex test program.
#
# Usage:
#   cd $M3UTILS
#   bash cast3/scripts/verify-minimips.sh              # test compiled binary
#   bash cast3/scripts/verify-minimips.sh --interpreted # test with .scm from disk
#
# MUST be run from the $M3UTILS directory (the directory
# containing csp/ and cast3/).  Will not work from any other
# directory.
#
# Exits 0 on PASS, 1 on FAIL.
# Takes ~2-3 minutes for a full clean rebuild.

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
CM3="${CM3_BIN:-$(which cm3 2>/dev/null || echo cm3)}"
export PATH="$(dirname "$CM3"):${PATH}"
M3UTILS="$ROOT"
CAST3="$ROOT/cast3"
CSP="$ROOT/csp"
TARGET="${TARGET:-ARM64_DARWIN}"

# By default, test the compiled binary (no MSCHEME_INTERPRETED).
# Pass --interpreted for development iteration using .scm from disk.
INTERPRETED=""
if [ "${1:-}" = "--interpreted" ]; then
    INTERPRETED="MSCHEME_INTERPRETED=1"
    shift
fi

TRIVIAL_HEX="$CSP/mips/tests/trivial.hex"
EXPECTED="42"

echo "=== verify-minimips.sh ==="
echo "ROOT:    $ROOT"
echo "CM3:     $CM3"
echo "TARGET:  $TARGET"
echo ""

# Step 0: Check prerequisites
if [ ! -x "$(dirname "$CM3")/cm3" ]; then
    echo "FAIL: cm3 not found at $CM3"
    exit 1
fi
if [ ! -f "$TRIVIAL_HEX" ]; then
    echo "FAIL: trivial.hex not found at $TRIVIAL_HEX"
    exit 1
fi

# Step 1: Delete ALL build artifacts under csp/ and cast3/.
# This catches everything: cspc, cspsimlib, cspgrammar, cspclib,
# mdd, cast3fe, cast3c, minimips, all test builds.
# Deep dependencies outside csp/ and cast3/ (bdd, sop, mpfr,
# mscheme, etc.) are NOT touched.
echo "--- Step 1: Cleaning build artifacts ---"
find "$CSP" "$CAST3" -type d -name "$TARGET" -print -exec rm -rf {} + 2>/dev/null || true
echo ""

# Step 2: Rebuild cspgrammar (cspsimlib depends on it)
echo "--- Step 2: Building cspgrammar ---"
(cd "$CSP/cspgrammar/src" && cm3 -override) || {
    echo "FAIL: cspgrammar build failed"
    exit 1
}
echo ""

# Step 3: Rebuild cspsimlib
echo "--- Step 3: Building cspsimlib ---"
(cd "$CSP/cspsimlib/src" && cm3 -override) || {
    echo "FAIL: cspsimlib build failed"
    exit 1
}
echo ""

# Step 4: Rebuild mdd (cspclib depends on it)
echo "--- Step 4: Building mdd ---"
(cd "$CSP/mdd/src" && cm3 -override) || {
    echo "FAIL: mdd build failed"
    exit 1
}
echo ""

# Step 5: Rebuild cspclib (cspc depends on it)
echo "--- Step 5: Building cspclib ---"
(cd "$CSP/cspclib/src" && cm3 -override) || {
    echo "FAIL: cspclib build failed"
    exit 1
}
echo ""

# Step 6: Rebuild cspc (the CSP compiler)
echo "--- Step 6: Building cspc ---"
(cd "$CSP/src" && cm3 -override) || {
    echo "FAIL: cspc build failed"
    exit 1
}
echo ""

# Step 7: Rebuild cast3fe (the parser)
echo "--- Step 7: Building cast3fe ---"
(cd "$CAST3/parse/src" && cm3 -override) || {
    echo "FAIL: cast3fe build failed"
    exit 1
}
echo ""

# Step 8: Rebuild cast3c (the CHP-3 compiler)
echo "--- Step 8: Building cast3c ---"
(cd "$CAST3/cast3c/src" && env PATH="$(dirname "$CM3"):${PATH}" cm3 -override) || {
    echo "FAIL: cast3c build failed"
    exit 1
}
echo ""

# Step 9: Build cast3 quake templates (minimips imports cast3)
echo "--- Step 9: Building cast3 templates ---"
(cd "$CAST3/src" && cm3 -override) || {
    echo "FAIL: cast3 templates build failed"
    exit 1
}
echo ""

# Step 10: Build MiniMIPS
echo "--- Step 10: Building MiniMIPS ---"
cp "$TRIVIAL_HEX" "$CAST3/designs/minimips/program.hex"
(cd "$CAST3/designs/minimips" && \
    env M3UTILS="$M3UTILS" TARGET="$TARGET" $INTERPRETED \
        PATH="$CAST3/cast3c/$TARGET:$CAST3/parse/$TARGET:$(dirname "$CM3"):${PATH}" \
    cm3 -override) || {
    echo "FAIL: MiniMIPS build failed"
    exit 1
}
echo ""

# Step 11: Run and verify
echo "--- Step 11: Running MiniMIPS ---"
SIM="$CAST3/designs/minimips/$TARGET/sim"
if [ ! -x "$SIM" ]; then
    echo "FAIL: sim binary not found at $SIM"
    exit 1
fi

# Run sim from the minimips directory (where program.hex lives).
# Capture stdout and stderr separately so runtime crashes are detected.
SIM_STDOUT=$(mktemp)
SIM_STDERR=$(mktemp)
trap 'rm -f "$SIM_STDOUT" "$SIM_STDERR"' EXIT

set +e
(cd "$CAST3/designs/minimips" && gtimeout 30 "$SIM") >"$SIM_STDOUT" 2>"$SIM_STDERR"
SIM_RC=$?
set -e

echo "Exit code: $SIM_RC"
echo "Stdout: $(cat "$SIM_STDOUT")"
if [ -s "$SIM_STDERR" ]; then
    echo "Stderr: $(cat "$SIM_STDERR")"
fi

# Check 1: non-zero exit code means runtime crash
if [ $SIM_RC -ne 0 ]; then
    echo ""
    echo "FAIL: sim exited with code $SIM_RC (runtime crash)"
    if [ -s "$SIM_STDERR" ]; then
        echo "  stderr: $(head -5 "$SIM_STDERR")"
    fi
    exit 1
fi

# Check 2: stderr must not contain runtime errors
if grep -qi "runtime error\|abort\|fault\|out of range\|exception\|ASSERT\|segmentation" "$SIM_STDERR" 2>/dev/null; then
    echo ""
    echo "FAIL: sim produced runtime error on stderr"
    echo "  stderr: $(head -5 "$SIM_STDERR")"
    exit 1
fi

# Check 3: stdout must contain the expected value
# Extract the printed value (format: "N: cpu: VALUE")
VALUE=$(sed 's/^[0-9]*: [a-zA-Z_]*: //' "$SIM_STDOUT")

if [ "$VALUE" = "$EXPECTED" ]; then
    echo ""
    echo "PASS: MiniMIPS output = $EXPECTED"
    exit 0
else
    echo ""
    echo "FAIL: expected '$EXPECTED', got '$VALUE'"
    if [ -z "$VALUE" ]; then
        echo "  (stdout was empty — sim may have crashed before producing output)"
    fi
    exit 1
fi
