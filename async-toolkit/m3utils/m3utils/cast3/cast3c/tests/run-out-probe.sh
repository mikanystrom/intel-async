#!/bin/sh
# run-out-probe.sh — End-to-end test for FCSP output probe semantics.
# Compiles tests/out-probe-e2e.sexp through cast3c, builds the M3
# simulation binary, runs it, and checks the output.
#
# Expected output: "0 1 2 3 4" (the Source emits 0..4 using #R as
# the "can-send" guard), followed by 255 (the halt sentinel).
#
# The test relies on slack=2 on channel a so that #R evaluates to
# true while the Sink has not yet drained; it evaluates to false
# once the buffer is full, forcing the scheduler to wake the Sink.

set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CAST3C_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
M3UTILS="$(cd "$CAST3C_DIR/../.." && pwd)"
CAST3C="$CAST3C_DIR/ARM64_DARWIN/cast3c"

export PATH="/Users/mika/cm3/install/bin:$PATH"
export CM3=yes

cd "$CAST3C_DIR"
rm -rf build/src build/ARM64_DARWIN
mkdir -p build/src

# Step 1: compile the flat-design through cast3c.
M3UTILS="$M3UTILS" NOM3READLINE=1 "$CAST3C" -e '
(load "src/setup.scm")
(cast3c-compile-design-file! "tests/out-probe-e2e.sexp")
(exit 0)' > /tmp/out-probe-cast3c.log 2>&1

if [ ! -f build/src/OutProbeTest.m3 ]; then
    echo "FAIL: cast3c did not produce OutProbeTest.m3"
    tail -20 /tmp/out-probe-cast3c.log
    exit 1
fi

# Step 2: generate UInt/UIntChan support modules from imports.
M3UTILS="$M3UTILS" NOM3READLINE=1 "$CAST3C" -e '
(load "src/setup.scm")
(define needed-types (quote ()))
(define (read-imports-file fn)
  (let ((data (call-with-input-file fn read)))
    (for-each (lambda (entry)
      (if (pair? entry) (set! needed-types (cons entry needed-types))))
      data)))
(for-each read-imports-file
  (list "build/src/m3__Source.imports" "build/src/m3__Sink.imports"))
(define mkwr (FileWr.Open "build/src/int-types.mk"))
(define (mkfile-write . x) (Wr.PutText mkwr (apply string-append x)))
(for-each (lambda (intf) (m3-make-intf mkfile-write intf)) needed-types)
(Wr.Close mkwr)
(display "int types generated.") (newline)
(exit 0)' > /tmp/out-probe-intf.log 2>&1

if [ ! -f build/src/int-types.mk ]; then
    echo "FAIL: int types generation"
    tail -20 /tmp/out-probe-intf.log
    exit 1
fi

# Step 3: write m3makefile.
{
    cat <<'MK'
import("libm3")
import("cit_util")
import("parseparams")
import("mscheme")
import("modula3scheme")
import("sstubgen")
import("cspsimlib")
import("cspgrammar")
m3_optimize("T")
interface("CspDebug")
build_generic_intf("CspChannelOps1", "CspChannelOps", [], VISIBLE)
build_generic_impl("CspChannelOps1", "CspChannelOps", ["CspDebug"])
build_generic_intf("CspCompiledScheduler1", "CspCompiledScheduler", [], VISIBLE)
build_generic_impl("CspCompiledScheduler1", "CspCompiledScheduler", ["CspDebug"])
MK
    grep -v "SchemeStubs" build/src/int-types.mk
    for f in build/src/m3__*.m3; do
        base=$(basename "$f" .m3)
        echo "$base" | grep -q "_procs" && continue
        echo "Module (\"$base\")"
    done
    echo "implementation (\"OutProbeTest\")"
    echo "program (\"sim\")"
} > build/src/m3makefile

cat > build/src/m3overrides <<'OV'
include("../../../../m3overrides")
OV

# Step 4: build.
cd build/src
if ! cm3 -override > /tmp/out-probe-cm3.log 2>&1; then
    echo "FAIL: cm3 build failed"
    grep -E "error|Error" /tmp/out-probe-cm3.log | grep -v "warning\|ignoring\|already" | head -5
    exit 1
fi
cd ../..

# Step 5: run (sim loops forever after the 5 probe-gated sends, so
# we alarm the run and only inspect the first 6 sink values).
OUTPUT=$(perl -e 'alarm 5; exec @ARGV' build/ARM64_DARWIN/sim 2>&1 || true)

# Extract sink values and convert hex to decimal via python3.
VALUES=$(echo "$OUTPUT" | grep "sink:" | sed 's/.*sink: //' | head -6)
RESULT=""
for V in $VALUES; do
    DEC=$(python3 -c "
v = '$V'
v = v[2:] if v.startswith('0x') else v
n = int(v, 16)
print('HALT' if n == 255 else n)
")
    RESULT="$RESULT $DEC"
done
RESULT=$(echo "$RESULT" | sed 's/^ //')

EXPECTED="0 1 2 3 4 HALT"
if [ "$RESULT" = "$EXPECTED" ]; then
    echo "PASS: out-probe-e2e: $RESULT"
    exit 0
else
    echo "FAIL: got '$RESULT', expected '$EXPECTED'"
    echo "Raw output (first 20 lines):"
    echo "$OUTPUT" | head -20
    exit 1
fi
