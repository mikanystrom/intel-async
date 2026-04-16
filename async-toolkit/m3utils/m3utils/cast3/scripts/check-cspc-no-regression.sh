#!/bin/sh
#
# check-cspc-no-regression.sh — cspc regression gate.
#
# Verifies that cspc (built fresh) produces byte-identical M3 output for
# a curated set of tests.  Run after any change to the shared cspc
# Scheme files (csp/src/*.scm) that cast3c also depends on.
#
# Usage:
#   bash cast3/scripts/check-cspc-no-regression.sh
#   bash cast3/scripts/check-cspc-no-regression.sh --save-baseline
#
# Exit code:
#   0 — all tests match baseline (or first run wrote baseline)
#   1 — at least one test mismatches the baseline
#   2 — cspc build failed
#
# Baseline lives at csp/tests/regression-baseline.txt as one line per
# test: "<test-id> <sha>".  If the file is missing, the first run
# writes it and exits 0.
#
# Test selection: only tests with both a .procs file and a same-named
# .scm cell file are runnable.  This is the universal cspc requirement
# (drive! opens "<test-id>.scm").  Other .procs files in csp/src/tests/
# are templates that need cspbuild to materialize the cell .scm files
# from a .sys/.csp source first; they are skipped here.

set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
M3UTILS="$(cd "$SCRIPT_DIR/../.." && pwd)"
CSPC_DIR="$M3UTILS/csp"
CSPC="$CSPC_DIR/ARM64_DARWIN/cspc"
BASELINE="$CSPC_DIR/tests/regression-baseline.txt"

ulimit -s 65520 2>/dev/null || true

SAVE_BASELINE=0
for arg in "$@"; do
    case "$arg" in
        --save-baseline) SAVE_BASELINE=1 ;;
        *) echo "unknown arg: $arg" >&2; exit 2 ;;
    esac
done

# --- 1. Build cspc ---
echo "=== Building cspc ==="
( cd "$CSPC_DIR/src" && CM3=yes cm3 -override 2>&1 | tail -3 )
if [ ! -x "$CSPC" ]; then
    echo "FAIL: cspc not built at $CSPC" >&2
    exit 2
fi

# --- 2. Discover runnable tests ---
# A test is runnable iff foo.procs and foo.scm exist in the same dir.
# Search:
#   - csp/tests/                 — top-level cspc test cells
#   - csp/src/tests/             — source-tree cspc test cells
#   - csp/tests/corpus/<name>/   — per-test bundle dirs.  Used for
#                                  multi-module tests (collatz, first.SYSTEM)
#                                  and any test that needs a private cwd
#                                  to avoid polluting other tests' state.
echo ""
echo "=== Discovering tests ==="
TMPDIR_BASE="${TMPDIR:-/tmp}/cspc-regress-$$"
mkdir -p "$TMPDIR_BASE"
trap 'rm -rf "$TMPDIR_BASE"' EXIT

TEST_LIST="$TMPDIR_BASE/_tests.txt"
> "$TEST_LIST"
for dir in "$CSPC_DIR/tests" "$CSPC_DIR/src/tests"; do
    [ -d "$dir" ] || continue
    for procs in "$dir"/*.procs; do
        [ -f "$procs" ] || continue
        base=$(basename "$procs" .procs)
        if [ -f "$dir/${base}.scm" ]; then
            echo "$dir|$base" >> "$TEST_LIST"
        fi
    done
done
# Corpus subdirs: each subdir is one self-contained test bundle.
# We accept *.procs without requiring a matching .scm — multi-module
# bundles (e.g., first.SYSTEM, collatz) have a top-level .procs that
# names submodules whose .scm files live alongside under different
# names (drive! finds them by walking the bundle).
if [ -d "$CSPC_DIR/tests/corpus" ]; then
    for sub in "$CSPC_DIR/tests/corpus"/*/; do
        [ -d "$sub" ] || continue
        sub="${sub%/}"
        for procs in "$sub"/*.procs; do
            [ -f "$procs" ] || continue
            base=$(basename "$procs" .procs)
            echo "$sub|$base" >> "$TEST_LIST"
        done
    done
fi
total=$(wc -l < "$TEST_LIST" | tr -d ' ')
echo "  found $total runnable test(s)"

# --- 3. Run each test, checksum the M3 output ---
echo ""
echo "=== Running tests ==="
RESULTS="$TMPDIR_BASE/_results.txt"
> "$RESULTS"
pass=0; fail=0
while IFS='|' read -r workdir test_id; do
    [ -z "$test_id" ] && continue

    # Clean a per-test build dir.
    build_dir="$TMPDIR_BASE/$test_id/build/src"
    mkdir -p "$build_dir"

    # cspc looks for build/src under the working directory.  Save and
    # restore the existing build/src if any to avoid clobbering live
    # state.
    saved=
    if [ -e "$workdir/build/src" ]; then
        saved="$TMPDIR_BASE/_saved_${test_id}"
        mv "$workdir/build/src" "$saved"
    fi
    rm -rf "$workdir/build/src"
    mkdir -p "$workdir/build"
    ln -s "$build_dir" "$workdir/build/src"

    out="$TMPDIR_BASE/${test_id}.out"
    rc=0
    (
        cd "$workdir" && \
        env NOM3READLINE=1 M3UTILS="$M3UTILS" "$CSPC" -scm <<EOF >"$out" 2>&1
(define *m3utils* (Env.Get "M3UTILS"))
(set! **scheme-load-path** (cons (string-append *m3utils* "/csp/src") **scheme-load-path**))
(load "setup.scm")
(set! debug #f)
(drive! "${test_id}.procs" 'force)
(exit 0)
EOF
    ) || rc=$?

    # Restore saved build/src.
    rm -rf "$workdir/build/src"
    if [ -n "$saved" ]; then
        mv "$saved" "$workdir/build/src"
    else
        rmdir "$workdir/build" 2>/dev/null || true
    fi

    if [ $rc -ne 0 ]; then
        printf "  FAIL %s (cspc exit %d)\n" "$test_id" "$rc"
        tail -3 "$out" | sed 's/^/    /'
        fail=$((fail + 1))
        continue
    fi

    # Checksum: SHA of concatenated, sorted .m3/.i3 contents.
    sha=$( cd "$build_dir" && \
           find . \( -name '*.m3' -o -name '*.i3' \) -print 2>/dev/null \
             | sort | xargs cat 2>/dev/null | shasum | awk '{print $1}' )

    empty_sha="$(printf "" | shasum | awk '{print $1}')"
    if [ -z "$sha" ] || [ "$sha" = "$empty_sha" ]; then
        printf "  FAIL %s (no M3 output)\n" "$test_id"
        fail=$((fail + 1))
        continue
    fi

    printf "  RUN  %s  sha=%s\n" "$test_id" "$sha"
    echo "$test_id $sha" >> "$RESULTS"
    pass=$((pass + 1))
done < "$TEST_LIST"

# --- 4. Compare against baseline ---
echo ""
echo "=== Comparing to baseline ==="
sort "$RESULTS" > "$RESULTS.sorted"

if [ "$SAVE_BASELINE" = "1" ]; then
    if [ "$fail" -gt 0 ]; then
        echo "Refusing to save baseline with $fail FAILure(s)." >&2
        exit 1
    fi
    cp "$RESULTS.sorted" "$BASELINE"
    echo "Wrote baseline ($pass tests) to $BASELINE"
    exit 0
fi

if [ ! -f "$BASELINE" ]; then
    if [ "$pass" -eq 0 ]; then
        echo "No baseline at $BASELINE and no successful tests; nothing to save." >&2
        exit 1
    fi
    cp "$RESULTS.sorted" "$BASELINE"
    echo "No baseline at $BASELINE — saved current results ($pass tests)."
    echo "Re-run to verify no regression."
    exit 0
fi

mismatch=0; new=0; absent=0
while read -r line; do
    test_id=$(echo "$line" | awk '{print $1}')
    new_sha=$(echo "$line" | awk '{print $2}')
    base_line=$(grep "^${test_id} " "$BASELINE" || true)
    if [ -z "$base_line" ]; then
        echo "  NEW  $test_id $new_sha"
        new=$((new + 1))
        continue
    fi
    base_sha=$(echo "$base_line" | awk '{print $2}')
    if [ "$new_sha" = "$base_sha" ]; then
        echo "  PASS $test_id"
    else
        echo "  DIFF $test_id  baseline=$base_sha  current=$new_sha"
        mismatch=$((mismatch + 1))
    fi
done < "$RESULTS.sorted"

while read -r line; do
    test_id=$(echo "$line" | awk '{print $1}')
    if ! grep -q "^${test_id} " "$RESULTS.sorted"; then
        echo "  GONE $test_id (in baseline but no result this run)"
        absent=$((absent + 1))
    fi
done < "$BASELINE"

echo ""
echo "=== Summary ==="
printf "  total: %d  pass: %d  diff: %d  fail: %d  new: %d  gone: %d\n" \
       "$total" "$((pass - new))" "$mismatch" "$fail" "$new" "$absent"

if [ "$mismatch" -gt 0 ] || [ "$fail" -gt 0 ] || [ "$absent" -gt 0 ]; then
    echo "RESULT: FAIL"
    exit 1
fi
echo "RESULT: PASS"
exit 0
