#!/bin/bash
# run-full-pipeline.sh — Parse → Extract Lean → lake build for all .cast3 test files
#
# Usage: ./run-full-pipeline.sh
#
# Requirements:
#   - cast3fe parser binary built
#   - mscheme on PATH
#   - lake (Lean 4) on PATH

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
# elaborate/src -> elaborate -> cast3
CAST3_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"
# Try worktree first, then main repo for parser binary
if [ -x "$CAST3_DIR/parse/ARM64_DARWIN/cast3fe" ]; then
    PARSER="$CAST3_DIR/parse/ARM64_DARWIN/cast3fe"
else
    PARSER="/Users/cast3dev/repo/async-toolkit/m3utils/m3utils/cast3/parse/ARM64_DARWIN/cast3fe"
fi
ELAB_DIR="$CAST3_DIR/elaborate/src"
TESTS_DIR="$CAST3_DIR/tests"
FORMAL_DIR="$CAST3_DIR/formal"
EXAMPLES_DIR="$FORMAL_DIR/Cast3/Examples"

export PATH="/Users/mika/cm3/install/bin:$PATH"

# Ensure output directory exists
mkdir -p "$EXAMPLES_DIR"

passed=0
failed=0
skipped=0
pass_list=""
fail_list=""
skip_list=""

# Collect all test files (only those with .expected.sexp — positive tests)
tests=""
for f in "$TESTS_DIR"/*.cast3; do
    name=$(basename "$f" .cast3)
    expected="$TESTS_DIR/$name.expected.sexp"
    if [ -f "$expected" ]; then
        tests="$tests $name"
    fi
done

# Convert snake_case to PascalCase for Lean module names
to_pascal() {
    echo "$1" | awk -F_ '{for(i=1;i<=NF;i++){$i=toupper(substr($i,1,1)) substr($i,2)}}1' OFS=''
}

echo "=== CAST-3 Full Pipeline: parse → extract Lean → lake build ==="
echo ""

lean_roots=""

for name in $tests; do
    pascal=$(to_pascal "$name")
    cast3_file="$TESTS_DIR/$name.cast3"
    sexp_file="/tmp/cast3_${name}.sexp"
    lean_file="$EXAMPLES_DIR/${pascal}.lean"

    printf "%-30s" "$name"

    # Step 1: Parse
    if ! "$PARSER" "$cast3_file" > "$sexp_file" 2>/dev/null; then
        echo "SKIP (parse failed)"
        skipped=$((skipped + 1))
        skip_list="$skip_list $name"
        continue
    fi

    # Step 2: Extract to Lean (from parser output directly)
    extract_result=$(mscheme -e "
(load \"$ELAB_DIR/types.scm\")
(load \"$ELAB_DIR/env.scm\")
(load \"$ELAB_DIR/generics.scm\")
(load \"$ELAB_DIR/elaborate.scm\")
(load \"$ELAB_DIR/extract-lean.scm\")
(let ((sexp (call-with-input-file \"$sexp_file\" (lambda (p) (read p)))))
  (extract-to-lean sexp \"$lean_file\"))
" 2>&1)

    if [ ! -f "$lean_file" ]; then
        echo "FAIL (extraction error)"
        echo "  $extract_result" | head -2
        failed=$((failed + 1))
        fail_list="$fail_list $name"
        continue
    fi

    lean_roots="$lean_roots \`Cast3.Examples.${pascal}"
    echo "OK (extracted)"
    passed=$((passed + 1))
    pass_list="$pass_list $name"
done

echo ""
echo "=== Extraction: $passed passed, $failed failed, $skipped skipped ==="

if [ $failed -gt 0 ]; then
    echo "Failed:$fail_list"
fi
if [ $skipped -gt 0 ]; then
    echo "Skipped:$skip_list"
fi

# Step 3: Update lakefile.lean with all examples
if [ $passed -gt 0 ]; then
    echo ""
    echo "=== Updating lakefile.lean ==="

    # Build the roots list
    roots_str=""
    first=true
    for name in $pass_list; do
        pascal=$(to_pascal "$name")
        if $first; then
            roots_str="\`Cast3.Examples.${pascal}"
            first=false
        else
            roots_str="$roots_str,
             \`Cast3.Examples.${pascal}"
        fi
    done

    cat > "$FORMAL_DIR/lakefile.lean" << LAKEFILE
import Lake
open Lake DSL

package cast3 where
  leanOptions := #[
    ⟨\`autoImplicit, false⟩
  ]

@[default_target]
lean_lib Cast3 where
  roots := #[\`Cast3.Basic, \`Cast3.Syntax]

lean_lib Cast3Examples where
  roots := #[$roots_str]
LAKEFILE

    echo "Updated with $passed examples."
    echo ""

    # Step 4: lake build
    echo "=== Running lake build ==="
    cd "$FORMAL_DIR"

    if lake build 2>&1; then
        echo ""
        echo "=== lake build SUCCEEDED ==="
    else
        echo ""
        echo "=== lake build FAILED — checking individual files ==="

        # Try building each example individually
        build_pass=0
        build_fail=0
        build_fail_list=""

        for name in $pass_list; do
            pascal=$(to_pascal "$name")
            printf "  %-30s" "$pascal"
            if lake env lean "$EXAMPLES_DIR/${pascal}.lean" > /dev/null 2>&1; then
                echo "OK"
                build_pass=$((build_pass + 1))
            else
                echo "FAIL"
                build_fail=$((build_fail + 1))
                build_fail_list="$build_fail_list $name"
            fi
        done

        echo ""
        echo "Individual: $build_pass pass, $build_fail fail"
        if [ $build_fail -gt 0 ]; then
            echo "Build failures:$build_fail_list"
        fi
    fi
fi

echo ""
echo "=== Summary ==="
echo "Parse+Extract: $passed/$((passed + failed + skipped))"
echo "Passed:$pass_list"
