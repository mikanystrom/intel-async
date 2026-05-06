#!/bin/sh
# cast3-regress.sh — CAST-3 regression testing orchestrator (#64)
#
# Runs regression tests across all categories and reports results.
#
# Usage:
#   bash cast3/scripts/cast3-regress.sh                    # all categories
#   bash cast3/scripts/cast3-regress.sh --category P       # parser only
#   bash cast3/scripts/cast3-regress.sh --category P,D     # parser + design
#   bash cast3/scripts/cast3-regress.sh --no-rebuild       # skip rebuild
#   bash cast3/scripts/cast3-regress.sh -j 8               # parallelism
#
# Categories:
#   P = Parser positive + error-rejection tests
#   D = Design parse tests
#   T = Type system end-to-end tests
#
# Result vocabulary:
#   PASS          — output matches expected
#   FAIL          — output wrong, crash, or unimplemented
#   EXPECTED-FAIL — error-rejection test correctly rejected
#   ERROR         — could not run (missing binary, timeout)
#
# Exit: 0 if zero FAIL, 1 otherwise.

set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CAST3_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
M3UTILS="${M3UTILS:-$(cd "$CAST3_ROOT/.." && pwd)}"
TARGET="${TARGET:-ARM64_DARWIN}"
CM3_BIN="${CM3_BIN:-$(which cm3 2>/dev/null || echo /Users/mika/cm3/install/bin/cm3)}"
TIMEOUT_CMD="${TIMEOUT_CMD:-gtimeout}"

export M3UTILS TARGET CM3_BIN TIMEOUT_CMD
export PATH="$(dirname "$CM3_BIN"):${CAST3_ROOT}/cast3c/${TARGET}:${CAST3_ROOT}/parse/${TARGET}:${PATH}"

CATEGORIES="P,D,T"
DO_REBUILD=true
JOBS=4
RESULTS_FILE=$(mktemp /tmp/cast3-regress-XXXXXX)

# Parse arguments
while [ $# -gt 0 ]; do
    case "$1" in
        --category) CATEGORIES="$2"; shift 2 ;;
        --no-rebuild) DO_REBUILD=false; shift ;;
        -j) JOBS="$2"; shift 2 ;;
        *) echo "Unknown option: $1"; exit 1 ;;
    esac
done

export REGRESS_JOBS="$JOBS"

echo "================================================"
echo "  CAST-3 Regression Test Suite"
echo "================================================"
echo "M3UTILS:    $M3UTILS"
echo "TARGET:     $TARGET"
echo "Categories: $CATEGORIES"
echo "Rebuild:    $DO_REBUILD"
echo "Jobs:       $JOBS"
echo ""

# ============================================================
# Step 1: Optional rebuild
# ============================================================
if $DO_REBUILD; then
    echo "--- Rebuilding infrastructure ---"

    # Build cspc infrastructure (needed by cast3c)
    CSP_ROOT="$M3UTILS/csp"
    for pkg in cspgrammar cspsimlib mdd cspclib; do
        echo "  Building $pkg..."
        (cd "$CSP_ROOT/$pkg/src" && "$CM3_BIN" -override >/dev/null 2>&1) || {
            echo "ERROR: $pkg build failed"; exit 1
        }
    done

    # Build cast3 tools
    echo "  Building cast3fe..."
    (cd "$CAST3_ROOT/parse/src" && "$CM3_BIN" -override >/dev/null 2>&1) || {
        echo "ERROR: cast3fe build failed"; exit 1
    }
    echo "  Building cast3c..."
    (cd "$CAST3_ROOT/cast3c/src" && "$CM3_BIN" -override >/dev/null 2>&1) || {
        echo "ERROR: cast3c build failed"; exit 1
    }
    echo "  Building cast3 library..."
    (cd "$CAST3_ROOT/src" && "$CM3_BIN" -override >/dev/null 2>&1) || {
        echo "WARNING: cast3 library build failed (type tests may fail)"
    }

    echo "  Build complete."
    echo ""
fi

# ============================================================
# Step 2: Verify prerequisites
# ============================================================
if [ ! -x "$CAST3_ROOT/parse/$TARGET/cast3fe" ]; then
    echo "ERROR: cast3fe not found. Run without --no-rebuild or build manually."
    exit 1
fi

# ============================================================
# Step 3: Run category runners
# ============================================================
> "$RESULTS_FILE"

run_category() {
    cat="$1"
    runner="$2"
    echo "--- Category $cat ---"
    if [ -x "$runner" ] || [ -f "$runner" ]; then
        sh "$runner" >> "$RESULTS_FILE" 2>/dev/null
    else
        echo "ERROR $cat runner 0 script-not-found: $runner" >> "$RESULTS_FILE"
    fi
}

# Split categories by comma and run each
IFS=','
for cat in $CATEGORIES; do
    case "$cat" in
        P) run_category P "$SCRIPT_DIR/run-parser-tests.sh" ;;
        D) run_category D "$SCRIPT_DIR/run-design-tests.sh" ;;
        T) run_category T "$SCRIPT_DIR/run-type-tests-regress.sh" ;;
        *) echo "WARNING: Unknown category '$cat', skipping" ;;
    esac
done
unset IFS

# ============================================================
# Step 4: Tally and report
# ============================================================
echo ""
echo "================================================"
echo "  Results Summary"
echo "================================================"

total=0; pass=0; fail=0; efail=0; err=0

while IFS= read -r line; do
    [ -z "$line" ] && continue
    status=$(echo "$line" | awk '{print $1}')
    total=$((total + 1))
    case "$status" in
        PASS)          pass=$((pass + 1)) ;;
        FAIL)          fail=$((fail + 1)) ;;
        EXPECTED-FAIL) efail=$((efail + 1)) ;;
        ERROR)         err=$((err + 1)) ;;
    esac
done < "$RESULTS_FILE"

# Per-category summary
printf "\n%-12s %6s %6s %6s %6s %6s\n" "Category" "Total" "Pass" "Fail" "E-Fail" "Error"
printf "%-12s %6s %6s %6s %6s %6s\n" "--------" "-----" "----" "----" "------" "-----"

for cat in P D T; do
    echo "$CATEGORIES" | grep -q "$cat" || continue
    ct=$(grep "^[A-Z]* $cat " "$RESULTS_FILE" | wc -l | tr -d ' ')
    cp=$(grep "^PASS $cat " "$RESULTS_FILE" | wc -l | tr -d ' ')
    cf=$(grep "^FAIL $cat " "$RESULTS_FILE" | wc -l | tr -d ' ')
    ce=$(grep "^EXPECTED-FAIL $cat " "$RESULTS_FILE" | wc -l | tr -d ' ')
    cr=$(grep "^ERROR $cat " "$RESULTS_FILE" | wc -l | tr -d ' ')
    printf "%-12s %6d %6d %6d %6d %6d\n" "$cat" "$ct" "$cp" "$cf" "$ce" "$cr"
done

printf "%-12s %6d %6d %6d %6d %6d\n" "TOTAL" "$total" "$pass" "$fail" "$efail" "$err"

# List failures (first 20)
if [ $fail -gt 0 ]; then
    echo ""
    echo "--- Failures ---"
    grep "^FAIL " "$RESULTS_FILE" | head -20
    remaining=$((fail - 20))
    [ $remaining -gt 0 ] && echo "  ... and $remaining more"
fi

# List errors (first 10)
if [ $err -gt 0 ]; then
    echo ""
    echo "--- Errors ---"
    grep "^ERROR " "$RESULTS_FILE" | head -10
fi

# Cleanup
rm -f "$RESULTS_FILE"

echo ""
if [ $fail -eq 0 ]; then
    echo "RESULT: PASS (zero failures)"
    exit 0
else
    echo "RESULT: FAIL ($fail failure(s))"
    exit 1
fi
