#!/bin/sh
# verify-synth.sh — SV synthesis regression tests
#
# For each golden .sv file in cast3/tests/synth/, finds the matching
# .cast3 source, runs cast3c --emit-sv, and diffs the output against
# the golden file.
#
# Usage:
#   bash cast3/scripts/verify-synth.sh              # run all
#   bash cast3/scripts/verify-synth.sh Adder         # run one test
#   bash cast3/scripts/verify-synth.sh --verbose     # show diffs

set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CAST3_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
CAST3C="$CAST3_ROOT/cast3c/cast3c-driver"
TIMEOUT_CMD="${TIMEOUT_CMD:-gtimeout}"
TIMEOUT_SEC=30

TEST_DIR="$CAST3_ROOT/tests"
SYNTH_DIR="$TEST_DIR/synth"

TMPDIR="${TMPDIR:-/tmp}/verify-synth-$$"
mkdir -p "$TMPDIR/synth"
trap "rm -rf $TMPDIR" EXIT

if [ ! -x "$CAST3C" ]; then
    echo "ERROR: cast3c-driver not found at $CAST3C" >&2
    exit 1
fi

# ====================================================================
# Parse arguments
# ====================================================================

VERBOSE=0
SINGLE=""

while [ $# -gt 0 ]; do
    case "$1" in
        --verbose|-v) VERBOSE=1 ;;
        -*)           echo "$0: unknown flag $1" >&2; exit 1 ;;
        *)            SINGLE="$1" ;;
    esac
    shift
done

# ====================================================================
# Collect tests
# ====================================================================

PASS=0
FAIL=0
SKIP=0
ERROR=0

if [ -n "$SINGLE" ]; then
    GOLDEN_FILES="$SYNTH_DIR/${SINGLE}.sv"
    if [ ! -f "$GOLDEN_FILES" ]; then
        echo "$0: golden file not found: $GOLDEN_FILES" >&2
        exit 1
    fi
else
    GOLDEN_FILES=$(ls "$SYNTH_DIR"/*.sv 2>/dev/null | sort)
fi

# ====================================================================
# Run tests
# ====================================================================

for golden in $GOLDEN_FILES; do
    base=$(basename "$golden" .sv)
    source="$TEST_DIR/${base}.cast3"

    # Check for matching .cast3 source
    if [ ! -f "$source" ]; then
        printf "  %-35s SKIP (no .cast3)\n" "$base"
        SKIP=$((SKIP + 1))
        continue
    fi

    # Clean tmp output dir
    rm -f "$TMPDIR/synth"/*.sv

    # Copy .cast3 to tmpdir so cast3c emits synth/ there
    cp "$source" "$TMPDIR/${base}.cast3"

    # Run cast3c --emit-sv
    output=$($TIMEOUT_CMD $TIMEOUT_SEC "$CAST3C" "$TMPDIR/${base}.cast3" --emit-sv 2>&1)
    rc=$?

    if [ $rc -eq 124 ]; then
        printf "  %-35s ERROR (timeout)\n" "$base"
        ERROR=$((ERROR + 1))
        continue
    fi

    if [ $rc -ne 0 ]; then
        printf "  %-35s ERROR (rc=$rc)\n" "$base"
        if [ "$VERBOSE" = 1 ]; then
            echo "$output" | head -5 | sed 's/^/      /'
        fi
        ERROR=$((ERROR + 1))
        continue
    fi

    # Find the generated .sv file
    generated="$TMPDIR/synth/${base}.sv"
    if [ ! -f "$generated" ]; then
        printf "  %-35s ERROR (no .sv output)\n" "$base"
        ERROR=$((ERROR + 1))
        continue
    fi

    # Compare against golden
    if diff -q "$generated" "$golden" > /dev/null 2>&1; then
        printf "  %-35s PASS\n" "$base"
        PASS=$((PASS + 1))
    else
        printf "  %-35s FAIL\n" "$base"
        FAIL=$((FAIL + 1))
        if [ "$VERBOSE" = 1 ]; then
            diff "$golden" "$generated" | head -20 | sed 's/^/      /'
        fi
    fi
done

# ====================================================================
# Summary
# ====================================================================

echo ""
echo "================================================================"
echo "  Total: $PASS pass, $FAIL fail, $ERROR error, $SKIP skip"
echo "================================================================"

[ "$FAIL" -gt 0 ] || [ "$ERROR" -gt 0 ] && exit 1
exit 0
