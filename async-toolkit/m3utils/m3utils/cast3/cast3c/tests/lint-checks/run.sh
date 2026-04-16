#!/bin/sh
# run.sh — Test the three new lint checks (Check 9: bits[0] zero-width,
# Check 10: signed overflow, Check 11: nat subrange).
#
# For each .cast3 test:
#   1. Parse with cast3fe -> .sexp
#   2. Run design-lint via mscheme
#   3. Filter the violations to just the new checks (by message
#      substring) and report counts vs expected.

set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
M3UTILS="$(cd "$SCRIPT_DIR/../../../.." && pwd)"
CAST3FE="$M3UTILS/cast3/parse/ARM64_DARWIN/cast3fe"
ELAB_DIR="$M3UTILS/cast3/elaborate/src"
MSCHEME=/Users/mika/cm3/install/bin/mscheme

# Expected counts per test, by check signature.  Format:
#   "<test-base> <bits0-warns> <signed-overflow-warns> <nat-subrange-warns>"
EXPECTED="\
01_bits0|4|0|0
02_signed_overflow|0|4|0
03_nat_subrange|0|0|3
04_clean|0|0|0
"

# Substrings we use to bucket lint warnings to a check.
SIG_BITS0='zero width|degenerate \(single-value\) range'
SIG_SIGNED='overflows signed range|is out of range'
SIG_NAT='is out of subrange'

printf "%-22s %-12s %-15s %-12s %s\n" \
       "test" "bits0" "signed-over" "nat-sub" "result"
printf "%-22s %-12s %-15s %-12s %s\n" \
       "----------------------" "------------" "---------------" "------------" "------"

pass=0
fail=0

for cast3 in "$SCRIPT_DIR"/*.cast3; do
    base=$(basename "$cast3" .cast3)
    sexp="$SCRIPT_DIR/${base}.sexp"

    "$CAST3FE" "$cast3" > "$sexp" 2>/dev/null
    if [ ! -s "$sexp" ]; then
        printf "%-22s parse FAIL\n" "$base"
        fail=$((fail + 1))
        continue
    fi

    lint_out=$("$MSCHEME" -e "
(load \"$ELAB_DIR/design-lint.scm\")
(let ((sexp (call-with-input-file \"$sexp\" (lambda (p) (read p)))))
  (lint-print-violations (design-lint sexp)))
" 2>&1)

    bits0_count=$(echo "$lint_out" | grep -c -E "$SIG_BITS0" || true)
    signed_count=$(echo "$lint_out" | grep -c -E "$SIG_SIGNED" || true)
    nat_count=$(echo "$lint_out" | grep -c -E "$SIG_NAT" || true)

    expected_line=$(echo "$EXPECTED" | grep "^$base|" || true)
    if [ -z "$expected_line" ]; then
        printf "%-22s %-12s %-15s %-12s (no expected)\n" \
               "$base" "$bits0_count" "$signed_count" "$nat_count"
        continue
    fi

    exp_b=$(echo "$expected_line" | cut -d'|' -f2)
    exp_s=$(echo "$expected_line" | cut -d'|' -f3)
    exp_n=$(echo "$expected_line" | cut -d'|' -f4)

    if [ "$bits0_count" = "$exp_b" ] \
       && [ "$signed_count" = "$exp_s" ] \
       && [ "$nat_count" = "$exp_n" ]; then
        printf "%-22s %-12s %-15s %-12s PASS\n" \
               "$base" "$bits0_count" "$signed_count" "$nat_count"
        pass=$((pass + 1))
    else
        printf "%-22s %-12s %-15s %-12s FAIL (expected %s/%s/%s)\n" \
               "$base" "$bits0_count" "$signed_count" "$nat_count" \
               "$exp_b" "$exp_s" "$exp_n"
        echo "$lint_out" | grep "LINT" | sed 's/^/    /' | head -10
        fail=$((fail + 1))
    fi
done

echo ""
echo "=== Summary: $pass pass, $fail fail ==="
[ "$fail" -gt 0 ] && exit 1 || exit 0
