#!/bin/sh
# run-interp.sh — Run a single .cast3 file through the CHP interpreter
#
# Usage:
#   run-interp.sh file.cast3 [max-steps]
#
# Parses, elaborates, and runs the interpreter on the elaborated design.
# Captures stdout (print statements + interpreter trace) and prints it.

set -u

if [ $# -lt 1 ]; then
    echo "Usage: $0 file.cast3 [max-steps]" >&2
    exit 1
fi

INPUT="$1"
MAX_STEPS="${2:-1000}"

if [ ! -f "$INPUT" ]; then
    echo "$0: file not found: $INPUT" >&2
    exit 1
fi

# Locate cast3 root
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CAST3_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
ELAB_DIR="$CAST3_ROOT/elaborate/src"

# Locate cast3fe parser
CAST3FE=""
for p in \
    "$CAST3_ROOT/parse/ARM64_DARWIN/cast3fe" \
    "$CAST3_ROOT/parse/AMD64_LINUX/cast3fe" \
    "$(command -v cast3fe 2>/dev/null)"; do
    if [ -x "$p" ]; then CAST3FE="$p"; break; fi
done
if [ -z "$CAST3FE" ]; then
    echo "$0: cast3fe not found" >&2
    exit 1
fi

# Locate mscheme
MSCHEME=""
for p in \
    "/Users/mika/cm3/install/bin/mscheme" \
    "/Users/mika/cm3/install/pkg/mscheme-interactive_r/ARM64_DARWIN/mscheme" \
    "$(command -v mscheme 2>/dev/null)"; do
    if [ -x "$p" ]; then MSCHEME="$p"; break; fi
done
if [ -z "$MSCHEME" ]; then
    echo "$0: mscheme not found" >&2
    exit 1
fi

# Step 1: parse the input file
SEXP_FILE="/tmp/run_interp_$$.sexp"
trap "rm -f $SEXP_FILE" EXIT

if ! "$CAST3FE" "$INPUT" > "$SEXP_FILE" 2>/dev/null; then
    echo "$0: parse failed: $INPUT" >&2
    exit 2
fi

# Step 2: elaborate and run interpreter via mscheme
INPUT_DIR="$(cd "$(dirname "$INPUT")" && pwd)"

EXPR="(load \"${ELAB_DIR}/cast3-accessors.scm\") "
EXPR="${EXPR}(load \"${ELAB_DIR}/types.scm\") "
EXPR="${EXPR}(load \"${ELAB_DIR}/env.scm\") "
EXPR="${EXPR}(load \"${ELAB_DIR}/generics.scm\") "
EXPR="${EXPR}(load \"${ELAB_DIR}/elab-util.scm\") "
EXPR="${EXPR}(load \"${ELAB_DIR}/interp.scm\") "
EXPR="${EXPR}(load \"${ELAB_DIR}/elab-const.scm\") "
EXPR="${EXPR}(load \"${ELAB_DIR}/elab-resolve.scm\") "
EXPR="${EXPR}(load \"${ELAB_DIR}/elab-typecheck.scm\") "
EXPR="${EXPR}(load \"${ELAB_DIR}/elaborate.scm\") "
EXPR="${EXPR}(elab-set-parser! \"${CAST3FE}\") "
EXPR="${EXPR}(elab-set-search-path! (list \"${INPUT_DIR}\" \".\")) "
EXPR="${EXPR}(elab-reset-caches!) "
EXPR="${EXPR}(set! *elab-errors* (quote ())) "
EXPR="${EXPR}(with-output-to-file \"/dev/null\" (lambda () (elaborate-file \"${SEXP_FILE}\"))) "
EXPR="${EXPR}(define *flat* (elaborate (call-with-input-file \"${SEXP_FILE}\" (lambda (p) (read p))))) "
EXPR="${EXPR}(set! *interp-source-dir* \"${INPUT_DIR}\") "
EXPR="${EXPR}(register-repr-types-from-sexp! (call-with-input-file \"${SEXP_FILE}\" (lambda (p) (read p)))) "
EXPR="${EXPR}(register-foreign-from-sexp! (call-with-input-file \"${SEXP_FILE}\" (lambda (p) (read p)))) "
EXPR="${EXPR}(register-imported-procs! (call-with-input-file \"${SEXP_FILE}\" (lambda (p) (read p)))) "

# Check for -ffi.scm file: contains Scheme expressions to run before interpretation
# (e.g., define helper procedures for scheme-bound external functions)
SETUP_FILE="${INPUT%.cast3}-ffi.scm"
if [ -f "$SETUP_FILE" ]; then
    EXPR="${EXPR}(load \"${SETUP_FILE}\") "
fi

# Check for .inputs file: contains Scheme expression for channel-inputs
# e.g., ((\"L\" 10 20 30)) feeds values 10,20,30 to port L
INPUTS_FILE="${INPUT%.cast3}.inputs"
if [ -f "$INPUTS_FILE" ]; then
    CHANNEL_INPUTS=$(cat "$INPUTS_FILE")
else
    CHANNEL_INPUTS="(quote ())"
fi
EXPR="${EXPR}(interp-design *flat* ${CHANNEL_INPUTS} ${MAX_STEPS}) "

"$MSCHEME" -e "$EXPR" 2>&1 | grep -v "^WARNING:\|^ERROR: Semantic error\|^ERROR: Type error\|^CHP-3 interpreter\|^  (test-\|^=== CHP-3\|^=== Multi-process\|^Process: \|^  \[.*\]\|^All processes\|^DEADLOCK\|^Step limit"
