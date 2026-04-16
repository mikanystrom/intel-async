#!/bin/sh
# iface-const-run.sh — pipeline test for interface-declared constants.
# For each iface-const-*.cast3, run parse / elaborate / cast3c-compile
# and report PASS/FAIL per stage.

set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
M3UTILS="$(cd "$SCRIPT_DIR/../../.." && pwd)"
CAST3FE="$M3UTILS/cast3/parse/ARM64_DARWIN/cast3fe"
CAST3C="$M3UTILS/cast3/cast3c/ARM64_DARWIN/cast3c"
ELAB_DIR="$M3UTILS/cast3/elaborate/src"
MSCHEME=/Users/mika/cm3/install/bin/mscheme
TMPDIR_BASE="${TMPDIR:-/tmp}/iface-const-$$"
mkdir -p "$TMPDIR_BASE"
trap 'rm -rf "$TMPDIR_BASE"' EXIT

printf "%-32s %-5s %-9s %-7s %s\n" "test" "parse" "elaborate" "compile" "notes"
printf "%-32s %-5s %-9s %-7s %s\n" "--------------------------------" "-----" "---------" "-------" "-----"

for f in "$SCRIPT_DIR"/iface-const-*.cast3; do
    base=$(basename "$f" .cast3)
    sexp="$TMPDIR_BASE/${base}.sexp"
    notes=""

    # parse
    if "$CAST3FE" "$f" > "$sexp" 2> "$TMPDIR_BASE/${base}.parse.err"; then
        parse=PASS
    else
        parse=FAIL
        notes="parse: $(head -1 "$TMPDIR_BASE/${base}.parse.err")"
        printf "%-32s %-5s %-9s %-7s %s\n" "$base" "$parse" "-" "-" "$notes"
        continue
    fi

    # elaborate
    elab_out="$TMPDIR_BASE/${base}.flat"
    "$MSCHEME" -e "
(load \"$ELAB_DIR/types.scm\")
(load \"$ELAB_DIR/env.scm\")
(load \"$ELAB_DIR/generics.scm\")
(load \"$ELAB_DIR/elaborate.scm\")
(let ((sexp (call-with-input-file \"$sexp\" (lambda (p) (read p)))))
  (let ((result (elaborate sexp)))
    (write result)))
" > "$elab_out" 2> "$TMPDIR_BASE/${base}.elab.err"

    if [ ! -s "$elab_out" ]; then
        elab=FAIL
        notes="elab: $(head -1 "$TMPDIR_BASE/${base}.elab.err")"
        printf "%-32s %-5s %-9s %-7s %s\n" "$base" "$parse" "$elab" "-" "$notes"
        continue
    fi
    nproc=$(grep -o "process \"[A-Za-z0-9_]*\"" "$elab_out" | wc -l | tr -d ' ')
    if [ "$nproc" = "0" ]; then
        elab="EMPTY"
        notes="elaborator returned (flat-design) with no procs"
        printf "%-32s %-5s %-9s %-7s %s\n" "$base" "$parse" "$elab" "SKIP" "$notes"
        continue
    fi
    elab="$nproc procs"

    # cast3c compile
    work="$TMPDIR_BASE/$base"
    mkdir -p "$work/build/src"
    saved=
    if [ -e "$M3UTILS/cast3/cast3c/build/src" ]; then
        saved="$TMPDIR_BASE/_saved_${base}"
        mv "$M3UTILS/cast3/cast3c/build/src" "$saved"
    fi
    rm -rf "$M3UTILS/cast3/cast3c/build/src"
    mkdir -p "$M3UTILS/cast3/cast3c/build"
    ln -sfn "$work/build/src" "$M3UTILS/cast3/cast3c/build/src"

    rc=0
    cd "$M3UTILS/cast3/cast3c"
    # cast3c-compile-file! takes parser-output (cast3-file ...) for
    # single-process tests; the elaborator's flat-design is wrong
    # input for it.  Feed it the parser .sexp directly.
    if [ "$nproc" = "1" ]; then
        cmd="(cast3c-compile-file! \"$sexp\")"
    else
        cmd="(cast3c-compile-design-file! \"$elab_out\")"
    fi
    M3UTILS="$M3UTILS" NOM3READLINE=1 "$CAST3C" -e "
(load \"src/setup.scm\")
$cmd
(exit 0)
" > "$TMPDIR_BASE/${base}.compile.log" 2>&1 || rc=$?

    rm -rf "$M3UTILS/cast3/cast3c/build/src"
    if [ -n "$saved" ]; then
        mv "$saved" "$M3UTILS/cast3/cast3c/build/src"
    else
        rmdir "$M3UTILS/cast3/cast3c/build" 2>/dev/null || true
    fi

    nm3=$(find "$work/build/src" -name '*.m3' 2>/dev/null | wc -l | tr -d ' ')
    if [ $rc -eq 0 ] && [ "$nm3" -gt 0 ]; then
        compile="$nm3 m3"
    else
        compile=FAIL
        err=$(grep "ERROR\|EXCEPTION" "$TMPDIR_BASE/${base}.compile.log" | head -1)
        notes="cast3c: ${err:-rc=$rc nm3=$nm3}"
    fi

    printf "%-32s %-5s %-9s %-7s %s\n" "$base" "$parse" "$elab" "$compile" "$notes"
done
