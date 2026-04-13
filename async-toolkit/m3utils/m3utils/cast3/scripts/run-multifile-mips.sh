#!/bin/sh
# run-multifile-mips.sh — Run a hex file through the multi-file
# elaborated MiniMIPS pipeline.
#
# Usage:
#   bash cast3/scripts/run-multifile-mips.sh trivial
#   bash cast3/scripts/run-multifile-mips.sh csp/mips/tests/arith.hex
#
# This exercises the full multi-file elaboration pipeline:
#   parse 8 files → elaborate with cross-file imports → merge → run

set -e

CAST3_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ELAB_DIR="$CAST3_ROOT/elaborate/src"
MSCHEME="/Users/mika/cm3/install/bin/mscheme"
CAST3FE="$CAST3_ROOT/parse/ARM64_DARWIN/cast3fe"
PIPE_DIR="$CAST3_ROOT/designs/minimips/pipeline"
TYPES_DIR="$CAST3_ROOT/designs/minimips"

HEX_FILE="$1"
if [ -z "$HEX_FILE" ]; then
    echo "Usage: $0 <hex-file-or-test-name>" >&2; exit 1
fi
if [ ! -f "$HEX_FILE" ]; then
    for c in "$CAST3_ROOT/tests/interp/hex/${HEX_FILE}.hex" \
             "$CAST3_ROOT/../csp/mips/tests/${HEX_FILE}.hex"; do
        [ -f "$c" ] && HEX_FILE="$c" && break
    done
fi
[ ! -f "$HEX_FILE" ] && echo "Not found: $1" >&2 && exit 1
HEX_FILE="$(cd "$(dirname "$HEX_FILE")" && pwd)/$(basename "$HEX_FILE")"

TOP="$PIPE_DIR/minimips_pipeline_top.cast3"
echo "=== Multi-file MIPS Pipeline Test ==="
echo "Top:    $TOP"
echo "Hex:    $HEX_FILE"

# Parse the top-level file
echo "Step 1: Parsing top-level..."
PARSED="/tmp/mfmips_parsed_$$.sexp"
"$CAST3FE" "$TOP" > "$PARSED"

# Elaborate with multi-file search path
echo "Step 2: Elaborating (8 files)..."
ELAB="/tmp/mfmips_elab_$$.sexp"
"$MSCHEME" -e "
(load \"${ELAB_DIR}/types.scm\")
(load \"${ELAB_DIR}/env.scm\")
(load \"${ELAB_DIR}/generics.scm\")
(load \"${ELAB_DIR}/elaborate.scm\")
(elab-set-parser! \"${CAST3FE}\")
(elab-set-search-path! (list \"${PIPE_DIR}\" \"${TYPES_DIR}\" \".\"))
(set! *elab-parsed-files* (quote ()))
(set! *elab-loading-files* (quote ()))
(set! *elab-module-cache* (quote ()))
(define *sexp* (call-with-input-file \"${PARSED}\" (lambda (p) (read p))))
(define *flat* (elaborate-design *sexp*))
(call-with-output-file \"${ELAB}\" (lambda (p) (write *flat* p)))
(display \"Elaboration complete.\")
(newline)
(display \"Processes: \")
(display (length (filter (lambda (x) (and (pair? x) (eq? (car x) (quote process)))) (cdr *flat*))))
(newline)
" 2>/dev/null

echo "Step 3: Done."
echo ""
echo "Processes in output:"
grep -c '(process ' "$ELAB" 2>/dev/null || echo "0"

# Cleanup
rm -f "$PARSED" "$ELAB"
