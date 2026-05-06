#!/bin/sh
# run-parser-tests.sh — Category P: Parser positive + error-rejection tests
#
# Runs cast3fe on all .cast3 files in cast3/tests/, compares output
# against .expected.sexp files.  Files with .expected-error are
# error-rejection tests (tool should reject).
#
# Output: one STATUS line per test to stdout:
#   STATUS P TEST-NAME DURATION-MS MESSAGE

set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CAST3_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
M3UTILS="${M3UTILS:-$(cd "$CAST3_ROOT/.." && pwd)}"
TARGET="${TARGET:-ARM64_DARWIN}"
CAST3FE="${CAST3_ROOT}/parse/${TARGET}/cast3fe"
TIMEOUT_CMD="${TIMEOUT_CMD:-gtimeout}"
TIMEOUT_SEC=5

if [ ! -x "$CAST3FE" ]; then
    echo "ERROR P parser-binary 0 cast3fe not found at $CAST3FE"
    exit 1
fi

TEST_DIR="$CAST3_ROOT/tests"

# Positive parse tests: .cast3 files with matching .expected.sexp
for f in "$TEST_DIR"/*.cast3; do
    [ -f "$f" ] || continue
    name=$(basename "$f" .cast3)
    expected="$TEST_DIR/${name}.expected.sexp"

    start_ms=$(perl -MTime::HiRes=time -e 'printf "%d", time()*1000' 2>/dev/null || echo 0)

    if [ -f "$expected" ]; then
        # Positive test: parse and compare
        actual=$($TIMEOUT_CMD $TIMEOUT_SEC "$CAST3FE" "$f" 2>/dev/null)
        rc=$?
        end_ms=$(perl -MTime::HiRes=time -e 'printf "%d", time()*1000' 2>/dev/null || echo 0)
        dur=$((end_ms - start_ms))

        if [ $rc -eq 124 ]; then
            echo "ERROR P $name $dur timeout"
        elif [ $rc -ne 0 ]; then
            echo "FAIL P $name $dur parse-error"
        else
            exp=$(cat "$expected")
            if [ "$actual" = "$exp" ]; then
                echo "PASS P $name $dur ok"
            else
                echo "FAIL P $name $dur output-mismatch"
            fi
        fi
    fi
done

# Error-rejection tests: files in expected-error/ directory
if [ -d "$TEST_DIR/expected-error" ]; then
    for f in "$TEST_DIR/expected-error"/*.cast3; do
        [ -f "$f" ] || continue
        name=$(basename "$f" .cast3)
        errfile="${f%.cast3}.expected-error"
        [ -f "$errfile" ] || errfile=""

        start_ms=$(perl -MTime::HiRes=time -e 'printf "%d", time()*1000' 2>/dev/null || echo 0)
        $TIMEOUT_CMD $TIMEOUT_SEC "$CAST3FE" "$f" >/dev/null 2>&1
        rc=$?
        end_ms=$(perl -MTime::HiRes=time -e 'printf "%d", time()*1000' 2>/dev/null || echo 0)
        dur=$((end_ms - start_ms))

        if [ $rc -eq 124 ]; then
            echo "ERROR P err-$name $dur timeout"
        elif [ $rc -ne 0 ]; then
            echo "EXPECTED-FAIL P err-$name $dur correctly-rejected"
        else
            echo "FAIL P err-$name $dur unexpected-pass"
        fi
    done
fi
