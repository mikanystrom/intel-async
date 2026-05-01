#!/bin/sh
#
# check-parens.sh — Report parenthesis balance in Scheme files.
#
# Usage:
#   bash check-parens.sh file.scm
#   bash check-parens.sh file.scm 1600 1850   # lines 1600-1850 only
#
# Reports net balance and first line where depth goes negative.

file="$1"
start="${2:-1}"
end="${3:-99999}"

if [ -z "$file" ]; then
    echo "usage: check-parens.sh file.scm [start-line end-line]" >&2
    exit 1
fi

awk -v start="$start" -v end="$end" '
NR >= start && NR <= end {
    line = $0
    gsub(/"[^"]*"/, "", line)
    gsub(/;.*$/, "", line)
    for (i = 1; i <= length(line); i++) {
        c = substr(line, i, 1)
        if (c == "(") { nopen++; depth++ }
        if (c == ")") { nclose++; depth-- }
        if (depth < 0 && !first_neg) {
            first_neg = NR
        }
    }
    # Track per-line depth for the last 5 top-level forms
    if (depth == 0 && prev_depth > 0) {
        last_zero = NR
    }
    prev_depth = depth
}
END {
    bal = nopen - nclose
    printf "open=%d close=%d balance=%d", nopen, nclose, bal
    if (bal == 0) {
        printf "  OK\n"
    } else if (bal > 0) {
        printf "  ERROR: %d unmatched (\n", bal
        exit 1
    } else {
        printf "  ERROR: %d extra )\n", -bal
        if (first_neg) printf "  first extra ) at line %d\n", first_neg
        exit 1
    }
}
' "$file"
