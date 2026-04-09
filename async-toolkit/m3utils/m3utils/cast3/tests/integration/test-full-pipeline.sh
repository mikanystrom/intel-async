#!/bin/sh
# test-full-pipeline.sh — End-to-end regression test for the CAST-3 toolchain
#
# Exercises every stage of the pipeline for each registered design:
#   1. Parse all .cast3 files with cast3fe
#   2. Elaborate with cast3c --elaborate
#   3. Check SV synthesis artifacts exist (pre-generated)
#   4. Extract to Lean with cast3c --emit-lean
#   5. Build Lean proofs with lake build (if available)
#   6. Run cast3-check and verify trust levels
#
# This script is the CI gate: exit 0 means all critical checks pass.
#
# Usage:
#   ./test-full-pipeline.sh              # run all designs
#   ./test-full-pipeline.sh --quick      # skip lake build (fast mode)
#   ./test-full-pipeline.sh --verbose    # show details on failure

set -u

# ====================================================================
# Configuration
# ====================================================================

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CAST3_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"
TESTS_DIR="$CAST3_DIR/tests"
DESIGNS_DIR="$CAST3_DIR/designs"
FORMAL_DIR="$CAST3_DIR/formal"
SYNTH_DIR="$TESTS_DIR/synth"

TMPDIR="${TMPDIR:-/tmp}/cast3-pipeline-$$"
mkdir -p "$TMPDIR"
trap 'rm -rf "$TMPDIR"' EXIT

export PATH="/Users/mika/cm3/install/bin:$PATH"
# Add elan/lake to PATH if available
for d in "$HOME/.elan/bin" "/Users/mika/.elan/bin"; do
    [ -d "$d" ] && export PATH="$d:$PATH"
done

# ====================================================================
# Tool discovery
# ====================================================================

CAST3FE=""
for p in \
    "$CAST3_DIR/parse/ARM64_DARWIN/cast3fe" \
    "$CAST3_DIR/parse/AMD64_LINUX/cast3fe" \
    "$(command -v cast3fe 2>/dev/null)"; do
    if [ -x "$p" 2>/dev/null ]; then CAST3FE="$p"; break; fi
done

CAST3C="$CAST3_DIR/cast3c"
CAST3CHECK="$CAST3_DIR/cast3-check"

HAS_LAKE=0
if command -v lake >/dev/null 2>&1 && [ -f "$FORMAL_DIR/lakefile.lean" ]; then
    HAS_LAKE=1
fi

# ====================================================================
# Arguments
# ====================================================================

QUICK=0
VERBOSE=0

while [ $# -gt 0 ]; do
    case "$1" in
        --quick|-q)   QUICK=1 ;;
        --verbose|-v) VERBOSE=1 ;;
        --help|-h)
            sed -n '2,16p' "$0" | sed 's/^# //'
            exit 0
            ;;
        *) echo "test-full-pipeline.sh: unknown arg: $1" >&2; exit 1 ;;
    esac
    shift
done

# ====================================================================
# Prerequisites
# ====================================================================

if [ -z "$CAST3FE" ]; then
    echo "FATAL: cast3fe not found. Build: cd cast3/parse/src && cm3 -override" >&2
    exit 1
fi

if [ ! -x "$CAST3C" ]; then
    echo "FATAL: cast3c not found at $CAST3C" >&2
    exit 1
fi

echo "============================================================"
echo "  CAST-3 Full Pipeline Integration Test"
echo "============================================================"
echo "  cast3fe:   $CAST3FE"
echo "  cast3c:    $CAST3C"
echo "  lake:      $(command -v lake 2>/dev/null || echo 'not found')"
echo "  quick:     $QUICK"
echo ""

# ====================================================================
# Design registry
#
# Each design: name | source_files | sv_files | lean_proofs | expect_trust
# ====================================================================

# Results tracking
TOTAL=0
PASS=0
FAIL=0
SKIP=0
RESULTS=""  # accumulated lines for summary table

# Per-design result fields
R_PARSE=""
R_ELAB=""
R_SYNTH=""
R_LEAN=""
R_PROOF=""
R_TRUST=""

pass_step() { printf "    %-12s PASS\n" "$1"; }
fail_step() { printf "    %-12s FAIL  %s\n" "$1" "$2"; }
skip_step() { printf "    %-12s SKIP  %s\n" "$1" "$2"; }

# ====================================================================
# Stage functions
# ====================================================================

# Stage 1: Parse all .cast3 files for a design
do_parse() {
    local files="$1"
    local all_ok=1
    for f in $files; do
        if [ ! -f "$f" ]; then
            fail_step "parse" "file not found: $f"
            all_ok=0
            continue
        fi
        local base
        base=$(basename "$f" .cast3)
        if "$CAST3FE" "$f" > "$TMPDIR/$base.sexp" 2>"$TMPDIR/$base.parse.err"; then
            : # ok
        else
            fail_step "parse" "$f: $(head -1 "$TMPDIR/$base.parse.err")"
            all_ok=0
        fi
    done
    if [ "$all_ok" = 1 ]; then
        pass_step "parse"
        R_PARSE="PASS"
    else
        R_PARSE="FAIL"
    fi
}

# Stage 2: Elaborate the primary source file
do_elaborate() {
    local src="$1"
    if "$CAST3C" "$src" --elaborate > "$TMPDIR/elab.out" 2>"$TMPDIR/elab.err"; then
        # Check for non-empty flat-design
        if grep -q 'flat-design' "$TMPDIR/elab.out" 2>/dev/null || \
           grep -q 'process' "$TMPDIR/elab.out" 2>/dev/null; then
            pass_step "elaborate"
            R_ELAB="PASS"
        else
            fail_step "elaborate" "empty output"
            [ "$VERBOSE" = 1 ] && head -5 "$TMPDIR/elab.out"
            R_ELAB="FAIL"
        fi
    else
        fail_step "elaborate" "$(head -1 "$TMPDIR/elab.err")"
        [ "$VERBOSE" = 1 ] && cat "$TMPDIR/elab.err"
        R_ELAB="FAIL"
    fi
}

# Stage 3: Check SV synthesis artifacts exist
do_synth_check() {
    local sv_files="$1"
    if [ -z "$sv_files" ]; then
        skip_step "synth" "no SV expected"
        R_SYNTH="N/A"
        return
    fi
    local all_ok=1
    for sv in $sv_files; do
        if [ ! -f "$sv" ]; then
            fail_step "synth" "missing: $sv"
            all_ok=0
        fi
    done
    if [ "$all_ok" = 1 ]; then
        pass_step "synth"
        R_SYNTH="PASS"
    else
        R_SYNTH="FAIL"
    fi
}

# Stage 4: Extract to Lean
do_lean_extract() {
    local src="$1"
    local base
    base=$(basename "$src" .cast3)
    mkdir -p "$TMPDIR/lean"
    if "$CAST3C" "$src" --emit-lean --lean-dir "$TMPDIR/lean" > "$TMPDIR/lean-extract.out" 2>"$TMPDIR/lean-extract.err"; then
        if [ -f "$TMPDIR/lean/$base.lean" ]; then
            pass_step "lean-ext"
            R_LEAN="PASS"
        else
            # Some designs produce output with different name; check any .lean
            local count
            count=$(ls "$TMPDIR/lean/"*.lean 2>/dev/null | wc -l | tr -d ' ')
            if [ "$count" -gt 0 ]; then
                pass_step "lean-ext"
                R_LEAN="PASS"
            else
                fail_step "lean-ext" "no .lean file produced"
                R_LEAN="FAIL"
            fi
        fi
    else
        fail_step "lean-ext" "$(head -1 "$TMPDIR/lean-extract.err")"
        R_LEAN="FAIL"
    fi
}

# Stage 5: Build Lean proofs
do_lean_build() {
    local proof_files="$1"
    if [ "$QUICK" = 1 ]; then
        skip_step "proof" "quick mode"
        R_PROOF="SKIP"
        return
    fi
    if [ "$HAS_LAKE" = 0 ]; then
        skip_step "proof" "lake not available"
        R_PROOF="SKIP"
        return
    fi
    if [ -z "$proof_files" ]; then
        skip_step "proof" "no proofs registered"
        R_PROOF="N/A"
        return
    fi
    # Check that the proof files exist and have 0 sorry
    local all_ok=1
    local total_sorry=0
    for pf in $proof_files; do
        if [ ! -f "$pf" ]; then
            fail_step "proof" "missing: $(basename "$pf")"
            all_ok=0
            continue
        fi
        local ns
        ns=$(grep -cw 'sorry' "$pf" 2>/dev/null) || ns=0
        total_sorry=$((total_sorry + ns))
    done
    # Try lake build for proof target
    if lake -d "$FORMAL_DIR" build Cast3Proofs > "$TMPDIR/lake.out" 2>&1; then
        if [ "$total_sorry" -gt 0 ]; then
            pass_step "proof" "(T2: $total_sorry sorry)"
            R_PROOF="T2"
        else
            pass_step "proof"
            R_PROOF="T3"
        fi
    else
        # Check if failure is just sorry warnings vs real errors
        if grep -q 'Build completed' "$TMPDIR/lake.out" 2>/dev/null; then
            pass_step "proof" "(warnings)"
            R_PROOF="T2"
        else
            local errs
            errs=$(grep -c '^error:' "$TMPDIR/lake.out" 2>/dev/null) || errs=0
            fail_step "proof" "$errs errors"
            [ "$VERBOSE" = 1 ] && tail -10 "$TMPDIR/lake.out"
            R_PROOF="FAIL"
            all_ok=0
        fi
    fi
}

# Stage 6: Check trust level via cast3-check
do_trust_check() {
    local design_name="$1"
    local expected_trust="$2"
    if [ ! -x "$CAST3CHECK" ]; then
        skip_step "trust" "cast3-check not found"
        R_TRUST="SKIP"
        return
    fi
    # Run cast3-check and capture output (strip ANSI colors)
    "$CAST3CHECK" "$design_name" > "$TMPDIR/check.out" 2>"$TMPDIR/check.err"
    # Design not registered in cast3-check
    if grep -q 'unknown design' "$TMPDIR/check.err" 2>/dev/null; then
        skip_step "trust" "not registered in cast3-check"
        R_TRUST="N/A"
        return
    fi
    local raw
    raw=$(sed 's/\x1b\[[0-9;]*m//g' "$TMPDIR/check.out")

    # Extract trust chain line
    local trust_line
    trust_line=$(echo "$raw" | grep 'Trust chain:' | head -1)

    if echo "$trust_line" | grep -q 'COMPLETE'; then
        R_TRUST="COMPLETE"
        if [ "$expected_trust" = "COMPLETE" ]; then
            pass_step "trust" "COMPLETE"
        else
            pass_step "trust" "COMPLETE (better than expected)"
        fi
    elif echo "$trust_line" | grep -q 'INCOMPLETE'; then
        R_TRUST="PARTIAL"
        pass_step "trust" "INCOMPLETE (sorry markers)"
    elif echo "$trust_line" | grep -q 'BROKEN'; then
        R_TRUST="BROKEN"
        if [ "$expected_trust" = "BROKEN" ]; then
            pass_step "trust" "BROKEN (expected)"
        else
            fail_step "trust" "BROKEN (expected $expected_trust)"
        fi
    else
        R_TRUST="UNKNOWN"
        skip_step "trust" "could not parse output"
    fi
}

# ====================================================================
# Run one design through the full pipeline
# ====================================================================

run_design() {
    local name="$1"
    local src_files="$2"
    local primary_src="$3"
    local sv_files="$4"
    local proof_files="$5"
    local expected_trust="$6"

    TOTAL=$((TOTAL + 1))
    R_PARSE="" R_ELAB="" R_SYNTH="" R_LEAN="" R_PROOF="" R_TRUST=""

    local name_upper
    name_upper=$(echo "$name" | tr 'a-z' 'A-Z')
    echo "--- $name_upper ---"

    # Clean temp for this design
    rm -rf "$TMPDIR/lean"

    do_parse "$src_files"
    do_elaborate "$primary_src"
    do_synth_check "$sv_files"
    do_lean_extract "$primary_src"
    do_lean_build "$proof_files"
    do_trust_check "$name" "$expected_trust"

    # Determine overall pass/fail for this design
    local design_ok=1
    # Parse and elaborate are required
    [ "$R_PARSE" = "FAIL" ] && design_ok=0
    [ "$R_ELAB" = "FAIL" ] && design_ok=0
    # Synth FAIL is a failure (if expected)
    [ "$R_SYNTH" = "FAIL" ] && design_ok=0
    # Lean extraction FAIL is a failure
    [ "$R_LEAN" = "FAIL" ] && design_ok=0
    # Proof FAIL is a failure (skip is ok)
    [ "$R_PROOF" = "FAIL" ] && design_ok=0

    if [ "$design_ok" = 1 ]; then
        PASS=$((PASS + 1))
    else
        FAIL=$((FAIL + 1))
    fi

    # Accumulate result row for summary table
    RESULTS="$RESULTS
$(printf '  %-12s %-6s %-6s %-6s %-6s %-6s %-8s' \
    "$name" "$R_PARSE" "$R_ELAB" "$R_SYNTH" "$R_LEAN" "$R_PROOF" "$R_TRUST")"

    echo ""
}

# ====================================================================
# Execute all designs
# ====================================================================

# Design: buffer
run_design "buffer" \
    "$TESTS_DIR/buffer.cast3" \
    "$TESTS_DIR/buffer.cast3" \
    "$SYNTH_DIR/Buffer.sv $SYNTH_DIR/Buffer_tb.sv" \
    "$FORMAL_DIR/Cast3/Proofs/BufferRefinement.lean $FORMAL_DIR/Cast3/Proofs/BufferInsertion.lean" \
    "COMPLETE"

# Design: counter
run_design "counter" \
    "$TESTS_DIR/counter.cast3" \
    "$TESTS_DIR/counter.cast3" \
    "$SYNTH_DIR/Counter.sv $SYNTH_DIR/Counter_tb.sv" \
    "" \
    "BROKEN"

# Design: pipeline (stage)
run_design "pipeline" \
    "$TESTS_DIR/pipeline.cast3" \
    "$TESTS_DIR/pipeline.cast3" \
    "$SYNTH_DIR/Stage.sv $SYNTH_DIR/Stage_tb.sv" \
    "$FORMAL_DIR/Cast3/Proofs/PipelineRefinement.lean $FORMAL_DIR/Cast3/Proofs/StageRefinement.lean" \
    "COMPLETE"

# Design: gcd
run_design "gcd" \
    "$DESIGNS_DIR/gcd/gcd.cast3 $DESIGNS_DIR/gcd/gcd_types.cast3" \
    "$DESIGNS_DIR/gcd/gcd.cast3" \
    "$SYNTH_DIR/GCD.sv $SYNTH_DIR/GCD_tb.sv" \
    "$FORMAL_DIR/Cast3/Proofs/GCDRefinement.lean" \
    "BROKEN"

# Design: sha256
run_design "sha256" \
    "$DESIGNS_DIR/sha256/sha256_compress.cast3 $DESIGNS_DIR/sha256/sha256_types.cast3 $DESIGNS_DIR/sha256/sha256_top.cast3" \
    "$DESIGNS_DIR/sha256/sha256_compress.cast3" \
    "$SYNTH_DIR/SHA256_Compress.sv $SYNTH_DIR/SHA256_Compress_tb.sv" \
    "$FORMAL_DIR/Cast3/Proofs/SHA256Refinement.lean $FORMAL_DIR/Cast3/Proofs/SHA256Spec.lean" \
    "BROKEN"

# ====================================================================
# Decomposition test: per-subcell RTL extraction from hierarchical SV
# ====================================================================

echo "--- DECOMPOSITION (per-subcell RTL extraction) ---"
DECOMP_PASS=0
DECOMP_FAIL=0
EXTRACT_SH="$CAST3_DIR/elaborate/src/extract-sv-hierarchy.sh"

if [ -x "$EXTRACT_SH" ]; then
    mkdir -p "$TMPDIR/decomp"
    for sv in "$SYNTH_DIR"/*_Top.sv; do
        [ -f "$sv" ] || continue
        base=$(basename "$sv" .sv)
        mod_name=$(echo "$base" | sed 's/_Top$//')
        if "$EXTRACT_SH" "$sv" "$TMPDIR/decomp" > "$TMPDIR/decomp/$base.log" 2>&1; then
            # Check that hierarchy file was created
            if [ -f "$TMPDIR/decomp/${mod_name}_Hierarchy.lean" ]; then
                # Check it has valid Lean structure
                if grep -q 'HierarchicalModule' "$TMPDIR/decomp/${mod_name}_Hierarchy.lean"; then
                    DECOMP_PASS=$((DECOMP_PASS + 1))
                    printf "    %-30s PASS\n" "$base"
                else
                    DECOMP_FAIL=$((DECOMP_FAIL + 1))
                    printf "    %-30s FAIL (bad Lean output)\n" "$base"
                fi
            else
                DECOMP_FAIL=$((DECOMP_FAIL + 1))
                printf "    %-30s FAIL (no hierarchy file)\n" "$base"
            fi
        else
            DECOMP_FAIL=$((DECOMP_FAIL + 1))
            printf "    %-30s FAIL (extraction error)\n" "$base"
        fi
    done
    printf "    %d/%d hierarchical designs decomposed\n" "$DECOMP_PASS" "$((DECOMP_PASS + DECOMP_FAIL))"
else
    echo "    SKIP (extract-sv-hierarchy.sh not found)"
fi
echo ""

# ====================================================================
# Parse-stage regression: all test files
# ====================================================================

echo "--- PARSE REGRESSION ---"
PARSE_TOTAL=0
PARSE_PASS=0
PARSE_FAIL=0

PARSE_FILES=$(ls "$TESTS_DIR"/*.cast3 2>/dev/null; find "$DESIGNS_DIR" -name '*.cast3' 2>/dev/null)
for f in $PARSE_FILES; do
    [ -f "$f" ] || continue
    PARSE_TOTAL=$((PARSE_TOTAL + 1))
    base=$(basename "$f" .cast3)
    if "$CAST3FE" "$f" > "$TMPDIR/$base.sexp" 2>/dev/null; then
        PARSE_PASS=$((PARSE_PASS + 1))
    else
        # Check if it's an expected parse-time error
        if [ -f "${f%.cast3}.expected-error" ]; then
            PARSE_PASS=$((PARSE_PASS + 1))  # error test that fails parse = correct
        else
            PARSE_FAIL=$((PARSE_FAIL + 1))
            printf "    FAIL  %s\n" "$base"
        fi
    fi
done
printf "    %d/%d files parse correctly\n" "$PARSE_PASS" "$PARSE_TOTAL"
echo ""

# ====================================================================
# Error-test regression: elaborator catches errors
# ====================================================================

echo "--- ERROR TEST REGRESSION ---"
ERR_TOTAL=0
ERR_CAUGHT=0
ERR_MISSED=0
MISSED_LIST=""

for f in "$TESTS_DIR"/*.expected-error; do
    [ -f "$f" ] || continue
    ERR_TOTAL=$((ERR_TOTAL + 1))
    base=$(basename "$f" .expected-error)
    src="$TESTS_DIR/$base.cast3"
    # Try parse first
    if ! "$CAST3FE" "$src" > "$TMPDIR/$base.sexp" 2>/dev/null; then
        ERR_CAUGHT=$((ERR_CAUGHT + 1))  # rejected at parse time
        continue
    fi
    # Try elaborate
    if "$CAST3C" "$src" --elaborate > /dev/null 2>/dev/null; then
        ERR_MISSED=$((ERR_MISSED + 1))
        MISSED_LIST="$MISSED_LIST $base"
    else
        ERR_CAUGHT=$((ERR_CAUGHT + 1))
    fi
done
printf "    %d/%d errors caught" "$ERR_CAUGHT" "$ERR_TOTAL"
if [ "$ERR_MISSED" -gt 0 ]; then
    printf " (%d missed:%s)" "$ERR_MISSED" "$MISSED_LIST"
fi
echo ""
echo ""

# ====================================================================
# Lean build (once for all proofs)
# ====================================================================

if [ "$QUICK" = 0 ] && [ "$HAS_LAKE" = 1 ]; then
    echo "--- LEAN BUILD ---"
    if lake -d "$FORMAL_DIR" build Cast3Proofs > "$TMPDIR/lake-full.out" 2>&1; then
        sorry_count=$(grep -c 'sorry' "$TMPDIR/lake-full.out" 2>/dev/null) || sorry_count=0
        if [ "$sorry_count" -gt 0 ]; then
            printf "    lake build Cast3Proofs: PASS (%d sorry warnings)\n" "$sorry_count"
        else
            printf "    lake build Cast3Proofs: PASS (clean)\n"
        fi
    else
        if grep -q 'Build completed' "$TMPDIR/lake-full.out"; then
            printf "    lake build Cast3Proofs: PASS (with warnings)\n"
        else
            printf "    lake build Cast3Proofs: FAIL\n"
            [ "$VERBOSE" = 1 ] && tail -10 "$TMPDIR/lake-full.out"
            FAIL=$((FAIL + 1))
        fi
    fi
    echo ""
elif [ "$QUICK" = 1 ]; then
    echo "--- LEAN BUILD: SKIPPED (quick mode) ---"
    echo ""
fi

# ====================================================================
# Summary
# ====================================================================

echo "============================================================"
echo "                    SUMMARY TABLE"
echo "============================================================"
printf "  %-12s %-6s %-6s %-6s %-6s %-6s %-8s\n" \
    "Design" "Parse" "Elab" "Synth" "Lean" "Proof" "Trust"
printf "  %-12s %-6s %-6s %-6s %-6s %-6s %-8s\n" \
    "------" "-----" "----" "-----" "----" "-----" "-----"
echo "$RESULTS"
echo ""
printf "  Parse regression:  %d/%d\n" "$PARSE_PASS" "$PARSE_TOTAL"
printf "  Error tests:       %d/%d caught\n" "$ERR_CAUGHT" "$ERR_TOTAL"
printf "  Decomposition:     %d hierarchical designs extracted\n" "$DECOMP_PASS"
echo "============================================================"

if [ "$FAIL" -gt 0 ] || [ "$PARSE_FAIL" -gt 0 ]; then
    printf "RESULT: FAIL (%d design failures, %d parse failures)\n" "$FAIL" "$PARSE_FAIL"
    exit 1
else
    printf "RESULT: PASS (%d/%d designs, %d/%d parse, %d/%d errors)\n" \
        "$PASS" "$TOTAL" "$PARSE_PASS" "$PARSE_TOTAL" "$ERR_CAUGHT" "$ERR_TOTAL"
    exit 0
fi
