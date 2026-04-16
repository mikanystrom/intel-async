#!/bin/sh
# run-coverage.sh — Run each feature test through parse + cast3c pipeline.
#
# Per feature:
#   parse  — cast3fe .cast3 -> .sexp
#   compile — cast3c .sexp  -> M3 files
#   PASS if both succeed, FAIL otherwise (with stage label).
#
# Usage:
#   cd cast3/cast3c/tests/coverage && bash run-coverage.sh
#
# Does NOT build/run M3. Each test generates its own build infrastructure,
# which is beyond the scope of a coverage sweep.

set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CAST3C_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"
M3UTILS="$(cd "$CAST3C_DIR/../.." && pwd)"
CAST3FE="$M3UTILS/cast3/parse/ARM64_DARWIN/cast3fe"
CAST3C="$CAST3C_DIR/ARM64_DARWIN/cast3c"

pass=0
fail=0
parse_fail=0
compile_fail=0
results=""

for f in "$SCRIPT_DIR"/f*.cast3; do
    base=$(basename "$f" .cast3)
    sexp="$SCRIPT_DIR/${base}.sexp"

    # Phase 1: parse
    if ! "$CAST3FE" "$f" > "$sexp" 2> "$SCRIPT_DIR/${base}.parse.err"; then
        printf "FAIL  %-30s  stage=parse\n" "$base"
        parse_fail=$((parse_fail + 1))
        fail=$((fail + 1))
        results="$results\n$base FAIL parse"
        continue
    fi

    # Phase 2: compile through cast3c
    cd "$CAST3C_DIR"
    rm -rf build/src
    mkdir -p build/src
    if ! M3UTILS="$M3UTILS" NOM3READLINE=1 "$CAST3C" -e \
         "(load \"src/setup.scm\") (cast3c-compile-file! \"tests/coverage/${base}.sexp\") (exit 0)" \
         > "$SCRIPT_DIR/${base}.compile.log" 2>&1; then
        printf "FAIL  %-30s  stage=compile\n" "$base"
        compile_fail=$((compile_fail + 1))
        fail=$((fail + 1))
        results="$results\n$base FAIL compile"
        continue
    fi

    # Check that M3 files were produced
    m3_count=$(find build/src -name '*.m3' 2>/dev/null | wc -l | tr -d ' ')
    if [ "$m3_count" -eq 0 ]; then
        printf "FAIL  %-30s  stage=no-m3\n" "$base"
        compile_fail=$((compile_fail + 1))
        fail=$((fail + 1))
        results="$results\n$base FAIL no-m3"
        continue
    fi

    printf "PASS  %-30s  m3=%d\n" "$base" "$m3_count"
    pass=$((pass + 1))
    results="$results\n$base PASS"
done

echo ""
echo "=== Summary ==="
echo "PASS:        $pass"
echo "FAIL:        $fail  (parse=$parse_fail  compile=$compile_fail)"
echo "Total:       $((pass + fail))"
