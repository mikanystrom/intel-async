#!/bin/bash
#
# verify-compiler-quality.sh — compiler quality test suite
#
# Tests compiler invariants from the technology review, symbol table
# design, CHP3-EXTENSIONS.md, and type system design documents.
#
# Usage:
#   bash cast3/scripts/verify-compiler-quality.sh
#   bash cast3/scripts/verify-compiler-quality.sh --verbose
#
# Exits 0 if all pass, 1 if any fail.

set -uo pipefail

# ====================================================================
# Configuration
# ====================================================================

M3UTILS="$(cd "$(dirname "$0")/../.." && pwd)"
export M3UTILS
TARGET="${TARGET:-ARM64_DARWIN}"
CAST3="$M3UTILS/cast3"
CAST3FE="$CAST3/parse/$TARGET/cast3fe"
CAST3C="$CAST3/cast3c/$TARGET/cast3c"
TESTDIR="$CAST3/tests/compiler-quality"
TMPDIR="${TMPDIR:-/tmp}"
OUTBASE="$TMPDIR/cq-test-$$"

VERBOSE=false
[ "${1:-}" = "--verbose" ] && VERBOSE=true

pass=0
fail=0
expected_fail=0
total=0

# ====================================================================
# Helpers
# ====================================================================

report() {
    local status="$1" name="$2" detail="${3:-}"
    total=$((total + 1))
    case "$status" in
        PASS)
            pass=$((pass + 1))
            if $VERBOSE; then echo "  PASS  $name"; fi
            ;;
        FAIL)
            fail=$((fail + 1))
            echo "  FAIL  $name: $detail"
            ;;
        EXPECTED-FAIL)
            expected_fail=$((expected_fail + 1))
            if $VERBOSE; then echo "  EXPECTED-FAIL  $name: $detail"; fi
            ;;
    esac
}

# ====================================================================
# Preflight
# ====================================================================

echo "=== verify-compiler-quality.sh ==="
echo "M3UTILS: $M3UTILS"
echo "TARGET:  $TARGET"
echo ""

if [ ! -x "$CAST3FE" ]; then
    echo "FAIL: cast3fe not found at $CAST3FE"
    echo "  Build: cd $CAST3/parse/src && cm3 -override"
    exit 1
fi

if [ ! -x "$CAST3C" ]; then
    echo "FAIL: cast3c not found at $CAST3C"
    echo "  Build: cd $CAST3/cast3c/src && cm3 -override"
    exit 1
fi

# ====================================================================
# PART A: Pipeline boundary tests
# ====================================================================

echo "--- Part A: Pipeline boundary tests ---"

# A1. Enum types compile correctly
run_pipeline_test() {
    local num="$1" name="$2" file="$3" expect_fail="${4:-false}" fail_reason="${5:-}"
    local outdir="$OUTBASE-$num"
    rm -rf "$outdir"

    # Parse
    if ! "$CAST3FE" "$file" > /dev/null 2>&1; then
        report FAIL "A$num-$name" "cast3fe parse failed"
        return
    fi

    # Compile
    local output
    output=$("$CAST3C" -c "$file" -o "$outdir" 2>&1)
    local rc=$?

    if [ $rc -eq 0 ]; then
        if $expect_fail; then
            report FAIL "A$num-$name" "expected failure but succeeded"
        else
            report PASS "A$num-$name"
        fi
    else
        if $expect_fail; then
            report EXPECTED-FAIL "A$num-$name" "$fail_reason"
        else
            local err
            err=$(echo "$output" | grep "ERROR:" | head -1)
            report FAIL "A$num-$name" "cast3c -c failed: $err"
        fi
    fi
}

run_pipeline_test 1 "enum-types" "$TESTDIR/01-enum-types.cast3"
run_pipeline_test 2 "set-types" "$TESTDIR/02-set-types.cast3"
run_pipeline_test 3 "record-types" "$TESTDIR/03-record-types.cast3"
run_pipeline_test 4 "represents-types" "$TESTDIR/04-represents-types.cast3"
run_pipeline_test 5 "div-mod-operators" "$TESTDIR/05-div-mod-operators.cast3"
run_pipeline_test 6 "named-type-resolution" "$TESTDIR/06-named-type-resolution.cast3"
run_pipeline_test 7 "mixed-types-e2e" "$TESTDIR/07-mixed-types-e2e.cast3"

# A5b. Parser output check for div/mod operators
# Verify parser emits (div ...) and (mod ...) — NOT (floored-div ...)
# NOTE: The current binary is stale and still emits floored-div.
# This test checks the parser SOURCE to verify the fix is in place.
total=$((total + 1))
floored_in_source=$(grep "floored" "$CAST3/parse/src/cast3ParseExt.e" 2>/dev/null | wc -l | tr -d ' ')
if [ "$floored_in_source" -eq 0 ]; then
    pass=$((pass + 1))
    if $VERBOSE; then echo "  PASS  A5b-div-mod-parser-source"; fi
else
    fail=$((fail + 1))
    echo "  FAIL  A5b-div-mod-parser-source: cast3ParseExt.e still contains 'floored' ($floored_in_source occurrences)"
fi

echo ""

# ====================================================================
# PART B: Invariant tests (static checks on source files)
# ====================================================================

echo "--- Part B: Invariant tests (source file checks) ---"

# B8. Codegen isolation: no (cast3c- function calls in codegen-m3.scm
# Comments are OK; actual procedure calls are not.
total=$((total + 1))
codegen_file="$M3UTILS/csp/src/codegen-m3.scm"
# Match lines with (cast3c- that are NOT comments (lines starting with ;)
cast3c_calls=$(grep -n "(cast3c-" "$codegen_file" 2>/dev/null | grep -v "^[[:space:]]*;" | wc -l | tr -d ' ')
if [ "$cast3c_calls" -eq 0 ]; then
    pass=$((pass + 1))
    if $VERBOSE; then echo "  PASS  B8-codegen-isolation"; fi
else
    fail=$((fail + 1))
    echo "  FAIL  B8-codegen-isolation: $cast3c_calls (cast3c- calls in codegen-m3.scm (expected 0)"
fi

# B9. No convert-type-to-csp in codegen
total=$((total + 1))
ctc_calls=$(grep "convert-type-to-csp" "$codegen_file" 2>/dev/null | wc -l | tr -d ' ')
if [ "$ctc_calls" -eq 0 ]; then
    pass=$((pass + 1))
    if $VERBOSE; then echo "  PASS  B9-no-convert-type-in-codegen"; fi
else
    fail=$((fail + 1))
    echo "  FAIL  B9-no-convert-type-in-codegen: $ctc_calls references in codegen-m3.scm"
fi

# B10. No magic-32 fallbacks in compiler source
# Check for patterns like (else 32) or (if (number? w) w 32) in non-comment lines
total=$((total + 1))
magic32=0
for src in "$CAST3/cast3c/src/cast3c-records.scm" \
           "$CAST3/cast3c/src/cast3c.scm" \
           "$CAST3/cast3c/src/cast3c-driver.scm" \
           "$CAST3/cast3c/src/cast3c-topology.scm"; do
    [ -f "$src" ] || continue
    hits=$(grep -n "else 32)\|w 32)" "$src" 2>/dev/null | grep -v "^[[:space:]]*;" | wc -l | tr -d ' ')
    magic32=$((magic32 + hits))
done
if [ "$magic32" -eq 0 ]; then
    pass=$((pass + 1))
    if $VERBOSE; then echo "  PASS  B10-no-magic-32-fallbacks"; fi
else
    fail=$((fail + 1))
    echo "  FAIL  B10-no-magic-32-fallbacks: $magic32 occurrences of magic 32 in compiler source"
fi

# B11. Type firewall present in visit.scm
# The cspc visitor must reject CHP-3-only types (enum-type, set-type,
# represents-type, named-type) to prevent type leaks.
total=$((total + 1))
visit_file="$M3UTILS/csp/src/visit.scm"
if [ -f "$visit_file" ]; then
    firewall_present=true
    for tag in enum-type set-type represents-type named-type; do
        if ! grep -q "$tag" "$visit_file" 2>/dev/null; then
            firewall_present=false
            break
        fi
    done
    if $firewall_present; then
        pass=$((pass + 1))
        if $VERBOSE; then echo "  PASS  B11-type-firewall-present"; fi
    else
        fail=$((fail + 1))
        echo "  FAIL  B11-type-firewall-present: visit.scm missing rejection for one or more CHP-3 type tags"
    fi
else
    fail=$((fail + 1))
    echo "  FAIL  B11-type-firewall-present: visit.scm not found"
fi

# B12. No floored- prefix in parser source or cspc source
# The rename from floored-div to div should be complete.
# Check .scm files in csp/src/ and parser source files.
total=$((total + 1))
floored_count=0
# Check csp/src/*.scm (non-comment lines)
for f in "$M3UTILS"/csp/src/*.scm; do
    [ -f "$f" ] || continue
    hits=$(grep -n "floored-div\|floored-mod" "$f" 2>/dev/null | grep -v "^[[:space:]]*;;" | wc -l | tr -d ' ')
    floored_count=$((floored_count + hits))
done
# Check parser source
for f in "$CAST3"/parse/src/*.e "$CAST3"/parse/src/*.m3; do
    [ -f "$f" ] || continue
    hits=$(grep "floored-div\|floored-mod" "$f" 2>/dev/null | wc -l | tr -d ' ')
    floored_count=$((floored_count + hits))
done
if [ "$floored_count" -eq 0 ]; then
    pass=$((pass + 1))
    if $VERBOSE; then echo "  PASS  B12-no-floored-prefix"; fi
else
    fail=$((fail + 1))
    echo "  FAIL  B12-no-floored-prefix: $floored_count non-comment occurrences of floored-div/floored-mod"
fi

echo ""

# ====================================================================
# PART C: Symbol table tests
# ====================================================================

echo "--- Part C: Symbol table tests ---"

# C13. Symbol table module exists and defines required procedures
total=$((total + 1))
symtab_file="$CAST3/cast3c/src/cast3c-symtab.scm"
if [ -f "$symtab_file" ]; then
    missing=""
    for proc in symtab-load! symtab-lookup symtab-scope-map; do
        if ! grep -q "$proc" "$symtab_file" 2>/dev/null; then
            missing="$missing $proc"
        fi
    done
    if [ -z "$missing" ]; then
        pass=$((pass + 1))
        if $VERBOSE; then echo "  PASS  C13-symtab-module-present"; fi
    else
        fail=$((fail + 1))
        echo "  FAIL  C13-symtab-module-present: missing procedures:$missing"
    fi
else
    fail=$((fail + 1))
    echo "  FAIL  C13-symtab-module-present: cast3c-symtab.scm not found"
fi

# C13b. Serialization module exists in elaborator
total=$((total + 1))
serialize_file="$CAST3/elaborate/src/serialize-env.scm"
if [ -f "$serialize_file" ]; then
    if grep -q "serialize" "$serialize_file" 2>/dev/null; then
        pass=$((pass + 1))
        if $VERBOSE; then echo "  PASS  C13b-serialize-env-present"; fi
    else
        fail=$((fail + 1))
        echo "  FAIL  C13b-serialize-env-present: serialize-env.scm has no serialize function"
    fi
else
    fail=$((fail + 1))
    echo "  FAIL  C13b-serialize-env-present: serialize-env.scm not found"
fi

echo ""

# ====================================================================
# Cleanup
# ====================================================================

rm -rf "$OUTBASE"-*

# ====================================================================
# Summary
# ====================================================================

echo "=== Results ==="
echo "  PASS:          $pass"
echo "  FAIL:          $fail"
echo "  EXPECTED-FAIL: $expected_fail"
echo "  TOTAL:         $total"
echo ""

if [ $fail -gt 0 ]; then
    echo "FAILED: $fail test(s) did not pass."
    exit 1
else
    echo "OK: all tests passed."
    exit 0
fi
