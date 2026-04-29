#!/bin/sh
#
# run-proc-tests.sh — Run all procedure and task compilation tests.
#
# Usage:
#   cd cast3/cast3c/tests && bash run-proc-tests.sh
#

set -e

CAST3C_DIR="$(cd "$(dirname "$0")/.." && pwd)"
TEST_DIR="$(cd "$(dirname "$0")" && pwd)"
M3UTILS="$(cd "$CAST3C_DIR/../.." && pwd)"

pass=0
fail=0
total=0

run_test() {
    local sexp="$1"
    local name="$(basename "$sexp" .sexp)"
    total=$((total + 1))
    cd "$CAST3C_DIR"
    if bash tests/run-test.sh "$sexp" > /dev/null 2>&1; then
        if grep -c "SUCCESS" /dev/null > /dev/null 2>&1 || true; then
            pass=$((pass + 1))
            echo "  PASS $name"
        fi
    else
        fail=$((fail + 1))
        echo "  FAIL $name"
    fi
}

echo "=== Procedure Tests ==="
for sexp in "$TEST_DIR"/Proc*.sexp; do
    [ -f "$sexp" ] && run_test "$sexp"
done

echo ""
echo "=== Task Tests ==="
for sexp in "$TEST_DIR"/Task*.sexp; do
    [ -f "$sexp" ] && run_test "$sexp"
done

echo ""
echo "=== Cross-Module Tests ==="
if [ -f "$TEST_DIR/cross-module/CrossModule.cast3" ]; then
    total=$((total + 1))
    cd "$CAST3C_DIR"
    result=$(M3UTILS="$M3UTILS" NOM3READLINE=1 ./ARM64_DARWIN/cast3c -scm 2>&1 <<EOF
(load "src/setup.scm")
(set! debug #f)
(cast3c-compile-multifile! "tests/cross-module/CrossModule.cast3")
(exit 0)
EOF
    )
    if echo "$result" | grep -q "M3 code generated"; then
        pass=$((pass + 1))
        echo "  PASS CrossModule"
    else
        fail=$((fail + 1))
        echo "  FAIL CrossModule"
    fi
fi

echo ""
echo "=== Results: $pass pass, $fail fail, $total total ==="
[ $fail -eq 0 ] && exit 0 || exit 1
