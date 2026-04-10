#!/bin/sh
# run-harness-test.sh — Run a hex file through the multi-process MIPS harness
#
# Usage:
#   bash cast3/scripts/run-harness-test.sh trivial
#   bash cast3/scripts/run-harness-test.sh /path/to/file.hex

set -e

CAST3_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ELAB_DIR="$CAST3_ROOT/elaborate/src"
MSCHEME="/Users/mika/cm3/install/bin/mscheme"
CAST3FE="$CAST3_ROOT/parse/ARM64_DARWIN/cast3fe"
MIPS_DIR="$CAST3_ROOT/designs/minimips"

# Resolve hex file
HEX_FILE="$1"
if [ -z "$HEX_FILE" ]; then
    echo "Usage: $0 <hex-file-or-test-name>" >&2
    exit 1
fi

if [ ! -f "$HEX_FILE" ]; then
    for candidate in \
        "$CAST3_ROOT/tests/interp/hex/${HEX_FILE}.hex" \
        "$CAST3_ROOT/tests/interp/hex/$HEX_FILE" \
        "$CAST3_ROOT/../csp/mips/tests/${HEX_FILE}.hex"; do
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

HEX_FILE="$(cd "$(dirname "$HEX_FILE")" && pwd)/$(basename "$HEX_FILE")"

echo "=== MiniMIPS Harness Test ==="
echo "Hex: $HEX_FILE"
echo ""

# Step 1: Parse all source files
echo "Step 1: Parsing..."
HARNESS_PARSED="/tmp/harness_parsed_$$.sexp"
CPU_PARSED="/tmp/cpu_parsed_$$.sexp"
TYPES_PARSED="/tmp/types_parsed_$$.sexp"

"$CAST3FE" "$MIPS_DIR/mips_harness.cast3" > "$HARNESS_PARSED"
"$CAST3FE" "$MIPS_DIR/mips_seq.cast3" > "$CPU_PARSED"
"$CAST3FE" "$MIPS_DIR/minimips_types.cast3" > "$TYPES_PARSED" 2>/dev/null || true

# Step 2: Elaborate both
echo "Step 2: Elaborating..."
HARNESS_ELAB="/tmp/harness_elab_$$.sexp"
CPU_ELAB="/tmp/cpu_elab_$$.sexp"

"$MSCHEME" -e "
(load \"${ELAB_DIR}/types.scm\")
(load \"${ELAB_DIR}/env.scm\")
(load \"${ELAB_DIR}/generics.scm\")
(load \"${ELAB_DIR}/elaborate.scm\")
(elab-set-parser! \"${CAST3FE}\")
(elab-set-search-path! (list \"${MIPS_DIR}\" \".\"))
;; Elaborate harness
(set! *elab-parsed-files* (quote ()))
(set! *elab-loading-files* (quote ()))
(set! *elab-errors* (quote ()))
(define *h* (elaborate (call-with-input-file \"${HARNESS_PARSED}\" (lambda (p) (read p)))))
(call-with-output-file \"${HARNESS_ELAB}\" (lambda (p) (write *h* p)))
;; Elaborate CPU separately
(set! *elab-parsed-files* (quote ()))
(set! *elab-loading-files* (quote ()))
(set! *elab-errors* (quote ()))
(define *c* (elaborate (call-with-input-file \"${CPU_PARSED}\" (lambda (p) (read p)))))
(call-with-output-file \"${CPU_ELAB}\" (lambda (p) (write *c* p)))
" 2>/dev/null

# Step 3: Run the multi-process harness
echo "Step 3: Running harness..."
echo ""

# Build types load command
TYPES_LOAD=""
if [ -f "$TYPES_PARSED" ] && [ -s "$TYPES_PARSED" ]; then
    TYPES_LOAD="(let ((ts (call-with-input-file \"${TYPES_PARSED}\" (lambda (p) (read p))))) (register-func-defs-from-parsed! ts) (set! *mips-constants* (append (extract-const-defs ts) *mips-constants*)))"
fi

"$MSCHEME" -e "
(load \"${ELAB_DIR}/interp.scm\")
(load \"${ELAB_DIR}/interp-mips.scm\")
(load \"${ELAB_DIR}/run-mips.scm\")
(load \"${ELAB_DIR}/run-harness.scm\")
;; Register procedures from CPU source
(register-func-defs-from-parsed!
  (call-with-input-file \"${CPU_PARSED}\" (lambda (p) (read p))))
;; Register procedures and constants from types
${TYPES_LOAD}
;; Extract constants from CPU source
(set! *mips-constants*
  (append (extract-const-defs
    (call-with-input-file \"${CPU_PARSED}\" (lambda (p) (read p))))
    *mips-constants*))
;; Load flat-designs
(set! *harness-flat*
  (call-with-input-file \"${HARNESS_ELAB}\" (lambda (p) (read p))))
(set! *cpu-flat*
  (call-with-input-file \"${CPU_ELAB}\" (lambda (p) (read p))))
;; Run
(run-harness \"${HEX_FILE}\")
" 2>&1

# Cleanup
rm -f "$HARNESS_PARSED" "$CPU_PARSED" "$TYPES_PARSED" "$HARNESS_ELAB" "$CPU_ELAB"
