#!/bin/sh
# compile-one-process.sh — Compile a single process from a flat-design sexp.
# Used by run-pipeline-mips.sh for parallel compilation.
#
# Usage: compile-one-process.sh <process-sexp-file> <build-dir>
#
# Inputs:
#   $1 — path to a (cast3-file ...) sexp wrapping one process
#   $2 — build output directory (e.g., build/src)
#
# Environment:
#   CAST3C  — path to cast3c binary
#   M3UTILS — m3utils root
#
# Outputs:
#   build/src/m3__<ProcName>.m3
#   build/src/m3__<ProcName>.i3
#   build/src/m3__<ProcName>.imports
#   Exit code 0 on success, nonzero on failure.

set -u

SEXP_FILE="$1"
BUILD_DIR="$2"

if [ ! -f "$SEXP_FILE" ]; then
    echo "compile-one-process: file not found: $SEXP_FILE" >&2
    exit 1
fi

PROC_NAME=$(basename "$SEXP_FILE" .sexp | sed 's/^proc-//')

M3UTILS="${M3UTILS:-$(cd "$(dirname "$0")/../../.." && pwd)}"
CAST3C="${CAST3C:-$M3UTILS/cast3/cast3c/ARM64_DARWIN/cast3c}"

if [ ! -x "$CAST3C" ]; then
    echo "compile-one-process: cast3c not found at $CAST3C" >&2
    exit 1
fi

# cd to cast3c dir (where src/setup.scm lives)
cd "$M3UTILS/cast3/cast3c"

# Use absolute path for sexp file since we cd'd to cast3c
SEXP_ABS=$(cd "$(dirname "$SEXP_FILE")" && pwd)/$(basename "$SEXP_FILE")
M3UTILS="$M3UTILS" NOM3READLINE=1 "$CAST3C" -e "
(load \"src/setup.scm\")
(cast3c-compile-design-file! \"$SEXP_ABS\")
(exit 0)
" > /tmp/compile-${PROC_NAME}-$$.log 2>&1
rc=$?

if [ $rc -ne 0 ]; then
    echo "compile-one-process: FAIL $PROC_NAME (exit $rc)" >&2
    cat /tmp/compile-${PROC_NAME}-$$.log >&2
    exit 1
fi

echo "compiled: $PROC_NAME"
exit 0
