#!/bin/sh
# run-multifile-tests.sh — Run all multi-file elaboration tests
#
# Each test case is a directory under cast3/tests/multifile/.
# The last .cast3 file alphabetically is the "top" file (by convention
# the file named top.cast3 or user.cast3 or consumer.cast3).
# Elaboration must succeed (produce flat-design) or fail with an
# expected error (for cycle_detection).

set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CAST3_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
CAST3C="$CAST3_ROOT/cast3c"
TEST_DIR="$CAST3_ROOT/tests/multifile"

PASS=0
FAIL=0

for dir in "$TEST_DIR"/*/; do
    test_name=$(basename "$dir")

    # Find the top-level file (last alphabetically, or named top/consumer/user)
    top=""
    for candidate in "$dir"top.cast3 "$dir"consumer.cast3 "$dir"user.cast3; do
        [ -f "$candidate" ] && top="$candidate" && break
    done
    if [ -z "$top" ]; then
        # Pick the last .cast3 file alphabetically
        top=$(ls "$dir"*.cast3 2>/dev/null | tail -1)
    fi

    if [ -z "$top" ]; then
        printf "  %-25s SKIP (no .cast3 files)\n" "$test_name"
        continue
    fi

    # Elaborate with the test directory on the search path
    result=$("$CAST3C" "$top" --elaborate -I "$dir" 2>&1)

    if [ "$test_name" = "cycle_detection" ]; then
        # Expect cycle detection: either an explicit error, or an empty
        # flat-design (imports resolve to nothing because of the cycle)
        if echo "$result" | grep -qi 'cycle\|circular'; then
            printf "  %-25s PASS (cycle error)\n" "$test_name"
            PASS=$((PASS + 1))
        elif echo "$result" | grep -q '(flat-design)'; then
            printf "  %-25s PASS (cycle -> empty design)\n" "$test_name"
            PASS=$((PASS + 1))
        else
            printf "  %-25s FAIL (expected cycle detection)\n" "$test_name"
            FAIL=$((FAIL + 1))
        fi
    else
        # Expect success (flat-design in output)
        if echo "$result" | grep -q 'flat-design'; then
            printf "  %-25s PASS\n" "$test_name"
            PASS=$((PASS + 1))
        else
            printf "  %-25s FAIL\n" "$test_name"
            echo "$result" | grep -i 'error' | head -3 | sed 's/^/      /'
            FAIL=$((FAIL + 1))
        fi
    fi
done

echo ""
echo "================================================================"
echo "  Multi-file tests: $PASS pass, $FAIL fail"
echo "================================================================"

[ "$FAIL" -gt 0 ] && exit 1
exit 0
