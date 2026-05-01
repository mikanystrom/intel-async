#!/bin/sh
#
# run-type-tests.sh — Integer type semantics tests (end-to-end).
# Runs tests in parallel via xargs.
#
# Usage:
#   ./run-type-tests.sh                # run all, 8 parallel
#   ./run-type-tests.sh -j 16         # 16 parallel
#   ./run-type-tests.sh rand-42       # run one
#   ./run-type-tests.sh --clean       # remove build artifacts

set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
export M3UTILS="$(cd "$SCRIPT_DIR/../../.." && pwd)"
export TARGET="${TARGET:-ARM64_DARWIN}"
JOBS=8

while [ $# -gt 0 ]; do
    case "$1" in
        -j) JOBS="$2"; shift 2 ;;
        --clean)
            for d in "$SCRIPT_DIR"/*/; do
                [ -d "$d/src" ] || continue
                rm -rf "$d/$TARGET" "$d/.result"
            done
            echo "cleaned"
            exit 0 ;;
        *) break ;;
    esac
done

echo "=== Integer Type Semantics Tests (parallel=$JOBS) ==="

# Clean old results
find "$SCRIPT_DIR" -name .result -delete 2>/dev/null

if [ -n "${1:-}" ]; then
    sh "$SCRIPT_DIR/run-one-test.sh" "$SCRIPT_DIR/$1"
    cat "$SCRIPT_DIR/$1/.result"
    exit 0
fi

# Collect test dirs and run in parallel
for d in "$SCRIPT_DIR"/*/; do
    [ -d "$d/src" ] || continue
    echo "$d"
done | xargs -P "$JOBS" -I {} sh "$SCRIPT_DIR/run-one-test.sh" {}

# Tally
pass=0; fail=0; skip=0
for d in "$SCRIPT_DIR"/*/; do
    [ -f "$d/.result" ] || continue
    case "$(cat "$d/.result")" in
        PASS*) pass=$((pass + 1)) ;;
        FAIL*) fail=$((fail + 1)) ;;
        SKIP*) skip=$((skip + 1)) ;;
    esac
done
total=$((pass + fail + skip))

# Show failures (first 50)
if [ $fail -gt 0 ]; then
    echo ""
    echo "Failures:"
    cat "$SCRIPT_DIR"/*/.result 2>/dev/null | grep "^FAIL" | sort | head -50
    if [ $fail -gt 50 ]; then
        echo "  ... and $((fail - 50)) more"
    fi
fi

echo ""
echo "Results: $pass pass, $fail fail, $skip skip (of $total)"
[ $fail -eq 0 ] || exit 1
