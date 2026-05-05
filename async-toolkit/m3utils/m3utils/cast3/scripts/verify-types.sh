#!/bin/bash
#
# verify-types.sh — clean rebuild + run all type tests
#
# Rebuilds cast3c and cast3fe from source, then runs every test in
# cast3/tests/types/ and reports results.
#
# Usage:
#   bash cast3/scripts/verify-types.sh             # full clean rebuild + test
#   bash cast3/scripts/verify-types.sh --no-clean  # skip rebuild (fast re-run)
#   bash cast3/scripts/verify-types.sh --verbose   # print each test result
#   bash cast3/scripts/verify-types.sh --fail-list # print FAIL test names only
#
# Exits 0 if zero FAIL (wrong output).
# COMPILE-ERR is acceptable (unimplemented features).
# FAIL means a regression.

set -uo pipefail

# ====================================================================
# Configuration (derived from script location, no hardcoded paths)
# ====================================================================

M3UTILS="$(cd "$(dirname "$0")/../.." && pwd)"
export M3UTILS
CM3="${CM3_BIN:-$(which cm3 2>/dev/null || echo /Users/mika/cm3/install/bin/cm3)}"
export PATH="$(dirname "$CM3"):${PATH}"
TARGET="${TARGET:-ARM64_DARWIN}"
export TARGET

CAST3="$M3UTILS/cast3"
TYPES_DIR="$CAST3/tests/types"
JOBS=4

# ====================================================================
# Options
# ====================================================================

DO_CLEAN=true
VERBOSE=false
FAIL_LIST=false

while [ $# -gt 0 ]; do
    case "$1" in
        --no-clean)  DO_CLEAN=false; shift ;;
        --verbose)   VERBOSE=true; shift ;;
        --fail-list) FAIL_LIST=true; shift ;;
        -j)          JOBS="$2"; shift 2 ;;
        *)           echo "Unknown option: $1" >&2; exit 1 ;;
    esac
done

echo "=== verify-types.sh ==="
echo "M3UTILS: $M3UTILS"
echo "CM3:     $CM3"
echo "TARGET:  $TARGET"
echo "JOBS:    $JOBS"
echo ""

# ====================================================================
# Step 1: Clean rebuild (unless --no-clean)
# ====================================================================

if $DO_CLEAN; then
    echo "--- Step 1: Rebuilding cast3fe (parser) ---"
    rm -rf "$CAST3/parse/$TARGET"
    (cd "$CAST3/parse/src" && "$CM3" -override > /dev/null 2>&1)
    if [ ! -x "$CAST3/parse/$TARGET/cast3fe" ]; then
        echo "FAIL: cast3fe build failed"
        exit 1
    fi
    echo "  cast3fe: OK"

    echo "--- Step 2: Rebuilding cast3c (compiler) ---"
    rm -rf "$CAST3/cast3c/$TARGET"
    (cd "$CAST3/cast3c/src" && "$CM3" -override > /dev/null 2>&1)
    if [ ! -x "$CAST3/cast3c/$TARGET/cast3c" ]; then
        echo "FAIL: cast3c build failed"
        exit 1
    fi
    echo "  cast3c: OK"
    echo ""
else
    echo "(skipping rebuild — --no-clean)"
    echo ""
fi

# ====================================================================
# Step 2: Collect test directories
# ====================================================================

echo "--- Running type tests ---"

# Delete old .result files
find "$TYPES_DIR" -name .result -delete 2>/dev/null

# Collect test directories (absolute paths — required because
# run-one-test.sh does cd into the test dir)
test_dirs=()
for d in "$TYPES_DIR"/*/; do
    [ -d "$d/src" ] || continue
    [ -f "$d/expected" ] || continue
    test_dirs+=("$(cd "$d" && pwd)")
done

total=${#test_dirs[@]}
echo "  Found $total tests"

# ====================================================================
# Step 3: Run tests in parallel
# ====================================================================

printf '%s\n' "${test_dirs[@]}" | \
    xargs -P "$JOBS" -I {} sh "$TYPES_DIR/run-one-test.sh" {}

# ====================================================================
# Step 4: Tally results
# ====================================================================

pass=0
fail=0
compile_err=0
skip=0

for d in "${test_dirs[@]}"; do
    result_file="$d/.result"
    if [ ! -f "$result_file" ]; then
        skip=$((skip + 1))
        continue
    fi
    result=$(cat "$result_file")
    case "$result" in
        PASS*)
            pass=$((pass + 1))
            if $VERBOSE; then echo "  PASS $(basename "$d")"; fi
            ;;
        "FAIL "*build-error*|"FAIL "*no-binary*)
            compile_err=$((compile_err + 1))
            if $VERBOSE; then echo "  COMPILE-ERR $(basename "$d")"; fi
            ;;
        FAIL*)
            fail=$((fail + 1))
            if $VERBOSE || $FAIL_LIST; then echo "  FAIL $(basename "$d")"; fi
            ;;
        SKIP*)
            skip=$((skip + 1))
            if $VERBOSE; then echo "  SKIP $(basename "$d")"; fi
            ;;
    esac
done

# ====================================================================
# Step 5: Summary
# ====================================================================

echo ""
echo "=== Results ==="
echo "  PASS:        $pass"
echo "  FAIL:        $fail (wrong output — regressions)"
echo "  COMPILE-ERR: $compile_err (build failures — unimplemented)"
echo "  SKIP:        $skip"
echo "  TOTAL:       $total"
echo ""

if [ $fail -gt 0 ]; then
    echo "FAILED: $fail test(s) produced wrong output."
    if ! $FAIL_LIST; then
        echo "Run with --fail-list to see which tests failed."
    fi
    exit 1
else
    echo "OK: no regressions."
    exit 0
fi
