#!/bin/sh
#
# Run cast3c on a test example.
#
# Usage:
#   ./run-test.sh                       # compile buffer (default)
#   ./run-test.sh <file.sexp>           # compile a specific .sexp file
#
# The .sexp file is a pre-parsed S-expression (output of cast3fe).

CAST3C_DIR="$(cd "$(dirname "$0")/.." && pwd)"
CAST3C="$CAST3C_DIR/ARM64_DARWIN/cast3c"
M3UTILS="$(cd "$CAST3C_DIR/../.." && pwd)"

if [ ! -x "$CAST3C" ]; then
    echo "Error: cast3c binary not found at $CAST3C" >&2
    echo "Build it first: cd $CAST3C_DIR/src && cm3 -override" >&2
    exit 1
fi

SEXP_FILE="${1:-tests/buffer.sexp}"

# Resolve relative to cast3c dir
case "$SEXP_FILE" in
    /*) ;;
    *)  SEXP_FILE="$CAST3C_DIR/$SEXP_FILE" ;;
esac

if [ ! -f "$SEXP_FILE" ]; then
    echo "Error: .sexp file not found: $SEXP_FILE" >&2
    exit 1
fi

cd "$CAST3C_DIR"
rm -rf build/src
mkdir -p build/src

echo "=== Compiling $(basename "$SEXP_FILE") ==="

M3UTILS="$M3UTILS" NOM3READLINE=1 "$CAST3C" -scm <<EOF
(require-modules "time")
(define t-start (Time.Now))

(load "src/setup.scm")
(define t-loaded (Time.Now))

(cast3c-compile-file! "$SEXP_FILE")
(define t-done (Time.Now))

(display "=== TIMING ===") (newline)
(display (string-append "  Setup:   " (number->string (- t-loaded t-start)) "s")) (newline)
(display (string-append "  Compile: " (number->string (- t-done t-loaded)) "s")) (newline)
(display (string-append "  Total:   " (number->string (- t-done t-start)) "s")) (newline)

(exit 0)
EOF

RC=$?
if [ $RC -ne 0 ]; then
    echo "=== FAILED (exit $RC) ===" >&2
    exit $RC
fi

# Check that M3 output was generated
M3_COUNT=$(find build/src -name '*.m3' -o -name '*.i3' 2>/dev/null | wc -l | tr -d ' ')
if [ "$M3_COUNT" -gt 0 ]; then
    echo "=== SUCCESS: $M3_COUNT M3 files generated in build/src/ ==="
    ls build/src/*.m3 build/src/*.i3 2>/dev/null
else
    echo "=== WARNING: no M3 files found in build/src/ ==="
fi
