#!/bin/sh
# run-fp-nondet-test.sh — Test FPAdd nondeterministic guard randomization
#
# Runs specific IEEE 754 edge cases through FPAddGeneric (SP instantiation)
# multiple times to detect if guard shuffling produces different results.
#
# Usage:  bash cast3/scripts/run-fp-nondet-test.sh
# Output: For each test case, reports distinct results across N runs.

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
M3UTILS="$(cd "$SCRIPT_DIR/../.." && pwd)"
CAST3="$M3UTILS/cast3"
CAST3FE="$CAST3/parse/ARM64_DARWIN/cast3fe"
ELAB_DIR="$CAST3/elaborate/src"
FP_DIR="$CAST3/designs/fp"

RUNS=10

[ -x "$CAST3FE" ] || { echo "FAIL: cast3fe not found at $CAST3FE" >&2; exit 1; }

MSCHEME="$(command -v mscheme 2>/dev/null || true)"
[ -x "$MSCHEME" ] || MSCHEME="/Users/mika/cm3/install/pkg/mscheme-interactive_r/ARM64_DARWIN/mscheme"
[ -x "$MSCHEME" ] || MSCHEME="/Users/mika/cm3/install/bin/mscheme"
[ -x "$MSCHEME" ] || { echo "FAIL: mscheme not found" >&2; exit 1; }

# Parse FPAddSP once
SEXP_FILE="/tmp/fp_nondet_$$.sexp"
trap "rm -f '$SEXP_FILE' /tmp/fp_nondet_*.scm" EXIT
"$CAST3FE" "$FP_DIR/FPAddSP.cast3" > "$SEXP_FILE" 2>/dev/null

# IEEE 754 SP constants
NaN=2143289344         # 0x7FC00000 (quiet NaN)
sNaN=2139095041        # 0x7F800001 (signaling NaN)
NaN_payload=2143346349 # 0x7FC0DEAD (NaN with payload)
Inf=2139095040         # 0x7F800000 (+Inf)
NegInf=4286578688      # 0xFF800000 (-Inf)
Zero=0                 # 0x00000000 (+0.0)
NegZero=2147483648     # 0x80000000 (-0.0)
One=1065353216         # 0x3F800000 (1.0)
Two=1073741824         # 0x40000000 (2.0)
Three=1077936128       # 0x40400000 (3.0)

# Test cases: "name A B mode expected_result"
# expected_result is the IEEE 754-correct value
TESTS="
normal_add:$One:$Two:0:$Three
nan_plus_one:$NaN:$One:0:$NaN
one_plus_nan:$One:$NaN:0:$NaN
nan_plus_nan:$NaN:$NaN:0:$NaN
snan_plus_one:$sNaN:$One:0:2139095041
inf_plus_one:$Inf:$One:0:$Inf
inf_plus_neg_inf:$Inf:$NegInf:0:$NaN
neg_inf_plus_inf:$NegInf:$Inf:0:$NaN
inf_plus_inf:$Inf:$Inf:0:$Inf
neg_inf_plus_neg_inf:$NegInf:$NegInf:0:$NegInf
zero_plus_neg_zero:$Zero:$NegZero:0:$Zero
neg_zero_plus_zero:$NegZero:$Zero:0:$Zero
neg_zero_plus_neg_zero:$NegZero:$NegZero:0:$Zero
zero_plus_one:$Zero:$One:0:$One
nan_plus_inf:$NaN:$Inf:0:$NaN
inf_plus_nan:$Inf:$NaN:0:$NaN
nan_payload:$NaN_payload:$One:0:$NaN_payload
"

echo "=== FPAdd Nondeterministic Guard Verification ==="
echo "Running each test case $RUNS times to detect guard-order sensitivity."
echo ""

total_cases=0
unstable_cases=0

for test in $TESTS; do
    [ -z "$test" ] && continue
    name=$(echo "$test" | cut -d: -f1)
    A=$(echo "$test" | cut -d: -f2)
    B=$(echo "$test" | cut -d: -f3)
    mode=$(echo "$test" | cut -d: -f4)
    expected=$(echo "$test" | cut -d: -f5)

    total_cases=$((total_cases + 1))
    results=""

    for i in $(seq 1 $RUNS); do
        SCHEME_FILE="/tmp/fp_nondet_run_${name}_${i}_$$.scm"
        cat > "$SCHEME_FILE" << SCHEOF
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
(elab-set-parser! "${CAST3FE}")
(elab-set-search-path! (list "${FP_DIR}" "."))
(elab-reset-caches!)
(define *sexp* (call-with-input-file "${SEXP_FILE}" (lambda (p) (read p))))
(define *flat* (elaborate *sexp*))
(define *port-data*
  (list (cons "A" (list ${A}))
        (cons "B" (list ${B}))
        (cons "Mode" (list ${mode}))))
(interp-design *flat* *port-data* 500)
SCHEOF
        OUTPUT=$("$MSCHEME" -e "(load \"$SCHEME_FILE\")" 2>&1)
        # Extract Result! value from output
        RESULT_VALUE=$(echo "$OUTPUT" | grep "Result!" | head -1 | grep -o '[0-9]*' | head -1)
        [ -z "$RESULT_VALUE" ] && RESULT_VALUE="ERROR"
        results="$results $RESULT_VALUE"
        rm -f "$SCHEME_FILE"
    done

    # Count distinct results
    distinct=$(echo "$results" | tr ' ' '\n' | sort -u | grep -c .)
    unique_vals=$(echo "$results" | tr ' ' '\n' | sort -u | grep . | tr '\n' ',' | sed 's/,$//')

    if [ "$distinct" -eq 1 ]; then
        if [ "$unique_vals" = "$expected" ]; then
            printf "  %-30s STABLE  result=%s (correct)\n" "$name" "$unique_vals"
        else
            printf "  %-30s STABLE  result=%s (WRONG, expected %s)\n" "$name" "$unique_vals" "$expected"
        fi
    else
        unstable_cases=$((unstable_cases + 1))
        printf "  %-30s UNSTABLE  %d distinct results: %s (expected %s)\n" "$name" "$distinct" "$unique_vals" "$expected"
    fi
done

echo ""
echo "=== Summary ==="
echo "Total test cases: $total_cases"
echo "Stable (same result every run): $((total_cases - unstable_cases))"
echo "Unstable (different results): $unstable_cases"
if [ "$unstable_cases" -gt 0 ]; then
    echo "CONCLUSION: Nondeterministic guard randomization DOES produce different results."
else
    echo "CONCLUSION: All results are stable despite guard randomization."
fi
