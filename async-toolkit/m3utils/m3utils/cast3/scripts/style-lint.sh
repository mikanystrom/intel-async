#!/bin/sh
# style-lint.sh — Check .cast3 files for style violations
#
# Usage:
#   bash cast3/scripts/style-lint.sh [directory]
#   Default: cast3/designs/
#
# Checks:
#   1. Magic hex numbers outside *_types.cast3 files
#   2. Raw bits[N] where a named type should be used
#   3. Long process bodies (>50 lines between chp{ and end)
#   4. Missing port/strap keyword in process declarations
#
# Exit 0 always (lint warns, doesn't block).

set -u

DIR="${1:-cast3/designs}"
warnings=0

# 1. Magic numbers: hex literals in non-types files
for f in $(find "$DIR" -name '*.cast3' ! -name '*_types.cast3' | sort); do
    grep -n '16_[0-9A-Fa-f]' "$f" 2>/dev/null | grep -v '^\s*(\*' | while read line; do
        echo "LINT: $f:$(echo "$line" | cut -d: -f1): magic hex number (use named constant)"
    done
done 2>/dev/null | while read w; do echo "$w"; warnings=$((warnings+1)); done

# 2. Raw bit types in non-types files
for f in $(find "$DIR" -name '*.cast3' ! -name '*_types.cast3' | sort); do
    # Flag bits[32] (should be word), bits[8] (should be byte), etc.
    grep -n 'bits\[32\]' "$f" 2>/dev/null | grep -v '^\s*(\*\|type.*=' | while read line; do
        echo "LINT: $f:$(echo "$line" | cut -d: -f1): raw bits[32] (use word or fp_word)"
    done
    grep -n 'bits\[5\]' "$f" 2>/dev/null | grep -v '^\s*(\*\|type.*=' | while read line; do
        echo "LINT: $f:$(echo "$line" | cut -d: -f1): raw bits[5] (use regidx)"
    done
done 2>/dev/null

# 3. Long process bodies (>50 lines)
for f in $(find "$DIR" -name '*.cast3' | sort); do
    awk '
    /chp \{/ { start = NR; in_chp = 1 }
    in_chp && /^[[:space:]]*\}[[:space:]]*$/ {
        len = NR - start;
        if (len > 50) printf "LINT: %s:%d: process body %d lines (max 50)\n", FILENAME, start, len;
        in_chp = 0
    }
    in_chp && /end;/ {
        len = NR - start;
        if (len > 50) printf "LINT: %s:%d: process body %d lines (max 50)\n", FILENAME, start, len;
        in_chp = 0
    }
    ' "$f" 2>/dev/null
done

# 4. Missing port/strap keyword
for f in $(find "$DIR" -name '*.cast3' | sort); do
    # Look for "process (" followed by a line with "-Name" or "+Name" without "port" or "strap"
    grep -n 'process' "$f" 2>/dev/null | grep -v 'port\|strap\|type_expr\|(\*' | \
        grep '[+-][A-Z]' | while read line; do
        echo "LINT: $f:$(echo "$line" | cut -d: -f1): possible missing port/strap keyword"
    done
done 2>/dev/null

# Summary
total=$(find "$DIR" -name '*.cast3' | wc -l)
echo ""
echo "Scanned $total files in $DIR"
