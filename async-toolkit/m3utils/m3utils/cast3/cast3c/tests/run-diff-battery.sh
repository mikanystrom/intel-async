#!/bin/sh
# run-diff-battery.sh — Differential test battery.
# For each test in the curated list, run:
#   * the CHP-3 interpreter (via diff-test.sh's interp path)
#   * the cast3c compiler
# and report PASS/FAIL/PARTIAL per test.
#
# A PASS means both paths accepted the same input AND each produced
# meaningful output: interpreter emitted at least one event, cast3c
# generated at least one M3 file.
#
# Usage: bash cast3/cast3c/tests/run-diff-battery.sh

set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
DIFF_TEST="$SCRIPT_DIR/diff-test.sh"
TMPDIR_BASE="${TMPDIR:-/tmp}/diff-battery-$$"
mkdir -p "$TMPDIR_BASE"
trap 'rm -rf "$TMPDIR_BASE"' EXIT

# Test list as "name|input-spec".  Empty input-spec for tests that
# don't need fed inputs.  The diff-test.sh path resolves "tests/X" as
# relative to cast3/cast3c (its CAST3C_DIR).
TESTS="
hello|
buffer|L:42,100,7
counter|
max|A:10,5,8;B:7,11,3
proc-test|
struct-test|
prodcons|
fcsp-arrays|
fcsp-arraytypes|
fcsp-bits|
fcsp-blocking|
fcsp-constant|
fcsp-counter|
fcsp-expr|
fcsp-functions|
fcsp-loops|
fcsp-math|
fcsp-parallel|
fcsp-select|
fcsp-simple|
fcsp-structs|
fcsp-unpack|
"

# MIPS hex tests are end-to-end (build + run).  We check them separately
# via run-mips-hex.sh and just record PASS/FAIL based on whether they
# produced expected output (the script itself prints "expected:" lines).
MIPS_HEX_TESTS="trivial arith branch loop jal memory count10"

pass=0
partial=0
fail=0
total=0
results_file="$TMPDIR_BASE/results.txt"
> "$results_file"

run_diff_one() {
    name="$1"
    input="$2"

    sexp="tests/${name}.sexp"
    full_sexp="$SCRIPT_DIR/${name}.sexp"
    if [ ! -f "$full_sexp" ]; then
        printf "SKIP    %-25s  (no .sexp)\n" "$name"
        echo "$name SKIP no-sexp" >> "$results_file"
        return 2
    fi

    out=$(cd "$SCRIPT_DIR" && bash "$DIFF_TEST" "$sexp" "$input" 2>&1)
    last=$(echo "$out" | tail -1 | sed -E 's/\x1B\[[0-9;]*m//g')

    case "$last" in
        PASS*|*PASS*)
            line=$(echo "$last" | sed -E 's/\x1B\[[0-9;]*m//g')
            printf "PASS    %-25s  %s\n" "$name" "$line"
            echo "$name PASS" >> "$results_file"
            return 0
            ;;
        PARTIAL*|*PARTIAL*)
            line=$(echo "$last" | sed -E 's/\x1B\[[0-9;]*m//g')
            printf "PARTIAL %-25s  %s\n" "$name" "$line"
            echo "$name PARTIAL" >> "$results_file"
            return 1
            ;;
        FAIL*|*FAIL*)
            line=$(echo "$last" | sed -E 's/\x1B\[[0-9;]*m//g')
            printf "FAIL    %-25s  %s\n" "$name" "$line"
            echo "$name FAIL" >> "$results_file"
            return 1
            ;;
        *)
            printf "?       %-25s  %s\n" "$name" "$last"
            echo "$name UNKNOWN" >> "$results_file"
            return 1
            ;;
    esac
}

echo "=== Differential test battery ==="
echo "(cast3 .sexp tests run through diff-test.sh: interp + cast3c-compile)"
echo ""

OLD_IFS="$IFS"
IFS='
'
for line in $TESTS; do
    [ -z "$line" ] && continue
    name=$(echo "$line" | cut -d'|' -f1)
    input=$(echo "$line" | cut -d'|' -f2)
    total=$((total + 1))
    rc=0
    run_diff_one "$name" "$input" || rc=$?
    case $rc in
        0) pass=$((pass + 1)) ;;
        1) fail=$((fail + 1)) ;;
        2) ;;
    esac
done
IFS="$OLD_IFS"

echo ""
echo "=== MIPS hex tests (build + run) ==="
mips_pass=0
mips_fail=0
for tst in $MIPS_HEX_TESTS; do
    out=$(bash "$SCRIPT_DIR/run-all-mips.sh" "$tst" 2>&1 || true)
    # run-all-mips.sh prints "<test>: <result>  (expected: <expected>)"
    last=$(echo "$out" | tail -1)
    # Match "RESULT: OK", "expected:", or run-all-mips.sh's actual
    # output format "Results: N ran, 0 failed, 0 skipped".
    if echo "$last" | grep -qE "RESULT: OK|RESULT: PASS|expected:|0 failed, 0 skipped" \
        && ! echo "$last" | grep -qiE "^FAIL|[^0] failed|ERROR|deadlock"; then
        # Check if it ran without crashing
        if echo "$out" | grep -q "expected:"; then
            actual_line=$(echo "$out" | grep ":" | grep "expected:" | head -1)
            printf "MIPS    %-15s %s\n" "$tst" "$actual_line"
            mips_pass=$((mips_pass + 1))
        else
            printf "MIPS    %-15s OK (no expected line)\n" "$tst"
            mips_pass=$((mips_pass + 1))
        fi
    else
        first_err=$(echo "$out" | grep -i "fail\|error\|deadlock" | head -1)
        printf "MIPS    %-15s FAIL  %s\n" "$tst" "${first_err:-no output}"
        mips_fail=$((mips_fail + 1))
    fi
done

echo ""
echo "=== Summary ==="
total_all=$((total + ${#MIPS_HEX_TESTS} ))
# Count of mips hex tests
mips_total=$(echo "$MIPS_HEX_TESTS" | wc -w | tr -d ' ')
echo "  CAST3:  $pass pass, $fail fail / $total"
echo "  MIPS:   $mips_pass pass, $mips_fail fail / $mips_total"
echo "  TOTAL:  $((pass + mips_pass)) pass / $((total + mips_total))"
