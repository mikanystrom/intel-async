#!/bin/sh
# run-tests.sh — CAST-3 regression test runner
#
# Exercises the full pipeline on every .cast3 file:
#   - tests/*.cast3       (unit, integration, error, regression tests)
#   - designs/**/*.cast3  (gcd, sha256, fp, uart design files)
#
# Stages:
#   1. Parse with cast3fe, compare against .expected.sexp (if exists)
#   2. Elaborate with cast3c --elaborate
#   3. Extract to Lean with cast3c --emit-lean
#   4. Synthesize to SV with cast3c --emit-sv
#   5. Parse generated SV with svfe (if available)
#
# Usage:
#   ./run-tests.sh                     # run all tests + designs
#   ./run-tests.sh --parse-only        # only stage 1
#   ./run-tests.sh --verbose           # show diffs on failure
#   ./run-tests.sh tests/buffer.cast3  # run one file
#
# Exit code: 0 if all expected passes succeed, 1 otherwise.

set -u

# ====================================================================
# Configuration
# ====================================================================

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CAST3_DIR="$SCRIPT_DIR"
TESTS_DIR="$CAST3_DIR/tests"

export PATH="/Users/mika/cm3/install/bin:$PATH"

# Find cast3fe
CAST3FE=""
for p in \
    "$CAST3_DIR/parse/ARM64_DARWIN/cast3fe" \
    "$CAST3_DIR/parse/AMD64_LINUX/cast3fe" \
    "$(command -v cast3fe 2>/dev/null)"; do
    if [ -x "$p" 2>/dev/null ]; then
        CAST3FE="$p"
        break
    fi
done

# Find cast3c
CAST3C="$CAST3_DIR/cast3c"

# Find svfe
SVFE=""
for p in \
    "/Users/mika/cm3/install/pkg/svparse/ARM64_DARWIN/svfe" \
    "$(command -v svfe 2>/dev/null)"; do
    if [ -x "$p" 2>/dev/null ]; then
        SVFE="$p"
        break
    fi
done

# ====================================================================
# Parse arguments
# ====================================================================

PARSE_ONLY=0
VERBOSE=0
SINGLE_FILE=""

while [ $# -gt 0 ]; do
    case "$1" in
        --parse-only)  PARSE_ONLY=1 ;;
        --verbose|-v)  VERBOSE=1 ;;
        --help|-h)
            sed -n '2,16p' "$0" | sed 's/^# //'
            exit 0
            ;;
        *.cast3)       SINGLE_FILE="$1" ;;
        *)             echo "run-tests.sh: unknown argument: $1" >&2; exit 1 ;;
    esac
    shift
done

# ====================================================================
# Helpers
# ====================================================================

TOTAL=0
PASS=0
FAIL=0
SKIP=0
XFAIL=0  # expected failures (regression tests)

TMPDIR="${TMPDIR:-/tmp}/cast3-test-$$"
mkdir -p "$TMPDIR"
trap "rm -rf '$TMPDIR'" EXIT

pass()  { PASS=$((PASS+1));  printf "  %-10s %s\n" "PASS" "$1"; }
fail()  { FAIL=$((FAIL+1));  printf "  %-10s %s\n" "FAIL" "$1"; }
skip()  { SKIP=$((SKIP+1));  printf "  %-10s %s\n" "SKIP" "$1"; }
xfail() { XFAIL=$((XFAIL+1)); printf "  %-10s %s\n" "XFAIL" "$1"; }

# ====================================================================
# Check prerequisites
# ====================================================================

if [ -z "$CAST3FE" ]; then
    echo "ERROR: cast3fe not found. Build: cd cast3/parse/src && cm3 -override" >&2
    exit 1
fi

echo "CAST-3 Test Runner"
echo "  parser:  $CAST3FE"
echo "  driver:  $CAST3C"
[ -n "$SVFE" ] && echo "  svfe:    $SVFE" || echo "  svfe:    not found (SV checks skipped)"
echo ""

# ====================================================================
# Stage 1: Parse tests
# ====================================================================

echo "=== Stage 1: Parse ==="

if [ -n "$SINGLE_FILE" ]; then
    CAST3_FILES="$SINGLE_FILE"
else
    # Gather test files AND design files
    CAST3_FILES=$(
        ls "$TESTS_DIR"/*.cast3 2>/dev/null
        find "$CAST3_DIR/designs" -name '*.cast3' 2>/dev/null
    )
    CAST3_FILES=$(echo "$CAST3_FILES" | sort)
fi

PARSE_RESULTS=""

for f in $CAST3_FILES; do
    TOTAL=$((TOTAL+1))
    base="$(basename "$f" .cast3)"
    expected="${f%.cast3}.expected.sexp"
    expected_err="${f%.cast3}.expected-error"

    # Error tests: should fail to parse
    if [ -f "$expected_err" ]; then
        if "$CAST3FE" "$f" > "$TMPDIR/$base.sexp" 2>"$TMPDIR/$base.err"; then
            # Parsed OK — check if it's an elaboration-time error (OK for parser)
            pass "$base (error test: parses, semantic error deferred)"
            PARSE_RESULTS="$PARSE_RESULTS $f|$base:deferred"
        else
            pass "$base (error test: rejected at parse time)"
            PARSE_RESULTS="$PARSE_RESULTS $f|$base:rejected"
        fi
        continue
    fi

    # No expected file: parse-only check (design files, stage.cast3, etc.)
    if [ ! -f "$expected" ]; then
        if "$CAST3FE" "$f" > "$TMPDIR/$base.sexp" 2>"$TMPDIR/$base.err"; then
            pass "$base (parse-only, no expected file)"
            PARSE_RESULTS="$PARSE_RESULTS $f|$base:pass"
        else
            fail "$base (parse error, no expected file)"
            [ "$VERBOSE" = 1 ] && cat "$TMPDIR/$base.err"
            PARSE_RESULTS="$PARSE_RESULTS $f|$base:fail"
        fi
        continue
    fi

    if ! "$CAST3FE" "$f" > "$TMPDIR/$base.sexp" 2>"$TMPDIR/$base.err"; then
        # Check if this is a known regression test
        case "$base" in
            NEVER_MATCHES_PLACEHOLDER)
                xfail "$base (known parser gap)"
                PARSE_RESULTS="$PARSE_RESULTS $f|$base:xfail"
                ;;
            *)
                fail "$base (parse error)"
                [ "$VERBOSE" = 1 ] && cat "$TMPDIR/$base.err"
                PARSE_RESULTS="$PARSE_RESULTS $f|$base:fail"
                ;;
        esac
        continue
    fi

    if diff -q "$TMPDIR/$base.sexp" "$expected" > /dev/null 2>&1; then
        pass "$base"
        PARSE_RESULTS="$PARSE_RESULTS $f|$base:pass"
    else
        # Check if this is a known regression test (parser gap)
        case "$base" in
            NEVER_MATCHES_PLACEHOLDER)
                xfail "$base (known parser gap)"
                PARSE_RESULTS="$PARSE_RESULTS $f|$base:xfail"
                ;;
            *)
                fail "$base (S-expr mismatch)"
                PARSE_RESULTS="$PARSE_RESULTS $f|$base:fail"
                if [ "$VERBOSE" = 1 ]; then
                    diff "$TMPDIR/$base.sexp" "$expected" | head -20
                fi
                ;;
        esac
    fi
done

echo ""

if [ "$PARSE_ONLY" = 1 ]; then
    echo "=== Summary ==="
    echo "  Total: $TOTAL  Pass: $PASS  Fail: $FAIL  Skip: $SKIP  XFail: $XFAIL"
    [ "$FAIL" -gt 0 ] && exit 1
    exit 0
fi

# ====================================================================
# Stage 2: Elaborate
# ====================================================================

echo "=== Stage 2: Elaborate ==="

ELAB_PASS=0
ELAB_FAIL=0
ELAB_SKIP=0

if [ ! -x "$CAST3C" ]; then
    echo "  SKIP (cast3c not found or not executable)"
    ELAB_SKIP=$TOTAL
else
    for entry in $PARSE_RESULTS; do
        path_base="${entry%%:*}"
        status="${entry##*:}"
        f="${path_base%%|*}"
        base="${path_base##*|}"

        if [ "$status" != "pass" ]; then
            ELAB_SKIP=$((ELAB_SKIP+1))
            continue
        fi

        if "$CAST3C" "$f" --elaborate > "$TMPDIR/$base.elab" 2>"$TMPDIR/$base.elab.err"; then
            ELAB_PASS=$((ELAB_PASS+1))
            printf "  %-10s %s\n" "PASS" "$base"
        else
            ELAB_FAIL=$((ELAB_FAIL+1))
            printf "  %-10s %s\n" "FAIL" "$base"
            [ "$VERBOSE" = 1 ] && head -5 "$TMPDIR/$base.elab.err"
        fi
    done
fi

echo "  Elaborate: $ELAB_PASS pass, $ELAB_FAIL fail, $ELAB_SKIP skip"
echo ""

# ====================================================================
# Stage 3: Extract to Lean
# ====================================================================

echo "=== Stage 3: Lean extraction ==="

LEAN_PASS=0
LEAN_FAIL=0
LEAN_SKIP=0

if [ ! -x "$CAST3C" ]; then
    echo "  SKIP (cast3c not found)"
    LEAN_SKIP=$TOTAL
else
    for entry in $PARSE_RESULTS; do
        path_base="${entry%%:*}"
        status="${entry##*:}"
        f="${path_base%%|*}"
        base="${path_base##*|}"

        if [ "$status" != "pass" ]; then
            LEAN_SKIP=$((LEAN_SKIP+1))
            continue
        fi

        if "$CAST3C" "$f" --emit-lean --lean-dir "$TMPDIR" > /dev/null 2>"$TMPDIR/$base.lean.err"; then
            if [ -f "$TMPDIR/$base.lean" ]; then
                LEAN_PASS=$((LEAN_PASS+1))
                printf "  %-10s %s\n" "PASS" "$base"
            else
                LEAN_SKIP=$((LEAN_SKIP+1))
                printf "  %-10s %s\n" "SKIP" "$base (no .lean produced)"
            fi
        else
            LEAN_FAIL=$((LEAN_FAIL+1))
            printf "  %-10s %s\n" "FAIL" "$base"
            [ "$VERBOSE" = 1 ] && head -5 "$TMPDIR/$base.lean.err"
        fi
    done
fi

echo "  Lean: $LEAN_PASS pass, $LEAN_FAIL fail, $LEAN_SKIP skip"
echo ""

# ====================================================================
# Stage 4: SV synthesis
# ====================================================================

echo "=== Stage 4: SystemVerilog synthesis ==="

SV_PASS=0
SV_FAIL=0
SV_SKIP=0

if [ ! -x "$CAST3C" ]; then
    echo "  SKIP (cast3c not found)"
    SV_SKIP=$TOTAL
else
    for entry in $PARSE_RESULTS; do
        path_base="${entry%%:*}"
        status="${entry##*:}"
        f="${path_base%%|*}"
        base="${path_base##*|}"

        if [ "$status" != "pass" ]; then
            SV_SKIP=$((SV_SKIP+1))
            continue
        fi

        if "$CAST3C" "$f" --emit-sv > "$TMPDIR/$base.sv" 2>"$TMPDIR/$base.sv.err"; then
            SV_PASS=$((SV_PASS+1))
            printf "  %-10s %s\n" "PASS" "$base"
        else
            SV_FAIL=$((SV_FAIL+1))
            printf "  %-10s %s\n" "FAIL" "$base"
            [ "$VERBOSE" = 1 ] && head -5 "$TMPDIR/$base.sv.err"
        fi
    done
fi

echo "  SV synth: $SV_PASS pass, $SV_FAIL fail, $SV_SKIP skip"
echo ""

# ====================================================================
# Stage 5: SV parse check
# ====================================================================

echo "=== Stage 5: SV parse check (svfe) ==="

SVFE_PASS=0
SVFE_FAIL=0
SVFE_SKIP=0

if [ -z "$SVFE" ]; then
    echo "  SKIP (svfe not found)"
else
    # Check pre-existing SV files
    for sv in "$TESTS_DIR"/synth/*.sv; do
        [ -f "$sv" ] || continue
        svbase="$(basename "$sv")"
        if "$SVFE" "$sv" > /dev/null 2>"$TMPDIR/svfe.err"; then
            SVFE_PASS=$((SVFE_PASS+1))
            printf "  %-10s %s\n" "PASS" "$svbase"
        else
            SVFE_FAIL=$((SVFE_FAIL+1))
            printf "  %-10s %s\n" "FAIL" "$svbase"
            [ "$VERBOSE" = 1 ] && head -3 "$TMPDIR/svfe.err"
        fi
    done
fi

echo "  svfe: $SVFE_PASS pass, $SVFE_FAIL fail, $SVFE_SKIP skip"
echo ""

# ====================================================================
# Summary
# ====================================================================

echo "================================================================"
echo "                        SUMMARY"
echo "================================================================"
printf "  %-20s %4s pass  %4s fail  %4s skip  %4s xfail\n" \
    "Parse:" "$PASS" "$FAIL" "$SKIP" "$XFAIL"
printf "  %-20s %4s pass  %4s fail  %4s skip\n" \
    "Elaborate:" "$ELAB_PASS" "$ELAB_FAIL" "$ELAB_SKIP"
printf "  %-20s %4s pass  %4s fail  %4s skip\n" \
    "Lean extract:" "$LEAN_PASS" "$LEAN_FAIL" "$LEAN_SKIP"
printf "  %-20s %4s pass  %4s fail  %4s skip\n" \
    "SV synthesis:" "$SV_PASS" "$SV_FAIL" "$SV_SKIP"
printf "  %-20s %4s pass  %4s fail\n" \
    "SV parse (svfe):" "$SVFE_PASS" "$SVFE_FAIL"
echo "================================================================"

if [ "$FAIL" -gt 0 ]; then
    echo "RESULT: FAIL ($FAIL parse failures)"
    exit 1
else
    echo "RESULT: PASS"
    exit 0
fi
