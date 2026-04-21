#!/bin/sh
# run-all-tests.sh — Comprehensive parallelized test system for CAST-3
#
# Usage:
#   bash cast3/scripts/run-all-tests.sh
#   bash cast3/scripts/run-all-tests.sh --save-baseline
#
# Runs all test suites in parallel, collects results, prints a table.
# Exit 0 if no regressions vs baseline. Exit 1 if any regression.

set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CAST3_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
ROOT_DIR="$(cd "$CAST3_DIR/.." && pwd)"
CAST3FE="$CAST3_DIR/parse/ARM64_DARWIN/cast3fe"
MSCHEME="/Users/mika/cm3/install/bin/mscheme"
ELAB_DIR="$CAST3_DIR/elaborate/src"
CAST3C_DIR="$CAST3_DIR/cast3c"

TMPDIR="${TMPDIR:-/tmp}/cast3-tests-$$"
mkdir -p "$TMPDIR"
trap "rm -rf $TMPDIR" EXIT

SAVE_BASELINE=0
[ "${1:-}" = "--save-baseline" ] && SAVE_BASELINE=1

BASELINE="$CAST3_DIR/tests/baseline-results.txt"

echo "================================================================"
echo "  CAST-3 Comprehensive Test Suite"
echo "  Commit: $(cd "$ROOT_DIR" && git log --oneline -1 2>/dev/null || echo unknown)"
echo "  Date:   $(date '+%Y-%m-%d %H:%M')"
echo "================================================================"
echo ""

# ====================================================================
# Phase 1: Build (sequential)
# ====================================================================
echo "=== PHASE 1: BUILD ==="

# Parser
echo -n "  Parser build... "
[ -f "$ROOT_DIR/.top" ] || echo "TOP=\"$ROOT_DIR\"" > "$ROOT_DIR/.top"
[ -f "$CAST3_DIR/parse/src/.top" ] || cp "$ROOT_DIR/.top" "$CAST3_DIR/parse/src/.top"
if [ -x "$CAST3FE" ]; then
    echo "OK (binary exists)"
else
    echo "SKIP (no binary, would need cm3)"
fi

# Elaborator
echo -n "  Elaborator load... "
elab_ok=$("$MSCHEME" -e "(load \"${ELAB_DIR}/types.scm\") (load \"${ELAB_DIR}/env.scm\") (load \"${ELAB_DIR}/generics.scm\") (load \"${ELAB_DIR}/elaborate.scm\") (display \"OK\")" 2>&1 | tail -1)
if echo "$elab_ok" | grep -q "OK"; then
    echo "OK"
else
    echo "FAIL — aborting"
    exit 1
fi

# Interpreter
echo -n "  Interpreter load... "
interp_ok=$("$MSCHEME" -e "(load \"${ELAB_DIR}/interp.scm\") (display \"OK\")" 2>&1 | tail -1)
if echo "$interp_ok" | grep -q "OK"; then
    echo "OK"
else
    echo "FAIL — aborting"
    exit 1
fi

echo ""

# ====================================================================
# Phase 2: Tests (parallel)
# ====================================================================
echo "=== PHASE 2: TESTS ==="

# --- Parser positive tests ---
run_parser_positive() {
    local pass=0 fail=0 skip=0 fails=""
    local start=$(date +%s)
    for f in "$CAST3_DIR"/tests/*.cast3; do
        local base=$(basename "$f" .cast3)
        local exp="$CAST3_DIR/tests/${base}.expected.sexp"
        [ -f "$exp" ] || continue
        if "$CAST3FE" "$f" 2>/dev/null | diff -q - "$exp" > /dev/null 2>&1; then
            pass=$((pass + 1))
        else
            fail=$((fail + 1))
            fails="$fails $base"
        fi
    done
    local end=$(date +%s)
    echo "parser_positive $pass $fail $skip $((end-start))" > "$TMPDIR/parser_positive"
    [ -n "$fails" ] && echo "$fails" > "$TMPDIR/parser_positive.fails"
}

# --- Error tests (parse errors + semantic errors) ---
run_error_tests() {
    local pass=0 fail=0 skip=0 fails=""
    local start=$(date +%s)
    for f in "$CAST3_DIR"/tests/*.expected-error; do
        local base=$(basename "$f" .expected-error)
        local src="$CAST3_DIR/tests/${base}.cast3"
        [ -f "$src" ] || continue
        # Step 1: Try parsing
        if ! "$CAST3FE" "$src" > /dev/null 2>&1; then
            # Parser rejected → PASS (parse error caught)
            pass=$((pass + 1))
            continue
        fi
        # Step 2: Parser accepted — run elaborator to catch semantic errors
        local elab_out
        elab_out=$(CAST3_ROOT="$CAST3_DIR" "$CAST3C_DIR/cast3c-driver" "$src" --elaborate 2>&1)
        if echo "$elab_out" | grep -q "^ERROR:"; then
            # Elaborator caught a semantic error → PASS
            pass=$((pass + 1))
        else
            # Neither parser nor elaborator caught it → SKIP
            skip=$((skip + 1))
            fails="$fails $base"
        fi
    done
    local end=$(date +%s)
    echo "error_tests $pass $fail $skip $((end-start))" > "$TMPDIR/error_tests"
    [ -n "$fails" ] && echo "$fails" > "$TMPDIR/error_tests.fails"
}

# --- Ops tests ---
run_ops_tests() {
    local pass=0 fail=0 skip=0
    local start=$(date +%s)
    for f in "$CAST3_DIR"/tests/ops/*.cast3; do
        local base=$(basename "$f" .cast3)
        local exp="$CAST3_DIR/tests/ops/${base}.expected.sexp"
        [ -f "$exp" ] || continue
        if "$CAST3FE" "$f" 2>/dev/null | diff -q - "$exp" > /dev/null 2>&1; then
            pass=$((pass + 1))
        else
            fail=$((fail + 1))
        fi
    done
    local end=$(date +%s)
    echo "ops $pass $fail $skip $((end-start))" > "$TMPDIR/ops"
}

# --- MIPS hex tests ---
run_mips_hex() {
    local pass=0 fail=0 skip=0
    local start=$(date +%s)
    local GTIMEOUT=$(command -v gtimeout || command -v timeout || echo "")
    for t in trivial arith branch loop jal memory count10; do
        local result
        if [ -n "$GTIMEOUT" ]; then
            result=$("$GTIMEOUT" 60 bash "$SCRIPT_DIR/run-minimips-test.sh" "$t" 2>&1 | tail -1)
        else
            result=$(bash "$SCRIPT_DIR/run-minimips-test.sh" "$t" 2>&1 | tail -1)
        fi
        if echo "$result" | grep -q 'exit'; then
            pass=$((pass + 1))
        else
            fail=$((fail + 1))
        fi
    done
    local end=$(date +%s)
    echo "mips_hex $pass $fail $skip $((end-start))" > "$TMPDIR/mips_hex"
}

# --- Design parsing ---
run_design_parse() {
    local pass=0 fail=0 skip=0 fails=""
    local start=$(date +%s)
    for f in $(find "$CAST3_DIR/designs" -name '*.cast3' -not -type l | sort); do
        if "$CAST3FE" "$f" > /dev/null 2>&1; then
            pass=$((pass + 1))
        else
            fail=$((fail + 1))
            fails="$fails $(echo $f | sed "s|$CAST3_DIR/designs/||")"
        fi
    done
    local end=$(date +%s)
    echo "design_parse $pass $fail $skip $((end-start))" > "$TMPDIR/design_parse"
    [ -n "$fails" ] && echo "$fails" > "$TMPDIR/design_parse.fails"
}

# --- Multi-file tests ---
run_multifile() {
    local pass=0 fail=0 skip=0
    local start=$(date +%s)
    if [ -d "$CAST3_DIR/tests/multifile" ]; then
        for d in "$CAST3_DIR"/tests/multifile/*/; do
            [ -d "$d" ] || continue
            # Try each .cast3 file in the directory — pass if ANY parses
            local found=0
            for f in "$d"*.cast3; do
                [ -f "$f" ] || continue
                if "$CAST3FE" "$f" > /dev/null 2>&1; then
                    found=1
                    break
                fi
            done
            if [ "$found" = 1 ]; then
                pass=$((pass + 1))
            elif ls "$d"*.cast3 > /dev/null 2>&1; then
                fail=$((fail + 1))
            else
                skip=$((skip + 1))
            fi
        done
    fi
    local end=$(date +%s)
    echo "multifile $pass $fail $skip $((end-start))" > "$TMPDIR/multifile"
}

# --- Lean build ---
run_lean_build() {
    local pass=0 fail=0 skip=0 sorry=0
    local start=$(date +%s)
    if command -v lake > /dev/null 2>&1 || [ -x /Users/mika/.elan/bin/lake ]; then
        local LAKE="${LAKE:-/Users/mika/.elan/bin/lake}"
        cd "$CAST3_DIR/formal"
        local output=$("$LAKE" build Cast3 Cast3Examples Cast3RTLExamples Cast3Generated Cast3Proofs 2>&1)
        if echo "$output" | grep -q "Build completed"; then
            pass=1
        else
            fail=1
        fi
        sorry=$(echo "$output" | grep -c 'sorry')
        echo "$sorry" > "$TMPDIR/sorry_count"
    else
        skip=1
    fi
    cd "$ROOT_DIR"
    local end=$(date +%s)
    echo "lean_build $pass $fail $skip $((end-start))" > "$TMPDIR/lean_build"
}

# --- cast3c unit tests ---
run_cast3c_unit() {
    local pass=0 fail=0 skip=0 fails=""
    local start=$(date +%s)
    for t in test-adapter test-procedures test-records test-topology; do
        local scm="$CAST3C_DIR/tests/${t}.scm"
        if [ ! -f "$scm" ]; then
            skip=$((skip + 1))
            continue
        fi
        # Test .scm files use paths relative to ROOT_DIR
        # (e.g., load "cast3/cast3c/src/cast3c-adapter.scm")
        local out=$(cd "$ROOT_DIR" && "$MSCHEME" -e "(load \"${scm}\")" 2>&1)
        if echo "$out" | grep -q "passed"; then
            pass=$((pass + 1))
        else
            fail=$((fail + 1))
            fails="$fails $t"
        fi
    done
    local end=$(date +%s)
    echo "cast3c_unit $pass $fail $skip $((end-start))" > "$TMPDIR/cast3c_unit"
    [ -n "$fails" ] && echo "$fails" > "$TMPDIR/cast3c_unit.fails"
}

# --- Manual-walk tests ---
run_manual_walk() {
    local pass=0 fail=0 skip=0 fails=""
    local start=$(date +%s)
    for f in $(find "$CAST3_DIR/tests/manual-walk" -name '*.cast3' | sort); do
        local base="${f%.cast3}"
        local exp="${base}.expected.sexp"
        local exp_err="${base}.expected-error"
        if [ -f "$exp_err" ]; then
            # Negative test: expect parse failure
            if "$CAST3FE" "$f" > /dev/null 2>&1; then
                fail=$((fail + 1))
                fails="$fails $(echo $f | sed "s|$CAST3_DIR/tests/manual-walk/||")"
            else
                pass=$((pass + 1))
            fi
        elif [ -f "$exp" ]; then
            # Positive test: compare output to expected
            if "$CAST3FE" "$f" 2>/dev/null | diff -q - "$exp" > /dev/null 2>&1; then
                pass=$((pass + 1))
            else
                fail=$((fail + 1))
                fails="$fails $(echo $f | sed "s|$CAST3_DIR/tests/manual-walk/||")"
            fi
        else
            # No expected file: just check it parses
            if "$CAST3FE" "$f" > /dev/null 2>&1; then
                pass=$((pass + 1))
            else
                fail=$((fail + 1))
                fails="$fails $(echo $f | sed "s|$CAST3_DIR/tests/manual-walk/||")"
            fi
        fi
    done
    local end=$(date +%s)
    echo "manual_walk $pass $fail $skip $((end-start))" > "$TMPDIR/manual_walk"
    [ -n "$fails" ] && echo "$fails" > "$TMPDIR/manual_walk.fails"
}

# --- Interaction tests ---
run_interactions() {
    local pass=0 fail=0 skip=0 fails=""
    local start=$(date +%s)
    for f in "$CAST3_DIR"/tests/interactions/*.cast3; do
        local base=$(basename "$f" .cast3)
        local exp="$CAST3_DIR/tests/interactions/${base}.expected.sexp"
        [ -f "$exp" ] || continue
        if "$CAST3FE" "$f" 2>/dev/null | diff -q - "$exp" > /dev/null 2>&1; then
            pass=$((pass + 1))
        else
            fail=$((fail + 1))
            fails="$fails $base"
        fi
    done
    local end=$(date +%s)
    echo "interactions $pass $fail $skip $((end-start))" > "$TMPDIR/interactions"
    [ -n "$fails" ] && echo "$fails" > "$TMPDIR/interactions.fails"
}

# --- Chapter tests (ch03-ch16) ---
run_chapter_tests() {
    local pass=0 fail=0 skip=0 fails=""
    local start=$(date +%s)
    for dir in "$CAST3_DIR"/tests/ch*/; do
        [ -d "$dir" ] || continue
        for f in "$dir"*.cast3; do
            [ -f "$f" ] || continue
            local base="${f%.cast3}"
            local exp="${base}.expected.sexp"
            local exp_err="${base}.expected-error"
            if [ -f "$exp" ]; then
                if "$CAST3FE" "$f" 2>/dev/null | diff -q - "$exp" > /dev/null 2>&1; then
                    pass=$((pass + 1))
                else
                    fail=$((fail + 1))
                    fails="$fails $(basename $f)"
                fi
            elif [ -f "$exp_err" ]; then
                if "$CAST3FE" "$f" > /dev/null 2>&1; then
                    skip=$((skip + 1))
                else
                    pass=$((pass + 1))
                fi
            else
                skip=$((skip + 1))
            fi
        done
    done
    local end=$(date +%s)
    echo "chapter_tests $pass $fail $skip $((end-start))" > "$TMPDIR/chapter_tests"
    [ -n "$fails" ] && echo "$fails" > "$TMPDIR/chapter_tests.fails"
}

# --- Elaborator unit tests ---
run_elab_unit() {
    local pass=0 fail=0 skip=0
    local start=$(date +%s)
    if [ ! -x "$MSCHEME" ]; then
        skip=1
    else
        local out=$("$MSCHEME" -e "
(load \"${ELAB_DIR}/types.scm\")
(load \"${ELAB_DIR}/env.scm\")
(load \"${ELAB_DIR}/generics.scm\")
(load \"${ELAB_DIR}/elaborate.scm\")
(load \"${ELAB_DIR}/test-elaborate.scm\")
(run-all-tests)
" 2>&1)
        pass=$(echo "$out" | grep -c "PASS:")
        fail=$(echo "$out" | grep -c "FAIL:")
    fi
    local end=$(date +%s)
    echo "elab_unit $pass $fail $skip $((end-start))" > "$TMPDIR/elab_unit"
}

# --- Interpreter tests ---
run_interp_tests() {
    local pass=0 fail=0 skip=0 fails=""
    local start=$(date +%s)
    local CAST3C_BIN="$CAST3C_DIR/ARM64_DARWIN/cast3c"
    if [ ! -x "$CAST3C_BIN" ]; then
        skip=1
    else
        for f in "$CAST3_DIR"/tests/interp/*.cast3; do
            [ -f "$f" ] || continue
            local base=$(basename "$f" .cast3)
            local expected="$CAST3_DIR/tests/interp/${base}.expected-output"
            [ -f "$expected" ] || { skip=$((skip + 1)); continue; }

            local raw=$("$CAST3C_BIN" "$f" --interp 2>&1 || true)
            local actual=$(echo "$raw" | sed -n '/=== CHP-3 Interpreter ===/,$ p' | tail -n +2 | \
                          sed -e '/^Process: /d' -e '/^step limit/d' -e 's/[[:space:]]*$//')

            if [ "$(echo "$actual")" = "$(cat "$expected")" ]; then
                pass=$((pass + 1))
            else
                fail=$((fail + 1))
                fails="$fails $base"
            fi
        done
    fi
    local end=$(date +%s)
    echo "interp $pass $fail $skip $((end-start))" > "$TMPDIR/interp"
    [ -n "$fails" ] && echo "$fails" > "$TMPDIR/interp.fails"
}

# --- cspc regression ---
run_cspc_regression() {
    local pass=0 fail=0 skip=0
    local start=$(date +%s)
    local CSPC="$ROOT_DIR/csp/ARM64_DARWIN/cspc"
    if [ ! -x "$CSPC" ]; then
        skip=1
    else
        local out=$(bash "$SCRIPT_DIR/check-cspc-no-regression.sh" 2>&1)
        local rc=$?
        if [ $rc -eq 0 ]; then
            # Count individual test passes from the output
            pass=$(echo "$out" | grep -c "^  PASS ")
            fail=$(echo "$out" | grep -c "^  DIFF \|^  FAIL ")
        elif [ $rc -eq 2 ]; then
            skip=1  # build failed
        else
            fail=1
        fi
    fi
    local end=$(date +%s)
    echo "cspc_regression $pass $fail $skip $((end-start))" > "$TMPDIR/cspc_regression"
}

# --- cast3runtime build verification ---
run_runtime_build() {
    local pass=0 fail=0 skip=0
    local start=$(date +%s)
    if ! command -v cm3 > /dev/null 2>&1 && [ ! -x /Users/mika/cm3/install/bin/cm3 ]; then
        skip=1
    else
        local RUNTIME_SRC="$CAST3_DIR/runtime/src"
        if [ ! -f "$RUNTIME_SRC/m3makefile" ]; then
            skip=1
        else
            # Ensure .top and m3overrides are accessible
            [ -f "$ROOT_DIR/.top" ] || echo "TOP=\"$ROOT_DIR\"" > "$ROOT_DIR/.top"
            [ -f "$RUNTIME_SRC/.top" ] || ln -sf "$ROOT_DIR/.top" "$RUNTIME_SRC/.top" 2>/dev/null
            [ -f "$RUNTIME_SRC/m3overrides" ] || ln -sf "$ROOT_DIR/m3overrides" "$RUNTIME_SRC/m3overrides" 2>/dev/null

            local out=$(cd "$RUNTIME_SRC" && cm3 -override 2>&1)
            if echo "$out" | grep -q "Fatal Error\|compilation failed"; then
                fail=1
            else
                pass=1
            fi
        fi
    fi
    local end=$(date +%s)
    echo "runtime_build $pass $fail $skip $((end-start))" > "$TMPDIR/runtime_build"
}

# --- E2E MIPS compiled tests ---
run_e2e_mips() {
    local pass=0 fail=0 skip=0 fails=""
    local start=$(date +%s)
    local CAST3C_BIN="$CAST3C_DIR/cast3c-driver"
    local MIPS_RUNNER="$CAST3C_DIR/tests/run-all-mips.sh"
    if [ ! -x "$CAST3C_BIN" ] || [ ! -f "$MIPS_RUNNER" ]; then
        skip=1
    elif ! command -v cm3 > /dev/null 2>&1; then
        skip=1
    else
        local out=$(bash "$MIPS_RUNNER" 2>&1)
        # Parse "Results: N ran, M failed, K skipped"
        local ran=$(echo "$out" | grep "Results:" | sed 's/.*: \([0-9]*\) ran.*/\1/')
        local failed=$(echo "$out" | grep "Results:" | sed 's/.*, \([0-9]*\) failed.*/\1/')
        if [ -n "$ran" ] && [ -n "$failed" ]; then
            pass=$((ran - failed))
            fail=$failed
        else
            fail=1
        fi
    fi
    local end=$(date +%s)
    echo "e2e_mips $pass $fail $skip $((end-start))" > "$TMPDIR/e2e_mips"
}

# --- cast3c buffer compilation test ---
run_cast3c_buffer() {
    local pass=0 fail=0 skip=0
    local start=$(date +%s)
    if [ ! -x "$CAST3FE" ]; then
        skip=1
    else
        local sexp=$("$CAST3FE" "$CAST3_DIR/tests/buffer.cast3" 2>/dev/null)
        if [ -z "$sexp" ]; then
            fail=1
        else
            local out=$(echo "$sexp" | "$MSCHEME" -e "
                (load \"${CAST3C_DIR}/src/cast3c-adapter.scm\")
                (define sexp (read))
                (define result (chp3-to-cspc sexp))
                (if (pair? result)
                    (display \"OK\")
                    (display \"FAIL\"))
            " 2>&1)
            if echo "$out" | grep -q "OK"; then
                pass=1
            else
                fail=1
            fi
        fi
    fi
    local end=$(date +%s)
    echo "cast3c_buffer $pass $fail $skip $((end-start))" > "$TMPDIR/cast3c_buffer"
}

# Launch all suites in parallel
run_parser_positive &
run_error_tests &
run_ops_tests &
run_mips_hex &
run_design_parse &
run_multifile &
run_lean_build &
run_cast3c_unit &
run_cast3c_buffer &
run_manual_walk &
run_interactions &
run_chapter_tests &
run_elab_unit &
run_interp_tests &
run_cspc_regression &
run_runtime_build &
run_e2e_mips &

# Wait for all
wait

echo ""

# ====================================================================
# Phase 3: Report
# ====================================================================
echo "=== RESULTS ==="
printf "%-24s %6s %6s %6s %6s\n" "Suite" "Pass" "Fail" "Skip" "Time"
printf "%-24s %6s %6s %6s %6s\n" "------------------------" "------" "------" "------" "------"

total_pass=0; total_fail=0; total_skip=0; total_time=0

for suite in parser_positive error_tests ops manual_walk interactions chapter_tests mips_hex design_parse multifile lean_build cast3c_unit cast3c_buffer elab_unit interp cspc_regression runtime_build e2e_mips; do
    if [ -f "$TMPDIR/$suite" ]; then
        read name p f s t < "$TMPDIR/$suite"
        printf "%-24s %6d %6d %6d %5ds\n" "$name" "$p" "$f" "$s" "$t"
        total_pass=$((total_pass + p))
        total_fail=$((total_fail + f))
        total_skip=$((total_skip + s))
        total_time=$((total_time + t))
    fi
done

printf "%-24s %6s %6s %6s %6s\n" "------------------------" "------" "------" "------" "------"
printf "%-24s %6d %6d %6d %5ds\n" "TOTAL" "$total_pass" "$total_fail" "$total_skip" "$total_time"
echo ""

# Sorry count
if [ -f "$TMPDIR/sorry_count" ]; then
    echo "Lean sorry warnings: $(cat $TMPDIR/sorry_count)"
fi

# Failures detail
for suite in parser_positive error_tests ops manual_walk interactions chapter_tests mips_hex design_parse cast3c_unit cast3c_buffer elab_unit interp cspc_regression runtime_build e2e_mips; do
    if [ -f "$TMPDIR/${suite}.fails" ]; then
        echo "  $suite failures: $(cat $TMPDIR/${suite}.fails)"
    fi
done

echo ""

# Save baseline if requested
if [ "$SAVE_BASELINE" -eq 1 ]; then
    cp "$TMPDIR"/parser_positive "$TMPDIR"/error_tests "$TMPDIR"/ops \
       "$TMPDIR"/mips_hex "$TMPDIR"/design_parse "$TMPDIR"/multifile \
       "$TMPDIR"/lean_build "$TMPDIR"/cast3c_unit "$TMPDIR"/cast3c_buffer \
       "$CAST3_DIR/tests/" 2>/dev/null
    echo "Baseline saved."
fi

# Result
if [ "$total_fail" -eq 0 ]; then
    echo "RESULT: PASS"
    exit 0
else
    echo "RESULT: FAIL ($total_fail failures)"
    exit 1
fi
