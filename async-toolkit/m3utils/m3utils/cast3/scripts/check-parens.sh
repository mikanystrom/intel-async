#!/bin/sh
#
# check-parens.sh — Report parenthesis balance in Scheme files.
#
# Usage:
#   bash check-parens.sh file.scm
#   bash check-parens.sh file.scm 1600 1850   # lines 1600-1850 only
#
# Reports net balance and first line where depth goes negative.
# Handles escaped quotes \" inside strings and backslash escapes \\.

file="$1"
start="${2:-1}"
end="${3:-99999}"

if [ -z "$file" ]; then
    echo "usage: check-parens.sh file.scm [start-line end-line]" >&2
    exit 1
fi

exec python3 - "$file" "$start" "$end" <<'PYEOF'
import sys

file_path = sys.argv[1]
start = int(sys.argv[2])
end = int(sys.argv[3])

nopen = 0
nclose = 0
depth = 0
first_neg = 0

with open(file_path) as f:
    for lineno, line in enumerate(f, 1):
        if lineno < start:
            continue
        if lineno > end:
            break

        i = 0
        n = len(line)
        while i < n:
            c = line[i]

            # Semicolon line comment — skip rest of line
            if c == ';':
                break

            # String literal — skip to closing quote,
            # handling \\ and \" escapes
            if c == '"':
                i += 1
                while i < n:
                    sc = line[i]
                    if sc == '\\':
                        i += 2  # skip escaped char
                        continue
                    if sc == '"':
                        break
                    i += 1
                i += 1  # skip closing quote
                continue

            if c == '(':
                nopen += 1
                depth += 1
            elif c == ')':
                nclose += 1
                depth -= 1
                if depth < 0 and first_neg == 0:
                    first_neg = lineno

            i += 1

bal = nopen - nclose
sys.stdout.write("open=%d close=%d balance=%d" % (nopen, nclose, bal))
if bal == 0:
    sys.stdout.write("  OK\n")
elif bal > 0:
    sys.stdout.write("  ERROR: %d unmatched (\n" % bal)
    sys.exit(1)
else:
    sys.stdout.write("  ERROR: %d extra )\n" % (-bal))
    if first_neg:
        sys.stdout.write("  first extra ) at line %d\n" % first_neg)
    sys.exit(1)
PYEOF
