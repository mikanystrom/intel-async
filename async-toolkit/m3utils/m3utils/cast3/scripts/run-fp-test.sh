#!/bin/sh
# run-fp-test.sh — End-to-end FP adder test via proper generic elaboration.
#
# Parses FPAddSP.cast3 (the generic instantiation with E=8, M=23),
# elaborates via the normal pipeline (generic resolution, parameter substitution),
# and runs through the CHP-3 interpreter.
#
# Test: 1.0 + 2.0 = 3.0 in IEEE 754 single precision.
#   1.0 SP = 0x3F800000 = 1065353216
#   2.0 SP = 0x40000000 = 1073741824
#   3.0 SP = 0x40400000 = 1077936128
#
# Usage:  bash cast3/scripts/run-fp-test.sh
# Exit:   0 = PASS, 1 = FAIL

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
M3UTILS="$(cd "$SCRIPT_DIR/../.." && pwd)"
CAST3="$M3UTILS/cast3"
CAST3FE="$CAST3/parse/ARM64_DARWIN/cast3fe"
ELAB_DIR="$CAST3/elaborate/src"
FP_DIR="$CAST3/designs/fp"

[ -x "$CAST3FE" ] || { echo "FAIL: cast3fe not found at $CAST3FE" >&2; exit 1; }

# Find mscheme via PATH or known locations
MSCHEME="$(command -v mscheme 2>/dev/null || true)"
[ -x "$MSCHEME" ] || MSCHEME="/Users/mika/cm3/install/pkg/mscheme-interactive_r/ARM64_DARWIN/mscheme"
[ -x "$MSCHEME" ] || MSCHEME="/Users/mika/cm3/install/bin/mscheme"
[ -x "$MSCHEME" ] || { echo "FAIL: mscheme not found" >&2; exit 1; }

# Parse the instantiation file
SEXP_FILE="/tmp/fp_test_$$.sexp"
SCHEME_FILE="/tmp/fp_test_$$.scm"
trap "rm -f '$SEXP_FILE' '$SCHEME_FILE'" EXIT

"$CAST3FE" "$FP_DIR/FPAddSP.cast3" > "$SEXP_FILE" 2>/dev/null

# Write the Scheme test driver
cat > "$SCHEME_FILE" << SCHEOF
;; Load elaborator (interp.scm first — eval-const delegates to eval-expr)
(load "${ELAB_DIR}/cast3-accessors.scm")
(load "${ELAB_DIR}/types.scm")
(load "${ELAB_DIR}/env.scm")
(load "${ELAB_DIR}/generics.scm")
(load "${ELAB_DIR}/elab-util.scm")
(load "${ELAB_DIR}/interp.scm")
(load "${ELAB_DIR}/elab-const.scm")
(load "${ELAB_DIR}/elab-resolve.scm")
(load "${ELAB_DIR}/elab-typecheck.scm")
(load "${ELAB_DIR}/elaborate.scm")

;; Configure: parser binary and search path for imports
(elab-set-parser! "${CAST3FE}")
(elab-set-search-path! (list "${FP_DIR}" "."))
(elab-reset-caches!)

;; Read parsed S-expression and elaborate (resolves generics: E=8, M=23)
(define *sexp* (call-with-input-file "${SEXP_FILE}" (lambda (p) (read p))))
(define *flat* (elaborate *sexp*))

;; interp.scm already loaded above (eval-const needs eval-expr)

;; Test data: A = 1.0 (0x3F800000), B = 2.0 (0x40000000), Mode = 0 (RNE)
(define *port-data*
  (list (cons "A" (list 1065353216))
        (cons "B" (list 1073741824))
        (cons "Mode" (list 0))))

;; Run the adder and print channel trace
(interp-design *flat* *port-data* 500)
SCHEOF

# Run and capture output
OUTPUT=$("$MSCHEME" -e "(load \"$SCHEME_FILE\")" 2>&1)

# Check: the Result output channel should contain 1077936128 (3.0 SP)
# Parse the interpreter's channel trace for the Result! send
RESULT_LINE=$(echo "$OUTPUT" | grep "Result!" | head -1)
RESULT_VALUE=$(echo "$RESULT_LINE" | grep -o '[0-9]*' | head -1)

if [ "$RESULT_VALUE" = "1077936128" ]; then
    echo "PASS: 1.0 + 2.0 = 3.0 (0x40400000)"
    exit 0
else
    echo "FAIL: expected Result!1077936128 (3.0), got: $RESULT_LINE"
    echo "Last 10 lines of output:"
    echo "$OUTPUT" | tail -10
    exit 1
fi
