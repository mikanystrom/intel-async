#!/bin/sh
# run-interp-tests.sh — Run all interpreter tests in cast3/tests/interp/
#
# For each foo.cast3 file:
#   1. Run cast3c --interp on it
#   2. Extract the interpreter output (after the "=== CHP-3 Interpreter ===" marker)
#   3. Compare against foo.expected-output
#   4. Report pass/fail
#
# Usage:
#   ./run-interp-tests.sh                    # run all
#   ./run-interp-tests.sh interp_arith       # run one specific test
#   ./run-interp-tests.sh --update           # regenerate .expected-output files
#   ./run-interp-tests.sh --verbose          # show diffs on failure

set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CAST3_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
INTERP_DIR="$CAST3_DIR/tests/interp"
CAST3C="$CAST3_DIR/cast3c"

TMPDIR="${TMPDIR:-/tmp}/interp-tests-$$"
mkdir -p "$TMPDIR"
trap "rm -rf $TMPDIR" EXIT

UPDATE=0
VERBOSE=0
SINGLE=""

while [ $# -gt 0 ]; do
    case "$1" in
        --update|-u)  UPDATE=1 ;;
        --verbose|-v) VERBOSE=1 ;;
        -*)           echo "$0: unknown flag $1" >&2; exit 1 ;;
        *)            SINGLE="$1" ;;
    esac
    shift
done

if [ ! -d "$INTERP_DIR" ]; then
    echo "$0: $INTERP_DIR not found" >&2
    exit 1
fi

if [ ! -x "$CAST3C" ]; then
    echo "$0: cast3c not found at $CAST3C" >&2
    exit 1
fi

# ====================================================================
# Helpers
# ====================================================================

# Extract interpreter output from cast3c --interp output.
# The interpreter output starts at the "=== CHP-3 Interpreter ===" marker.
# We strip the elaborator pretty-printed flat-design that precedes it.
extract_interp_output() {
    # mscheme outputs \n as literal "n" inside string-append, so the
    # interpreter banner ends up on one mega-line ending in
    # "Process: NAMEnVALUE...".  We split on the LAST "Process: " and
    # take everything after the first newline (which ends the banner
    # line containing the first print value).  The first print value
    # is preserved as the trailing portion of the banner line.
    awk '
        BEGIN { found = 0 }
        /Process: / {
            # extract everything after the LAST "Process: " on this line
            n = split($0, parts, "Process: ")
            tail = parts[n]
            # tail looks like: "NAMEnVALUE" — strip "NAMEn" prefix
            sub(/^[A-Za-z_][A-Za-z0-9_]*n/, "", tail)
            if (tail != "") print tail
            found = 1
            next
        }
        found { print }
    ' "$1"
}

# Normalize interpreter output:
# - Remove leading/trailing whitespace
# - Collapse multiple blank lines
# - Remove "Process: NAME" lines (interp banner)
normalize_output() {
    sed -e '/^Process: /d' \
        -e '/^step limit/d' \
        -e 's/n$//' \
        -e 's/[[:space:]]*$//' \
        "$1" | awk 'NF || prev { print; prev = NF }'
}

# ====================================================================
# Find tests
# ====================================================================

if [ -n "$SINGLE" ]; then
    # Allow either basename or full path
    case "$SINGLE" in
        */*) TESTS="$SINGLE" ;;
        *)   TESTS="$INTERP_DIR/$SINGLE.cast3" ;;
    esac
    if [ ! -f "$TESTS" ]; then
        echo "$0: test not found: $TESTS" >&2
        exit 1
    fi
else
    TESTS=$(ls "$INTERP_DIR"/*.cast3 2>/dev/null | sort)
fi

# ====================================================================
# Run tests
# ====================================================================

PASS=0
FAIL=0
SKIP=0

for f in $TESTS; do
    base=$(basename "$f" .cast3)
    expected="$INTERP_DIR/$base.expected-output"

    # Run interpreter
    "$CAST3C" "$f" --interp > "$TMPDIR/$base.raw" 2>&1
    extract_interp_output "$TMPDIR/$base.raw" > "$TMPDIR/$base.extracted"
    normalize_output "$TMPDIR/$base.extracted" > "$TMPDIR/$base.actual"

    if [ "$UPDATE" = 1 ]; then
        cp "$TMPDIR/$base.actual" "$expected"
        printf "  %-30s UPDATED\n" "$base"
        PASS=$((PASS + 1))
        continue
    fi

    if [ ! -f "$expected" ]; then
        printf "  %-30s SKIP (no .expected-output)\n" "$base"
        SKIP=$((SKIP + 1))
        continue
    fi

    if diff -q "$TMPDIR/$base.actual" "$expected" > /dev/null 2>&1; then
        printf "  %-30s PASS\n" "$base"
        PASS=$((PASS + 1))
    else
        printf "  %-30s FAIL\n" "$base"
        FAIL=$((FAIL + 1))
        if [ "$VERBOSE" = 1 ]; then
            diff "$expected" "$TMPDIR/$base.actual" | head -20 | sed 's/^/      /'
        fi
    fi
done

echo ""
echo "================================================================"
echo "  Total: $PASS pass, $FAIL fail, $SKIP skip"
echo "================================================================"

[ "$FAIL" -gt 0 ] && exit 1
exit 0
