#!/bin/sh
# run-design-tests.sh — Category D: Design parse tests
#
# Parses all .cast3 files under cast3/designs/ to verify the parser
# accepts them without errors.  This is a parse-only test (no
# elaboration or compilation).
#
# Output: one STATUS line per test to stdout:
#   STATUS D TEST-NAME DURATION-MS MESSAGE

set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CAST3_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
M3UTILS="${M3UTILS:-$(cd "$CAST3_ROOT/.." && pwd)}"
TARGET="${TARGET:-ARM64_DARWIN}"
CAST3FE="${CAST3_ROOT}/parse/${TARGET}/cast3fe"
TIMEOUT_CMD="${TIMEOUT_CMD:-gtimeout}"
TIMEOUT_SEC=30

if [ ! -x "$CAST3FE" ]; then
    echo "ERROR D design-binary 0 cast3fe not found at $CAST3FE"
    exit 1
fi

DESIGNS_DIR="$CAST3_ROOT/designs"

# Parse each .cast3 file in designs/ (recursive)
find "$DESIGNS_DIR" -name '*.cast3' -type f | sort | while read -r f; do
    # Build test name from relative path
    relpath="${f#$DESIGNS_DIR/}"
    name=$(echo "$relpath" | sed 's/[\/]/-/g; s/\.cast3$//')

    start_ms=$(perl -MTime::HiRes=time -e 'printf "%d", time()*1000' 2>/dev/null || echo 0)
    $TIMEOUT_CMD $TIMEOUT_SEC "$CAST3FE" "$f" >/dev/null 2>&1
    rc=$?
    end_ms=$(perl -MTime::HiRes=time -e 'printf "%d", time()*1000' 2>/dev/null || echo 0)
    dur=$((end_ms - start_ms))

    # Check for .expected-error marker
    errfile="${f%.cast3}.expected-error"
    if [ -f "$errfile" ]; then
        if [ $rc -ne 0 ]; then
            echo "EXPECTED-FAIL D $name $dur correctly-rejected"
        else
            echo "FAIL D $name $dur unexpected-pass"
        fi
    else
        if [ $rc -eq 124 ]; then
            echo "ERROR D $name $dur timeout"
        elif [ $rc -ne 0 ]; then
            echo "FAIL D $name $dur parse-error"
        else
            echo "PASS D $name $dur ok"
        fi
    fi
done
