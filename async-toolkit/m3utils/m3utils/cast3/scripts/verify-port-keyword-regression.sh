#!/bin/sh
# verify-port-keyword-regression.sh — Quality gate for Agent B's port-keyword work
#
# Run this after merging B's port-keyword branch to confirm no regressions.
# Compares current test results against the baseline from 2026-04-11.
#
# Exit 0 if all baseline-passing tests still pass.
# Exit 1 if any regression detected.
#
# Usage:
#   bash cast3/scripts/verify-port-keyword-regression.sh

set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CAST3_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
CAST3FE="$CAST3_DIR/parse/ARM64_DARWIN/cast3fe"
TMPDIR="${TMPDIR:-/tmp}/port-keyword-verify-$$"
mkdir -p "$TMPDIR"
trap "rm -rf $TMPDIR" EXIT

# Baseline counts (from regression-baseline-20260411.md)
BASELINE_PARSER_POS=106
BASELINE_OPS=20
BASELINE_MIPS=7
BASELINE_DESIGNS=47

regressed=0

echo "================================================================"
echo "  Port-Keyword Regression Verification"
echo "  Baseline: 2026-04-11 commit 6ec2abb5d"
echo "  Current:  $(git log --oneline -1 2>/dev/null || echo 'unknown')"
echo "================================================================"
echo ""

# --- 1. Parser positive tests ---
echo "--- Parser positive tests (cast3/tests/*.expected.sexp) ---"
parser_pass=0
parser_fail=0
parser_fails=""
for f in "$CAST3_DIR"/tests/*.cast3; do
    exp="${f%.cast3}.expected.sexp"
    [ -f "$exp" ] || continue
    "$CAST3FE" "$f" > "$TMPDIR/out.sexp" 2>/dev/null
    if diff -q "$TMPDIR/out.sexp" "$exp" > /dev/null 2>&1; then
        parser_pass=$((parser_pass + 1))
    else
        parser_fail=$((parser_fail + 1))
        parser_fails="$parser_fails $(basename "$f")"
    fi
done
echo "  Pass: $parser_pass (baseline: $BASELINE_PARSER_POS)"
echo "  Fail: $parser_fail"
if [ "$parser_pass" -lt "$BASELINE_PARSER_POS" ]; then
    echo "  ** REGRESSION: $((BASELINE_PARSER_POS - parser_pass)) tests lost **"
    echo "  Lost:$parser_fails"
    regressed=1
elif [ "$parser_pass" -gt "$BASELINE_PARSER_POS" ]; then
    echo "  IMPROVEMENT: $((parser_pass - BASELINE_PARSER_POS)) new passes"
fi
echo ""

# --- 2. Ops parser tests ---
echo "--- Ops parser tests (cast3/tests/ops/*.expected.sexp) ---"
ops_pass=0
ops_fail=0
for f in "$CAST3_DIR"/tests/ops/*.cast3; do
    exp="${f%.cast3}.expected.sexp"
    [ -f "$exp" ] || continue
    "$CAST3FE" "$f" > "$TMPDIR/out.sexp" 2>/dev/null
    if diff -q "$TMPDIR/out.sexp" "$exp" > /dev/null 2>&1; then
        ops_pass=$((ops_pass + 1))
    else
        ops_fail=$((ops_fail + 1))
    fi
done
echo "  Pass: $ops_pass (baseline: $BASELINE_OPS)"
echo "  Fail: $ops_fail"
if [ "$ops_pass" -lt "$BASELINE_OPS" ]; then
    echo "  ** REGRESSION: $((BASELINE_OPS - ops_pass)) tests lost **"
    regressed=1
elif [ "$ops_pass" -gt "$BASELINE_OPS" ]; then
    echo "  IMPROVEMENT: $((ops_pass - BASELINE_OPS)) new passes"
fi
echo ""

# --- 3. MiniMIPS hex tests ---
echo "--- MiniMIPS hex tests (7 hand-written) ---"
mips_pass=0
mips_fail=0
mips_fails=""
GTIMEOUT=$(command -v gtimeout || command -v timeout || echo "")
for t in trivial arith branch loop jal memory count10; do
    if [ -n "$GTIMEOUT" ]; then
        result=$("$GTIMEOUT" 60 bash "$SCRIPT_DIR/run-minimips-test.sh" "$t" 2>&1 | tail -1)
    else
        result=$(bash "$SCRIPT_DIR/run-minimips-test.sh" "$t" 2>&1 | tail -1)
    fi
    if echo "$result" | grep -q 'exit'; then
        mips_pass=$((mips_pass + 1))
    else
        mips_fail=$((mips_fail + 1))
        mips_fails="$mips_fails $t"
    fi
done
echo "  Pass: $mips_pass (baseline: $BASELINE_MIPS)"
echo "  Fail: $mips_fail"
if [ "$mips_pass" -lt "$BASELINE_MIPS" ]; then
    echo "  ** REGRESSION: $((BASELINE_MIPS - mips_pass)) tests lost **"
    echo "  Lost:$mips_fails"
    regressed=1
fi
echo ""

# --- 4. Design file parsing ---
echo "--- Design file parsing (cast3/designs/**/*.cast3) ---"
design_pass=0
design_fail=0
design_fails=""
for f in $(find "$CAST3_DIR/designs" -name '*.cast3' -not -type l | sort); do
    "$CAST3FE" "$f" > /dev/null 2>&1
    if [ $? -eq 0 ]; then
        design_pass=$((design_pass + 1))
    else
        design_fail=$((design_fail + 1))
        short=$(echo "$f" | sed "s|$CAST3_DIR/designs/||")
        design_fails="$design_fails $short"
    fi
done
echo "  Pass: $design_pass (baseline: $BASELINE_DESIGNS)"
echo "  Fail: $design_fail"
if [ "$design_pass" -lt "$BASELINE_DESIGNS" ]; then
    echo "  ** REGRESSION: $((BASELINE_DESIGNS - design_pass)) tests lost **"
    echo "  Lost:$design_fails"
    regressed=1
elif [ "$design_pass" -gt "$BASELINE_DESIGNS" ]; then
    echo "  IMPROVEMENT: $((design_pass - BASELINE_DESIGNS)) new passes"
fi
echo ""

# --- Summary ---
echo "================================================================"
echo "  Summary"
echo "================================================================"
printf "| %-20s | %8s | %8s | %s |\n" "Category" "Baseline" "Current" "Status"
printf "| %-20s | %8s | %8s | %s |\n" "--------------------" "--------" "--------" "------"
status_parser="OK"; [ "$parser_pass" -lt "$BASELINE_PARSER_POS" ] && status_parser="REGRESSED"
status_ops="OK"; [ "$ops_pass" -lt "$BASELINE_OPS" ] && status_ops="REGRESSED"
status_mips="OK"; [ "$mips_pass" -lt "$BASELINE_MIPS" ] && status_mips="REGRESSED"
status_designs="OK"; [ "$design_pass" -lt "$BASELINE_DESIGNS" ] && status_designs="REGRESSED"
printf "| %-20s | %8d | %8d | %s |\n" "Parser positive" "$BASELINE_PARSER_POS" "$parser_pass" "$status_parser"
printf "| %-20s | %8d | %8d | %s |\n" "Ops parser" "$BASELINE_OPS" "$ops_pass" "$status_ops"
printf "| %-20s | %8d | %8d | %s |\n" "MiniMIPS hex" "$BASELINE_MIPS" "$mips_pass" "$status_mips"
printf "| %-20s | %8d | %8d | %s |\n" "Design parse" "$BASELINE_DESIGNS" "$design_pass" "$status_designs"
echo ""

if [ "$regressed" -eq 0 ]; then
    echo "RESULT: PASS — no regressions detected"
    exit 0
else
    echo "RESULT: FAIL — regressions detected"
    exit 1
fi
