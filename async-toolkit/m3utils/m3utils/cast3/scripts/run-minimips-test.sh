#!/bin/sh
# run-minimips-test.sh — Run a hex file through the MIPS interpreter
#
# Usage:
#   bash cast3/scripts/run-minimips-test.sh trivial
#   bash cast3/scripts/run-minimips-test.sh /path/to/file.hex
#
# This script:
#   1. Parses cast3/designs/minimips/mips_seq.cast3
#   2. Elaborates it
#   3. Loads the hex file into instruction memory
#   4. Runs the CHP-3 interpreter
#
# Expected output for trivial.hex: "42[exit]"

set -e

CAST3_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ELAB_DIR="$CAST3_ROOT/elaborate/src"
MSCHEME="/Users/mika/cm3/install/bin/mscheme"
CAST3FE="$CAST3_ROOT/parse/ARM64_DARWIN/cast3fe"
MIPS_SRC="$CAST3_ROOT/designs/minimips/mips_seq.cast3"

# Resolve hex file
HEX_FILE="$1"
if [ -z "$HEX_FILE" ]; then
    echo "Usage: $0 <hex-file-or-test-name>" >&2
    exit 1
fi

# If just a name (no path), look in standard locations
if [ ! -f "$HEX_FILE" ]; then
    for candidate in \
        "$CAST3_ROOT/tests/interp/hex/${HEX_FILE}.hex" \
        "$CAST3_ROOT/tests/interp/hex/$HEX_FILE" \
        "$CAST3_ROOT/../csp/mips/tests/${HEX_FILE}.hex" \
        "$CAST3_ROOT/../csp/mips/tests/$HEX_FILE"; do
        if [ -f "$candidate" ]; then
            HEX_FILE="$candidate"
            break
        fi
    done
fi

if [ ! -f "$HEX_FILE" ]; then
    echo "Error: hex file not found: $1" >&2
    exit 1
fi

# Resolve to absolute path
HEX_FILE="$(cd "$(dirname "$HEX_FILE")" && pwd)/$(basename "$HEX_FILE")"

echo "=== MiniMIPS Test Runner ==="
echo "Source: $MIPS_SRC"
echo "Hex:    $HEX_FILE"
echo ""

# Step 1: Parse
PARSED_FILE="/tmp/mips_seq_parsed_$$.sexp"
echo "Step 1: Parsing..."
"$CAST3FE" "$MIPS_SRC" > "$PARSED_FILE"

# Step 2: Elaborate
ELAB_FILE="/tmp/mips_seq_elab_$$.sexp"
echo "Step 2: Elaborating..."
"$MSCHEME" -e "
(load \"${ELAB_DIR}/types.scm\")
(load \"${ELAB_DIR}/env.scm\")
(load \"${ELAB_DIR}/generics.scm\")
(load \"${ELAB_DIR}/elaborate.scm\")
(define *sexp* (call-with-input-file \"${PARSED_FILE}\" (lambda (p) (read p))))
(define *flat* (elaborate *sexp*))
(call-with-output-file \"${ELAB_FILE}\" (lambda (p) (write *flat* p)))
" 2>/dev/null

# Step 3: Run interpreter with hex file
echo "Step 3: Running interpreter..."
echo ""
"$MSCHEME" -e "
(load \"${ELAB_DIR}/interp.scm\")
(load \"${ELAB_DIR}/interp-mips.scm\")
(load \"${ELAB_DIR}/run-mips.scm\")
(run-mips-on-hex-with-files \"${PARSED_FILE}\" \"${ELAB_FILE}\" \"${HEX_FILE}\")
" 2>&1

# Cleanup
rm -f "$PARSED_FILE" "$ELAB_FILE"
