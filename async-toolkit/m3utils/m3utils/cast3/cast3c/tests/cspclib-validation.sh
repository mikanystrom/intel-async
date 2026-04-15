#!/bin/sh
# cspclib-validation.sh — Validate that cast3c produces identical
# M3 output to cspc when running the same FCSP test through drive!.
#
# This is the definitive test that the cspclib split is correct:
# both executables share the same Scheme compiler infrastructure
# and must produce byte-identical output.

set -e

export PATH="/Users/mika/cm3/install/bin:$PATH"
export CM3=yes
export M3UTILS=/Users/cast3dev/repo/async-toolkit/m3utils/m3utils

CSPC="$M3UTILS/csp/ARM64_DARWIN/cspc"
CAST3C="$M3UTILS/cast3/cast3c/ARM64_DARWIN/cast3c"
TESTDIR="$M3UTILS/csp/tests"

PROCS="${1:-simple_46_HELLOWORLD.procs}"

cd "$TESTDIR"

echo "=== cspclib split validation: $PROCS ==="
echo ""

# --- Run through cast3c ---
echo "--- cast3c ---"
rm -rf build/src && mkdir -p build/src
NOM3READLINE=1 "$CAST3C" -scm <<SCHEOF 2>&1 | grep -c "ok"
(load (string-append (Env.Get "M3UTILS") "/csp/src/setup.scm"))
(drive! "$PROCS" 'force)
(exit 0)
SCHEOF

CAST3C_SHA=$( (cd build/src && find . \( -name '*.m3' -o -name '*.i3' \) -print | sort | xargs cat) | shasum | cut -d' ' -f1)
CAST3C_FILES=$(cd build/src && find . \( -name '*.m3' -o -name '*.i3' \) | wc -l | tr -d ' ')
echo "  Files: $CAST3C_FILES  SHA: $CAST3C_SHA"

# --- Run through cspc ---
echo "--- cspc ---"
rm -rf build/src && mkdir -p build/src
NOM3READLINE=1 "$CSPC" -scm <<SCHEOF 2>&1 | grep -c "ok"
(load (string-append (Env.Get "M3UTILS") "/csp/src/setup.scm"))
(drive! "$PROCS" 'force)
(exit 0)
SCHEOF

CSPC_SHA=$( (cd build/src && find . \( -name '*.m3' -o -name '*.i3' \) -print | sort | xargs cat) | shasum | cut -d' ' -f1)
CSPC_FILES=$(cd build/src && find . \( -name '*.m3' -o -name '*.i3' \) | wc -l | tr -d ' ')
echo "  Files: $CSPC_FILES  SHA: $CSPC_SHA"

echo ""

# --- Compare ---
if [ "$CAST3C_SHA" = "$CSPC_SHA" ] && [ "$CAST3C_FILES" = "$CSPC_FILES" ]; then
    echo "PASS: cast3c and cspc produce identical M3 output"
    echo "  $CAST3C_FILES files, SHA $CAST3C_SHA"

    # Build and run
    echo ""
    echo "--- Build & run ---"
    cd build/src && cm3 -override 2>&1 | grep -E "linking|Fatal" | head -3
    cd ..
    if [ -x ARM64_DARWIN/sim ]; then
        echo "Output: $(perl -e 'alarm 5; exec @ARGV' ARM64_DARWIN/sim 2>&1)"
    fi
else
    echo "FAIL: checksums differ"
    echo "  cast3c: $CAST3C_FILES files, SHA $CAST3C_SHA"
    echo "  cspc:   $CSPC_FILES files, SHA $CSPC_SHA"
    exit 1
fi
