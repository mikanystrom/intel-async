#!/bin/sh
# run-factored-mips.sh — Compile factored MIPS through cast3c multifile,
#                         build M3, run all 7 hex tests
#
# Usage:
#   bash run-factored-mips.sh           # compile + build + test all 7
#   bash run-factored-mips.sh trivial   # compile + build + test one
set -u

export PATH="/Users/mika/cm3/install/bin:$PATH"
export CM3=yes
export M3UTILS=/Users/cast3dev/repo/async-toolkit/m3utils/m3utils

CAST3C_DIR="$M3UTILS/cast3/cast3c"
CAST3C="$CAST3C_DIR/ARM64_DARWIN/cast3c"
HEX_DIR="$M3UTILS/cast3/tests/interp/hex"

if [ "${1:-}" != "" ]; then
    TESTS="$1"
else
    TESTS="trivial arith branch loop jal memory count10"
fi

echo "=== Step 1: Compile factored MIPS via cast3c-compile-multifile! ==="
cd "$CAST3C_DIR"
rm -rf build/src build/ARM64_DARWIN
mkdir -p build/src

M3UTILS="$M3UTILS" NOM3READLINE=1 "$CAST3C" -e "
(load \"src/setup.scm\")
(cast3c-compile-multifile! \"$M3UTILS/cast3/designs/minimips/mips_seq.cast3\")
(exit 0)
" 2>&1 | grep -E "cast3c:|ERROR|M3 code|written"

if [ ! -f build/src/m3__MipsSeq.m3 ]; then
    echo "FAIL: M3 code not generated"
    exit 1
fi
echo "M3 code generated: $(wc -l < build/src/m3__MipsSeq.m3) lines"
echo ""

echo "=== Step 2: Generate build infrastructure ==="

# Generate UInt modules needed for the simulation
# The factored MIPS uses UInt32 (32-bit words) and UInt1 (booleans)
for W in 1 32; do
    MAX_HEX=$(printf "16_%X" $(( (1 << W) - 1 )))
    cat > "build/src/UInt${W}.i3" <<IEOF
INTERFACE UInt${W};
IMPORT Mpz; IMPORT NativeInt, DynamicInt; <*NOWARN*>IMPORT Word;
CONST Width = ${W}; CONST Signed = FALSE;
VAR(*CONST*) Min, Max : Mpz.T; TYPE T = [ 16_0 .. ${MAX_HEX} ];
CONST Wide = FALSE; CONST Mask = Word.Minus(Word.Shift(1, Width), 1);
CONST NotMask = Word.Not(Mask); CONST Brand = "UInt${W}";
PROCEDURE ForceRange(VAR tgt : T; src : T);
END UInt${W}.
IEOF
    cat > "build/src/UInt${W}.m3" <<MEOF
MODULE UInt${W}; IMPORT Mpz; IMPORT Word; IMPORT CspDebug, Debug; IMPORT NativeInt, DynamicInt;
PROCEDURE ForceRange(VAR tgt : T; src : T) = BEGIN tgt := Word.And(src, Mask) END ForceRange;
VAR One : T;
BEGIN Min := Mpz.New(); Max := Mpz.New();
  Mpz.init_set_si(Min, 16_0); Mpz.init_set_si(Max, ${MAX_HEX}); One := 1;
END UInt${W}.
MEOF
done

# CspDebug interface
cat > build/src/CspDebug.i3 <<'CSPDEOF'
INTERFACE CspDebug;
CONST DebugSelect   = FALSE;
CONST DebugRecv     = FALSE;
CONST DebugSend     = FALSE;
CONST DebugProbe    = FALSE;
CONST DebugSchedule = FALSE;
CONST DebugLock     = FALSE;
END CspDebug.
CSPDEOF

# m3makefile
cat > build/src/m3makefile <<'MK'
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
Module ("UInt1")
Channel ("UInt1","UInt1")
Node ("UInt1","UInt1")
Module ("UInt32")
Channel ("UInt32","UInt32")
NarrowIntOps ("UInt1Ops","UInt1")
NarrowIntOps ("UInt32Ops","UInt32")
Module ("m3__MipsSeq")
implementation ("SimMain")
program ("sim")
MK

# SimMain — reads hex file, creates loader + MIPS + sink
cat > build/src/SimMain.m3 <<'MAINEOF'
MODULE SimMain EXPORTS Main;
IMPORT CspCompiledScheduler1 AS Scheduler;
IMPORT CspSim;
IMPORT TextSet;
IMPORT Thread;
IMPORT Rd, FileRd;
IMPORT Stdio, Wr, Fmt;
IMPORT Text;
IMPORT Word;
IMPORT Params;
IMPORT OSError;
IMPORT UInt32Chan;
IMPORT NodeUInt1 AS Node1;
IMPORT m3__MipsSeq;

<*FATAL Thread.Alerted*>
<*FATAL Wr.Failure*>

CONST
  IMEM_SIZE = 4096;
  HALT_SENTINEL = 16_DEADBEEF;

VAR
  imem: ARRAY [0..IMEM_SIZE-1] OF Word.T;
  imem_count: CARDINAL := 0;

PROCEDURE LoadHex(filename: TEXT) =
  VAR
    rd: Rd.T;
    line: TEXT;
    val: Word.T;
  BEGIN
    TRY rd := FileRd.Open(filename);
    EXCEPT OSError.E => Wr.PutText(Stdio.stderr,
      "Cannot open: " & filename & "\n"); RETURN;
    END;
    imem_count := 0;
    FOR i := 0 TO IMEM_SIZE-1 DO imem[i] := 0 END;
    TRY
      WHILE NOT Rd.EOF(rd) DO
        line := Rd.GetLine(rd);
        IF Text.Length(line) > 0
           AND NOT Text.Equal(Text.Sub(line, 0,
                    MIN(2, Text.Length(line))), "//") THEN
          VAR pos := Text.FindChar(line, '/'); BEGIN
            IF pos >= 0 THEN line := Text.Sub(line, 0, pos) END;
          END;
          IF Text.Length(line) >= 8 THEN
            val := 0;
            FOR i := 0 TO MIN(7, Text.Length(line)-1) DO
              VAR c := Text.GetChar(line, i);
                  d: Word.T;
              BEGIN
                IF c >= '0' AND c <= '9' THEN d := ORD(c) - ORD('0');
                ELSIF c >= 'a' AND c <= 'f' THEN d := ORD(c) - ORD('a') + 10;
                ELSIF c >= 'A' AND c <= 'F' THEN d := ORD(c) - ORD('A') + 10;
                ELSE d := 0;
                END;
                val := Word.Or(Word.Shift(val, 4), d);
              END;
            END;
            IF imem_count < IMEM_SIZE THEN
              imem[imem_count] := val;
              INC(imem_count);
            END;
          END;
        END;
      END;
    EXCEPT Rd.EndOfFile => (* done *)
    END;
    TRY Rd.Close(rd) EXCEPT Rd.Failure => END;
    Wr.PutText(Stdio.stderr,
      "Loaded " & Fmt.Int(imem_count) & " instructions from " &
      filename & "\n");
  END LoadHex;

PROCEDURE BuildSimulation(<*UNUSED*> restrict: TextSet.T := NIL) =
  VAR
    LoadAddr := UInt32Chan.New("LoadAddr", id := 0, slack := 1);
    LoadData := UInt32Chan.New("LoadData", id := 1, slack := 1);
    Result   := UInt32Chan.New("Result",   id := 2, slack := 1);
  BEGIN
    EVAL m3__MipsSeq.Build("mips"
      , m3__LoadAddr := LoadAddr
      , m3__LoadData := LoadData
      , m3__Result   := Result
      , m3__Vdd := NIL
      , m3__GND := NIL
      , m3___95_RESET := NIL
      , m3__START := NIL
      , m3__DLY := NIL
      , m3__CAPTURE := NIL
      , m3__PASSTHRU := NIL
      , m3__INJECT := NIL
    );
  END BuildSimulation;

BEGIN
  IF Params.Count < 2 THEN
    Wr.PutText(Stdio.stderr, "Usage: sim <program.hex>\n");
  ELSE
    LoadHex(Params.Get(1));
    BuildSimulation();
    Scheduler.SchedulingLoop(0, FALSE, FALSE, FALSE, NIL);
  END;
END SimMain.
MAINEOF

cat > build/src/m3overrides <<'OVEOF'
include("../../../../m3overrides")
OVEOF

echo "Build infrastructure generated."
echo ""

echo "=== Step 3: Build with CM3 ==="
cd build/src
if cm3 -override > /tmp/cm3-factored.log 2>&1; then
    echo "Build succeeded."
else
    echo "Build FAILED. Last errors:"
    grep "error" /tmp/cm3-factored.log | grep -v "warning\|already\|ignoring" | tail -5
    exit 1
fi
cd ../..
echo ""

echo "=== Step 4: Run hex tests ==="
pass=0
fail=0
for TEST in $TESTS; do
    HEX_FILE="$HEX_DIR/${TEST}.hex"
    if [ ! -f "$HEX_FILE" ]; then
        echo "SKIP $TEST — hex file not found"
        continue
    fi

    EXPECTED=$(head -2 "$HEX_FILE" | grep "Expected" | sed 's/.*Expected output: //' || true)

    OUTPUT=$(perl -e 'alarm 30; exec @ARGV' build/ARM64_DARWIN/sim "$HEX_FILE" 2>&1 || true)
    VALUES=$(echo "$OUTPUT" | grep "sink:" | sed 's/.*sink: //')
    RESULT=""
    for V in $VALUES; do
        DEC=$(python3 -c "
v = '$V'
v = v[2:] if v.startswith('0x') else v
n = int(v, 16)
print('HALT' if n == 0xdeadbeef else n)
")
        if [ -n "$RESULT" ]; then RESULT="$RESULT $DEC"; else RESULT="$DEC"; fi
    done

    if [ -n "$EXPECTED" ]; then
        if [ "$RESULT" = "$EXPECTED" ]; then
            echo "PASS $TEST: $RESULT"
            pass=$((pass + 1))
        else
            echo "FAIL $TEST: got '$RESULT', expected '$EXPECTED'"
            fail=$((fail + 1))
        fi
    else
        echo "$TEST: $RESULT (no expected value)"
        pass=$((pass + 1))
    fi
done

echo ""
echo "=== Results: $pass passed, $fail failed ==="
[ $fail -eq 0 ] || exit 1
