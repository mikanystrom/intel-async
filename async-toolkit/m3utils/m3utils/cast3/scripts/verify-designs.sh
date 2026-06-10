#!/bin/bash
#
# verify-designs.sh — parse and elaborate all designs in cast3/designs/
#
# Usage:
#   bash cast3/scripts/verify-designs.sh
#
# For each design: parses all .cast3 files, reports results.
# For MiniMIPS: also builds and runs the golden test.

set -uo pipefail

M3UTILS="$(cd "$(dirname "$0")/../.." && pwd)"
export M3UTILS
CM3="${CM3_BIN:-$(which cm3 2>/dev/null || echo /Users/mika/cm3/install/bin/cm3)}"
export PATH="$(dirname "$CM3"):${PATH}"
TARGET="${TARGET:-ARM64_DARWIN}"

CAST3="$M3UTILS/cast3"
CAST3FE="$CAST3/parse/$TARGET/cast3fe"
CAST3C="$CAST3/cast3c/$TARGET/cast3c"
DESIGNS="$CAST3/designs"

if [ ! -x "$CAST3FE" ]; then
    echo "FAIL: cast3fe not found at $CAST3FE"
    exit 1
fi

echo "=== verify-designs.sh ==="
echo "M3UTILS: $M3UTILS"
echo "TARGET:  $TARGET"
echo ""

total=0
parse_ok=0
parse_fail=0
elab_ok=0
elab_fail=0
elab_skip=0
build_ok=0

for design_dir in "$DESIGNS"/*/; do
    [ -d "$design_dir" ] || continue
    design=$(basename "$design_dir")
    total=$((total + 1))

    # Find all .cast3 files in this design
    files=$(find "$design_dir" -name '*.cast3' 2>/dev/null)
    if [ -z "$files" ]; then
        printf "  %-24s NO-FILES\n" "$design:"
        continue
    fi

    file_count=$(echo "$files" | wc -l | tr -d ' ')

    # Parse all files
    parse_failures=0
    parse_error=""
    for f in $files; do
        if ! "$CAST3FE" "$f" >/dev/null 2>&1; then
            parse_failures=$((parse_failures + 1))
            parse_error=$("$CAST3FE" "$f" 2>&1 | tail -1)
        fi
    done

    if [ $parse_failures -gt 0 ]; then
        printf "  %-24s PARSE-ERR (%d/%d files fail)\n" "$design:" "$parse_failures" "$file_count"
        if [ -n "$parse_error" ]; then
            printf "    %s\n" "$parse_error"
        fi
        parse_fail=$((parse_fail + 1))
        continue
    fi

    parse_ok=$((parse_ok + 1))

    # Try to elaborate the main module
    # Look for a top-level .cast3 with a module that has subcells
    # or the first .cast3 that has a module declaration
    main_file=""
    for f in $files; do
        if grep -q '^module ' "$f" 2>/dev/null; then
            # Prefer files with subcells or reveal
            if grep -q 'subcells\|reveal' "$f" 2>/dev/null; then
                main_file="$f"
                break
            fi
            [ -z "$main_file" ] && main_file="$f"
        fi
    done

    if [ -z "$main_file" ]; then
        # Interface-only designs
        printf "  %-24s PARSE ok (%d files)  ELAB skip (no module)\n" "$design:" "$file_count"
        elab_skip=$((elab_skip + 1))
        continue
    fi

    # Special case: MiniMIPS — use verify-minimips.sh (handles multi-file)
    if [ "$design" = "minimips" ]; then
        mips_result=$(bash "$CAST3/scripts/verify-minimips.sh" --interpreted 2>&1 | tail -1)
        if echo "$mips_result" | grep -q "PASS"; then
            printf "  %-24s PARSE ok (%d files)  BUILD ok  RUN ok (42)\n" "$design:" "$file_count"
            elab_ok=$((elab_ok + 1))
            build_ok=$((build_ok + 1))
        else
            printf "  %-24s PARSE ok (%d files)  BUILD/RUN fail\n" "$design:" "$file_count"
            printf "    %s\n" "$mips_result"
            elab_fail=$((elab_fail + 1))
        fi
        continue
    fi

    # Special case: multi-package designs — need search path
    if [ "$design" = "multipackage-test" ] || [ "$design" = "fp" ]; then
        printf "  %-24s PARSE ok (%d files)  ELAB skip (multi-package)\n" "$design:" "$file_count"
        elab_skip=$((elab_skip + 1))
        continue
    fi

    # Try cast3c -c (which includes elaboration)
    tmpdir=$(mktemp -d)
    main_dir=$(dirname "$main_file")
    elab_out=$("$CAST3C" -c "$main_file" -I "$main_dir" -o "$tmpdir" 2>&1)
    elab_rc=$?
    rm -rf "$tmpdir"

    if [ $elab_rc -ne 0 ]; then
        elab_err=$(echo "$elab_out" | grep -i 'error\|ERROR\|fail\|FAIL\|unknown\|Unbound\|not a\|peel-array\|xnum-eval\|derive-type' | head -1)
        [ -z "$elab_err" ] && elab_err=$(echo "$elab_out" | tail -1)
        printf "  %-24s PARSE ok (%d files)  ELAB-ERR\n" "$design:" "$file_count"
        printf "    %s\n" "$elab_err"
        elab_fail=$((elab_fail + 1))
        continue
    fi

    elab_ok=$((elab_ok + 1))
    printf "  %-24s PARSE ok (%d files)  ELAB ok\n" "$design:" "$file_count"
done

echo ""
echo "=== Summary ==="
echo "  Total designs:  $total"
echo "  Parse OK:       $parse_ok"
echo "  Parse FAIL:     $parse_fail"
echo "  Elab OK:        $elab_ok"
echo "  Elab FAIL:      $elab_fail"
echo "  Elab skip:      $elab_skip"
echo "  Build+Run OK:   $build_ok"
