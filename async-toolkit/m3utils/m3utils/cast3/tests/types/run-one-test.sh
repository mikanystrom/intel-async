#!/bin/sh
# Run a single type test. Called by run-type-tests.sh in parallel.
# Usage: run-one-test.sh <test-dir>
set -u

dir="$1"
name=$(basename "$dir")
expected="$dir/expected"
result_file="$dir/.result"
M3UTILS="${M3UTILS:?}"
TARGET="${TARGET:-ARM64_DARWIN}"
CAST3C="$M3UTILS/cast3/cast3c/$TARGET/cast3c"
CM3="${CM3_BIN:-/Users/mika/cm3/install/bin/cm3}"

if [ ! -f "$expected" ]; then
    echo "SKIP $name" > "$result_file"
    exit 0
fi

expect_abort=false
if grep -q "^ABORT$" "$expected"; then
    expect_abort=true
fi

expect_compile_error=false
if grep -q "^COMPILE-ERROR$" "$expected"; then
    expect_compile_error=true
fi

# Build
cd "$dir/src"
build_out=$(env M3UTILS="$M3UTILS" \
    PATH="$(dirname "$CAST3C"):$(dirname "$CM3"):${PATH}" \
    "$CM3" -override 2>&1)
build_rc=$?

if [ $build_rc -ne 0 ]; then
    if $expect_compile_error; then
        echo "PASS $name" > "$result_file"
    else
        echo "FAIL $name build-error" > "$result_file"
    fi
    exit 0
fi

# Build succeeded but we expected a compile error
if $expect_compile_error; then
    echo "FAIL $name should-not-compile" > "$result_file"
    exit 0
fi

binary="$dir/$TARGET/test"
if [ ! -x "$binary" ]; then
    echo "FAIL $name no-binary" > "$result_file"
    exit 0
fi

# Run
output=$(cd "$dir/$TARGET" && ./test 2>&1)
run_rc=$?

# Strip simulation prefix
clean_output=$(echo "$output" | sed 's/^[0-9]*: [a-zA-Z_]*: //')

if $expect_abort; then
    if [ $run_rc -ne 0 ]; then
        echo "PASS $name" > "$result_file"
    else
        echo "FAIL $name should-abort" > "$result_file"
    fi
else
    expected_output=$(cat "$expected")
    if [ "$clean_output" = "$expected_output" ]; then
        echo "PASS $name" > "$result_file"
    else
        echo "FAIL $name wrong-output" > "$result_file"
    fi
fi
