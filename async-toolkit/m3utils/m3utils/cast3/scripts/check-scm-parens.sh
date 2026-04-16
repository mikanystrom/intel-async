#!/bin/sh
# check-scm-parens.sh — find paren mismatches in Scheme files.
#
# Usage:
#   bash check-scm-parens.sh file1.scm [file2.scm ...]
#   bash check-scm-parens.sh --all             # check all .scm under cwd
#
# Reports:
#   BALANCED              file has net 0 parens
#   UNBALANCED +N         file has N extra open parens
#   UNBALANCED -N         file has N extra close parens
#
# When unbalanced, also prints the line number where the running
# depth first went negative (extra close) OR the last line where a
# net-positive depth was last incremented (likely missing close).
#
# The checker is conservative: it tracks string literals (including
# \" escapes), line comments (;), and Scheme character literals
# #\( and #\). Block comments #| ... |# and datum comments #; are
# NOT supported — files using those will produce false positives.

set -u

check_file() {
    local f="$1"
    [ -f "$f" ] || { echo "  MISSING $f" >&2; return 2; }

    awk '
    BEGIN { depth = 0; in_string = 0; prev_escape = 0;
            first_neg = 0; last_increase = 0 }
    {
        line = $0
        i = 1
        n = length(line)
        while (i <= n) {
            c = substr(line, i, 1)

            # Scheme character literals: #\( #\) #\space etc.
            if (!in_string && i + 1 <= n && c == "#" && substr(line, i+1, 1) == "\\") {
                # Skip the #\ and the following character (or name)
                i += 2
                # If followed by letter, skip the word
                if (i <= n && substr(line, i, 1) ~ /[A-Za-z]/) {
                    while (i <= n && substr(line, i, 1) ~ /[A-Za-z0-9-]/) i++
                } else {
                    i++
                }
                continue
            }

            # String handling
            if (in_string) {
                if (prev_escape) {
                    prev_escape = 0
                } else if (c == "\\") {
                    prev_escape = 1
                } else if (c == "\"") {
                    in_string = 0
                }
                i++
                continue
            }

            # Outside string:
            if (c == "\"") {
                in_string = 1
                i++
                continue
            }
            if (c == ";") {
                # Line comment — skip rest of line
                break
            }
            if (c == "(") {
                depth++
                last_increase = NR
            } else if (c == ")") {
                depth--
                if (depth < 0 && first_neg == 0) first_neg = NR
            }
            i++
        }
    }
    END {
        if (depth == 0) {
            printf "  BALANCED %s\n", FILENAME
            exit 0
        } else if (depth > 0) {
            printf "  UNBALANCED +%d %s  (missing %d closing parens; last open on line %d)\n", \
                   depth, FILENAME, depth, last_increase
            exit 1
        } else {
            printf "  UNBALANCED %d %s  (extra %d closing parens; first extra on line %d)\n", \
                   depth, FILENAME, -depth, first_neg
            exit 1
        }
    }
    ' "$f"
}

if [ $# -eq 0 ]; then
    echo "Usage: $0 file.scm [file.scm ...]" >&2
    echo "       $0 --all         # check all .scm under cwd" >&2
    exit 2
fi

if [ "$1" = "--all" ]; then
    set -- $(find . -name '*.scm' -type f | sort)
fi

echo "=== Paren check: $# file(s) ==="
exit_code=0
for f in "$@"; do
    if ! check_file "$f"; then
        exit_code=1
    fi
done

exit $exit_code
