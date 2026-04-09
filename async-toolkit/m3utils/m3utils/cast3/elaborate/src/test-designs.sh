#!/bin/bash
# test-designs.sh — Test multi-file design elaboration for all 4 designs
#
# Exercises elaborate-directory on each design directory and verifies
# that all .cast3 files elaborate individually with cross-file imports.
#
# Designs: GCD (2 files), SHA-256 (3 files), UART (3 files), FP (4 files)

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CAST3_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"
ELAB_DIR="$SCRIPT_DIR"

# Tool discovery
for d in /Users/mika/cm3/install/bin "$HOME/.elan/bin"; do
    [ -d "$d" ] && export PATH="$d:$PATH"
done

CAST3FE=""
for candidate in \
    "$CAST3_DIR/parse/ARM64_DARWIN/cast3fe" \
    "$CAST3_DIR/parse/AMD64_LINUX/cast3fe" \
    "/Users/cast3dev/repo/async-toolkit/m3utils/m3utils/cast3/parse/ARM64_DARWIN/cast3fe"; do
    if [ -x "$candidate" ]; then
        CAST3FE="$candidate"
        break
    fi
done
if [ -z "$CAST3FE" ]; then
    echo "ERROR: cast3fe not found"
    exit 1
fi

MSCHEME=$(command -v mscheme 2>/dev/null || true)
if [ -z "$MSCHEME" ]; then
    echo "ERROR: mscheme not found"
    exit 1
fi

passed=0
failed=0

elab_test() {
    local name="$1"
    local scheme_expr="$2"

    printf "  %-45s" "$name"
    result=$("$MSCHEME" -e "
(load \"$ELAB_DIR/types.scm\")
(load \"$ELAB_DIR/env.scm\")
(load \"$ELAB_DIR/generics.scm\")
(load \"$ELAB_DIR/elaborate.scm\")
(elab-set-parser! \"$CAST3FE\")
$scheme_expr
" 2>&1)

    if echo "$result" | grep -q "OK"; then
        echo "PASS"
        passed=$((passed + 1))
    else
        echo "FAIL"
        echo "$result" | grep -i "error" | head -3
        failed=$((failed + 1))
    fi
}

echo "=== Multi-file Design Elaboration Tests ==="
echo ""

# ── Test 1: elaborate-directory for each design ────────────
echo "--- elaborate-directory (whole design) ---"

for design in gcd sha256 uart fp; do
    nfiles=$(ls "$CAST3_DIR/designs/$design/"*.cast3 2>/dev/null | wc -l | tr -d ' ')
    elab_test "$design/ ($nfiles files)" "
(set! *elab-errors* (quote ()))
(let ((r (elaborate-directory \"$CAST3_DIR/designs/$design\")))
  (if (null? *elab-errors*)
      (display \"OK\")
      (begin (display \"FAIL: \")
             (display (length *elab-errors*))
             (display \" error(s)\"))))
"
done

# ── Test 2: individual file elaboration with cross-file imports ──
echo ""
echo "--- individual file elaboration (cross-file imports) ---"

for f in "$CAST3_DIR"/designs/*/*.cast3; do
    base=$(basename "$f")
    dir=$(dirname "$f")
    elab_test "$base" "
(elab-set-search-path! (list \"$dir\" \".\"))
(set! *elab-parsed-files* (quote ()))
(set! *elab-loading-files* (quote ()))
(set! *elab-errors* (quote ()))
(let* ((tmp \"/tmp/test_design_$(echo "$base" | sed 's/.cast3//').sexp\")
       (ret (system (string-append \"$CAST3FE\" \" $f > \" tmp \" 2>/dev/null\"))))
  (if (= ret 0)
      (let* ((s (call-with-input-file tmp (lambda (p) (read p))))
             (r (elaborate s)))
        (if (null? *elab-errors*)
            (display \"OK\")
            (begin (display \"FAIL: \")
                   (display (length *elab-errors*))
                   (display \" error(s)\"))))
      (display \"FAIL (parse error)\")))
"
done

echo ""
echo "=== Results: $passed passed, $failed failed ==="

if [ "$failed" -gt 0 ]; then
    exit 1
fi
