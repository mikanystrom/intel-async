#!/bin/sh
# run-fp-test.sh — End-to-end test: FP adder computes 1.0 + 2.0 = 3.0
#
# Parses FPAddGeneric.cast3, substitutes E=8 M=23 at the Scheme level,
# elaborates, wraps in a test harness, and runs through the interpreter.
#
# Test: 1.0 + 2.0 = 3.0 in IEEE 754 single precision.
#   1.0  = 0x3F800000 = 1065353216
#   2.0  = 0x40000000 = 1073741824
#   3.0  = 0x40400000 = 1077936128
#
# Usage:  bash cast3/scripts/run-fp-test.sh
# Exit:   0 on success, 1 on failure.

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
M3UTILS="$(cd "$SCRIPT_DIR/../.." && pwd)"
CAST3="$M3UTILS/cast3"
CAST3FE="$CAST3/parse/ARM64_DARWIN/cast3fe"
ELAB_DIR="$CAST3/elaborate/src"
FP_DIR="$CAST3/designs/fp"

[ -x "$CAST3FE" ] || { echo "FAIL: cast3fe not found" >&2; exit 1; }

MSCHEME=""
for c in "$(command -v mscheme 2>/dev/null)" \
         "/Users/mika/cm3/install/pkg/mscheme-interactive_r/ARM64_DARWIN/mscheme" \
         "/Users/mika/cm3/install/bin/mscheme"; do
    [ -x "$c" 2>/dev/null ] && MSCHEME="$c" && break
done
[ -n "$MSCHEME" ] || { echo "FAIL: mscheme not found" >&2; exit 1; }

# Parse the generic adder to a temp file
SEXP_FILE="/tmp/fp_add_raw_$$.sexp"
SCHEME_FILE="/tmp/fp_add_test_$$.scm"
trap "rm -f '$SEXP_FILE' '$SCHEME_FILE'" EXIT

"$CAST3FE" "$FP_DIR/FPAddGeneric.cast3" > "$SEXP_FILE" 2>/dev/null

EXPECTED=1077936128  # 3.0 SP = 0x40400000

# Write the Scheme test script to a file (avoids shell escaping issues)
cat > "$SCHEME_FILE" << SCHEME_EOF
;; Load elaborator
(load "${ELAB_DIR}/types.scm")
(load "${ELAB_DIR}/env.scm")
(load "${ELAB_DIR}/generics.scm")
(load "${ELAB_DIR}/elab-util.scm")
(load "${ELAB_DIR}/elab-const.scm")
(load "${ELAB_DIR}/elab-resolve.scm")
(load "${ELAB_DIR}/elab-typecheck.scm")
(load "${ELAB_DIR}/elaborate.scm")

(elab-set-parser! "${CAST3FE}")
(elab-set-search-path! (list "${FP_DIR}" "."))
(elab-reset-caches!)

;; Substitute E=8, M=23 in the S-expression tree
(define (subst-params sexp)
  (cond
    ((and (pair? sexp) (eq? (car sexp) (quote ident))
          (string=? (cadr sexp) "E"))
     (list (quote int-lit) 8))
    ((and (pair? sexp) (eq? (car sexp) (quote ident))
          (string=? (cadr sexp) "M"))
     (list (quote int-lit) 23))
    ;; Also rename the generic-interface to a plain interface
    ((and (pair? sexp) (eq? (car sexp) (quote generic-interface)))
     (cons (quote interface)
           (cons (cadr sexp)
                 (subst-params (cdddr sexp)))))
    ((pair? sexp)
     (cons (subst-params (car sexp))
           (subst-params (cdr sexp))))
    (else sexp)))

;; Read the parsed S-expression and substitute
(define *raw* (call-with-input-file "${SEXP_FILE}" (lambda (p) (read p))))
(define *sexp* (subst-params *raw*))

;; Elaborate
(define *flat* (elaborate *sexp*))

;; Load interpreter
(load "${ELAB_DIR}/interp.scm")

;; Run: Source sends 1.0 + 2.0, mode RNE
(define *port-data*
  (list
    (cons "A" (list 1065353216))
    (cons "B" (list 1073741824))
    (cons "Mode" (list 0))))

(interp-design *flat* *port-data* 500)
SCHEME_EOF

OUTPUT=$("$MSCHEME" -e "(load \"$SCHEME_FILE\")" 2>&1)

# Check for expected result
RESULT=$(echo "$OUTPUT" | grep -o "$EXPECTED" | head -1)

if [ "$RESULT" = "$EXPECTED" ]; then
    echo "PASS: 1.0 + 2.0 = 3.0 (0x40400000)"
    exit 0
else
    echo "FAIL: expected $EXPECTED (0x40400000)"
    echo "$OUTPUT" | tail -10
    exit 1
fi
