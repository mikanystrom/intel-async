#!/bin/sh
# run-cm3-acceptance.sh — Run MIPS acceptance tests through CM3-built pipeline sim.
#
# Usage:
#   bash run-cm3-acceptance.sh           # run all 50 tests
#   bash run-cm3-acceptance.sh 01_addu   # run one specific test
#
# The sim binary must be built first:
#   cd cast3/designs/minimips/pipeline/src && cm3 -override

set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
M3UTILS="$(cd "$SCRIPT_DIR/../../.." && pwd)"
SIM="$M3UTILS/cast3/designs/minimips/pipeline/ARM64_DARWIN/sim"
TIMEOUT=30

if [ ! -x "$SIM" ]; then
    echo "ERROR: sim binary not found at $SIM" >&2
    echo "Build with: cd cast3/designs/minimips/pipeline/src && cm3 -override" >&2
    exit 1
fi

TMPDIR="${TMPDIR:-/tmp}/cm3-accept-$$"
mkdir -p "$TMPDIR"
trap "rm -rf $TMPDIR" EXIT

pass=0; fail=0; total=0; skip=0
SINGLE="${1:-}"

for hexfile in "$SCRIPT_DIR"/*.hex; do
    name="$(basename "$hexfile" .hex)"
    if [ -n "$SINGLE" ] && [ "$name" != "$SINGLE" ]; then continue; fi
    total=$((total + 1))

    # Extract expected output from header comment
    expected=$(head -5 "$hexfile" | grep 'Expected output:' | sed 's|.*Expected output: *||' | sed 's/ *HALT *//')
    if [ -z "$expected" ]; then
        printf "  %-35s SKIP (no expected output)\n" "$name"
        skip=$((skip + 1))
        continue
    fi

    # Copy hex file and run sim
    cp "$hexfile" "$TMPDIR/program.hex"
    : > "$TMPDIR/data.hex"

    raw=$(cd "$TMPDIR" && perl -e "alarm $TIMEOUT; exec @ARGV" "$SIM" 2>&1)
    rc=$?

    # Extract values from "NNN: sink: VALUE" lines
    actual=$(echo "$raw" | grep 'sink:' | sed 's/.*sink: *//' | tr '\n' ' ' | sed 's/ *$//')

    if [ "$actual" = "$expected" ]; then
        printf "  %-35s PASS\n" "$name"
        pass=$((pass + 1))
    else
        printf "  %-35s FAIL (expected: %s, got: %s)\n" "$name" "$expected" "$actual"
        fail=$((fail + 1))
    fi
done

echo ""
echo "================================================================"
printf "  Total: %d pass, %d fail, %d skip (of %d)\n" $pass $fail $skip $total
echo "================================================================"

[ $fail -eq 0 ] && exit 0 || exit 1
