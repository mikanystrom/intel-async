#!/bin/sh
# run-tests.sh — Run generics test battery through the full pipeline
# Reports: parses | elaborates | compiles | builds | runs
set -u

export PATH="/Users/mika/cm3/install/bin:$PATH"
export CM3=yes
export M3UTILS=/Users/cast3dev/repo/async-toolkit/m3utils/m3utils

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PARSER="$M3UTILS/cast3/parse/ARM64_DARWIN/cast3fe"
CAST3C="$M3UTILS/cast3/cast3c/ARM64_DARWIN/cast3c"
ELAB_DIR="$M3UTILS/cast3/elaborate/src"

printf "%-30s %-8s %-11s %-9s %-8s %-6s\n" "Test" "parse" "elaborate" "compile" "build" "run"
printf "%-30s %-8s %-11s %-9s %-8s %-6s\n" "----" "-----" "---------" "-------" "-----" "---"

for f in "$SCRIPT_DIR"/*.cast3; do
    name=$(basename "$f" .cast3)

    # Stage 1: parse
    parse_out=$("$PARSER" "$f" 2>&1)
    if echo "$parse_out" | grep -q "cast3-file"; then
        parse="PASS"
        echo "$parse_out" > /tmp/gen-$name.sexp
    else
        parse="FAIL"
        printf "%-30s %-8s %-11s %-9s %-8s %-6s\n" "$name" "$parse" "SKIP" "SKIP" "SKIP" "SKIP"
        continue
    fi

    # Stage 2: elaborate — requires the full run-full-pipeline.sh setup
    # since elaborate.scm depends on many helpers.  Use cast3c's driver
    # to check the sexp structure at least.
    elab_out=$(M3UTILS="$M3UTILS" NOM3READLINE=1 "$CAST3C" -e \
        "(load \"$M3UTILS/cast3/cast3c/src/setup.scm\") \
         (define sexp (call-with-input-file \"/tmp/gen-$name.sexp\" read)) \
         (define has-generic (or (member 'generic-interface (map car (cdr sexp))) \
                                 (member 'generic-module (map car (cdr sexp))))) \
         (if has-generic (display \"ELAB-NEEDED\") (display \"ELAB-SIMPLE\")) \
         (newline) (exit 0)" 2>&1)
    if echo "$elab_out" | grep -q "ELAB-SIMPLE"; then
        elab="SIMPLE"
    elif echo "$elab_out" | grep -q "ELAB-NEEDED"; then
        elab="NEEDED"
    else
        elab="FAIL"
    fi

    # Stage 3: compile through cast3c (single-file, no topology for generics)
    mkdir -p /tmp/gen-build-$name/src
    compile_out=$(M3UTILS="$M3UTILS" NOM3READLINE=1 "$CAST3C" -e \
        "(load \"$M3UTILS/cast3/cast3c/src/setup.scm\") (cast3c-compile-file! \"/tmp/gen-$name.sexp\") (exit 0)" 2>&1)
    if echo "$compile_out" | grep -q "M3 code generated"; then
        compile="PASS"
    else
        compile="FAIL"
    fi

    # Stage 4 & 5 skipped — generics need elaborator for M3 build/run
    build="N/A"
    run="N/A"

    printf "%-30s %-8s %-11s %-9s %-8s %-6s\n" "$name" "$parse" "$elab" "$compile" "$build" "$run"
done
