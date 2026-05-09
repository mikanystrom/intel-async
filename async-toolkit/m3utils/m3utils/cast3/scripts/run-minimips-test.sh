#!/bin/sh
# run-minimips-test.sh — Run a hex file through the MIPS interpreter
#
# Usage:
#   bash cast3/scripts/run-minimips-test.sh trivial
#   bash cast3/scripts/run-minimips-test.sh /path/to/file.hex
#
# This script:
#   1. Parses cast3/designs/minimips/MipsSeq.cast3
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
MIPS_SRC="$CAST3_ROOT/designs/minimips/src/MipsSeq.cast3"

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
MIPS_DIR="$(cd "$(dirname "$MIPS_SRC")" && pwd)"
echo "Step 2: Elaborating..."
"$MSCHEME" -e "
(load \"${ELAB_DIR}/cast3-accessors.scm\") 
(load \"${ELAB_DIR}/types.scm\")
(load \"${ELAB_DIR}/env.scm\")
(load \"${ELAB_DIR}/generics.scm\")
(load \"${ELAB_DIR}/elab-util.scm\")
(load \"${ELAB_DIR}/interp.scm\") 
(load \"${ELAB_DIR}/elab-const.scm\")
(load \"${ELAB_DIR}/elab-resolve.scm\")
(load \"${ELAB_DIR}/elab-typecheck.scm\")
(load \"${ELAB_DIR}/elaborate.scm\")
(elab-set-parser! \"${CAST3FE}\")
(elab-set-search-path! (list \"${MIPS_DIR}\" \".\"))
(elab-reset-caches!)
(set! *elab-errors* (quote ()))
(define *sexp* (call-with-input-file \"${PARSED_FILE}\" (lambda (p) (read p))))
(define *flat* (elaborate *sexp*))
(call-with-output-file \"${ELAB_FILE}\" (lambda (p) (write *flat* p)))
" 2>/dev/null

# Step 2b: Parse all auxiliary .cast3 files for types, constants, and procs
echo "Step 2b: Parsing auxiliary files..."
AUX_LOAD=""
AUX_CLEANUP=""
for auxfile in "$MIPS_DIR"/*.cast3; do
    auxbase="$(basename "$auxfile" .cast3)"
    # Skip: main source, reference docs, and SignExt (conflicts with ArithOps)
    [ "$auxbase" = "MipsSeq" ] && continue
    case "$auxbase" in REFERENCE_*|SignExt) continue ;; esac
    auxparsed="/tmp/mips_aux_${auxbase}_$$.sexp"
    "$CAST3FE" "$auxfile" > "$auxparsed" 2>/dev/null || continue
    if [ -s "$auxparsed" ]; then
        echo "  Parsed: $auxbase"
        AUX_LOAD="${AUX_LOAD}(let ((s (call-with-input-file \"${auxparsed}\" (lambda (p) (read p))))) (register-func-defs-from-parsed! s) (set! *mips-constants* (append (extract-const-defs s) *mips-constants*)) (register-type-aliases-from-parsed! s) (register-record-types-from-parsed! s) (set! *mips-aux-parsed* (cons s *mips-aux-parsed*)))"
        AUX_CLEANUP="$AUX_CLEANUP $auxparsed"
    fi
done

# Step 3: Run interpreter with hex file
echo "Step 3: Running interpreter..."
echo ""

"$MSCHEME" -e "
(load \"${ELAB_DIR}/cast3-accessors.scm\")
(load \"${ELAB_DIR}/interp.scm\")
(load \"${CAST3_ROOT}/designs/minimips/src/mips-interp.scm\")
(load \"${ELAB_DIR}/run-mips.scm\")
${AUX_LOAD}
;; Bind ArithOps generic parameter N = MipsTypes.wordsize = 32
;; and derived constants (both qualified and unqualified)
(set! *mips-constants*
  (append (list (cons \"N\" 32)
                (cons \"MASK\" 4294967295)
                (cons \"SIGN_BIT\" 2147483648)
                (cons \"MipsArith.MASK\" 4294967295)
                (cons \"MipsArith.SIGN_BIT\" 2147483648)
                (cons \"ArithOps.MASK\" 4294967295)
                (cons \"ArithOps.SIGN_BIT\" 2147483648))
          *mips-constants*))
(run-mips-on-hex-with-files \"${PARSED_FILE}\" \"${ELAB_FILE}\" \"${HEX_FILE}\")

" 2>&1

# Cleanup
rm -f "$PARSED_FILE" "$ELAB_FILE" $AUX_CLEANUP
