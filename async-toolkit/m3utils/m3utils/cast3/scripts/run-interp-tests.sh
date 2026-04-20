#!/bin/sh
# run-interp-tests.sh — Run all interpreter tests in cast3/tests/interp/
#
# For each foo.cast3 file:
#   1. Run run-interp.sh on it (parse + elaborate + interpret)
#   2. Extract the interpreter output (strip flat-design S-expression prefix)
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
<<<<<<< HEAD
RUN_INTERP="$SCRIPT_DIR/run-interp.sh"
=======
CAST3C="$CAST3_DIR/cast3c/cast3c-driver"
>>>>>>> origin/csp-decomposition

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

if [ ! -f "$RUN_INTERP" ]; then
    echo "$0: run-interp.sh not found at $RUN_INTERP" >&2
    exit 1
fi

# ====================================================================
# Helpers
# ====================================================================

# Extract interpreter output from run-interp.sh output.
# The output starts with a (flat-design ...) S-expression, followed by
# the interpreter's print/channel output. We strip the S-expression.
extract_interp_output() {
    awk '
    BEGIN { in_sexp=0; depth=0 }
    /^\(flat-design/ { in_sexp=1 }
    in_sexp {
        for(i=1;i<=length($0);i++) {
            c=substr($0,i,1)
            if(c=="(") depth++
            if(c==")") depth--
        }
        if(depth<=0) { in_sexp=0 }
        next
    }
    { print }
    ' "$1"
}

# Normalize interpreter output:
# - Remove "Process: NAME" lines
# - Remove step-limit warnings
# - Strip trailing whitespace
# - Collapse multiple blank lines
normalize_output() {
    sed -e '/^Process: /d' \
        -e '/^=== CHP-3 Interpreter ===/d' \
        -e '/^step limit/d' \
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
    bash "$RUN_INTERP" "$f" > "$TMPDIR/$base.raw" 2>&1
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
