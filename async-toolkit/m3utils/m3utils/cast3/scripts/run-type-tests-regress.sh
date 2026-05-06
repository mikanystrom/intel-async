#!/bin/sh
# run-type-tests-regress.sh — Category T: Type system end-to-end tests
#
# Runs each test in cast3/tests/types/ via the existing run-one-test.sh
# infrastructure, then converts results to the standardized format.
#
# Output: one STATUS line per test to stdout:
#   STATUS T TEST-NAME DURATION-MS MESSAGE

set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CAST3_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
M3UTILS="${M3UTILS:-$(cd "$CAST3_ROOT/.." && pwd)}"
TARGET="${TARGET:-ARM64_DARWIN}"
TIMEOUT_CMD="${TIMEOUT_CMD:-gtimeout}"
TIMEOUT_SEC=10
JOBS="${REGRESS_JOBS:-4}"

TYPE_DIR="$CAST3_ROOT/tests/types"
RUNNER="$TYPE_DIR/run-one-test.sh"

if [ ! -f "$RUNNER" ]; then
    echo "ERROR T type-runner 0 run-one-test.sh not found"
    exit 1
fi

export M3UTILS TARGET

# Clean old results
find "$TYPE_DIR" -name .result -delete 2>/dev/null

# Collect test dirs and run in parallel with timeout
for d in "$TYPE_DIR"/*/; do
    [ -d "$d/src" ] || continue
    echo "$d"
done | xargs -P "$JOBS" -I {} $TIMEOUT_CMD $TIMEOUT_SEC sh "$RUNNER" {} 2>/dev/null

# Read results and emit standardized lines
for d in "$TYPE_DIR"/*/; do
    [ -d "$d/src" ] || continue
    name=$(basename "$d")
    result_file="$d/.result"

    if [ ! -f "$result_file" ]; then
        echo "ERROR T $name 0 no-result"
        continue
    fi

    result=$(cat "$result_file")
    status=$(echo "$result" | awk '{print $1}')
    reason=$(echo "$result" | awk '{$1=""; $2=""; print}' | sed 's/^ *//')
    [ -z "$reason" ] && reason="ok"

    case "$status" in
        PASS)
            echo "PASS T $name 0 $reason"
            ;;
        FAIL)
            # Check if this is a COMPILE-ERROR expected test
            expected="$d/expected"
            if [ -f "$expected" ] && grep -q "^COMPILE-ERROR$" "$expected"; then
                echo "FAIL T $name 0 expected-compile-error-but-$reason"
            else
                echo "FAIL T $name 0 $reason"
            fi
            ;;
        SKIP)
            echo "ERROR T $name 0 skipped-no-expected"
            ;;
        *)
            echo "ERROR T $name 0 unknown-status-$status"
            ;;
    esac
done
