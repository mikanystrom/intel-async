#!/bin/sh
# run-tests.sh — minimips MIPS R3000 regression tests
#
# Tests the CHP-3 compiled MIPS simulator against test programs.
# Each test creates a program.hex, runs the simulator, and checks output.
#
# Usage:
#   ./run-tests.sh              # run all tests
#   ./run-tests.sh --build      # rebuild before testing
#
# Prerequisites: sim binary in ARM64_DARWIN/ (or current target)

set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
TARGET="${TARGET:-ARM64_DARWIN}"
SIM="$SCRIPT_DIR/$TARGET/sim"

pass=0
fail=0
total=0

run_test() {
    name="$1"
    expected="$2"
    hex="$3"
    total=$((total + 1))
    echo "$hex" | tr ' ' '\n' > "$SCRIPT_DIR/$TARGET/program.hex"
    result=$(cd "$SCRIPT_DIR/$TARGET" && ./sim 2>&1 | grep "cpu:" | tail -1 | sed 's/.*cpu: //')
    if [ "$result" = "$expected" ]; then
        printf "  PASS  %-16s  %s\n" "$name" "$result"
        pass=$((pass + 1))
    else
        printf "  FAIL  %-16s  got=%s expected=%s\n" "$name" "$result" "$expected"
        fail=$((fail + 1))
    fi
}

# Build if requested
if [ "${1:-}" = "--build" ]; then
    echo "Building..."
    cd "$SCRIPT_DIR/src" && cm3 -override >/dev/null 2>&1
    cd "$SCRIPT_DIR"
fi

if [ ! -x "$SIM" ]; then
    echo "ERROR: sim not found at $SIM"
    echo "Run: cd src && cm3 -override"
    exit 1
fi

echo "=== minimips MIPS R3000 Regression Tests ==="

# R-type arithmetic
run_test "ADD 3+4"         "7"       "24040003 24050004 00852021 24020001 0000000C 2402000A 0000000C"
run_test "SUB 10-3"        "7"       "2404000A 24050003 00852023 24020001 0000000C 2402000A 0000000C"
run_test "AND 0xF&0x3F"    "15"      "3404000F 3405003F 00852024 24020001 0000000C 2402000A 0000000C"
run_test "OR 0xF|0x30"     "63"      "3404000F 34050030 00852025 00802025 24020001 0000000C 2402000A 0000000C"
run_test "SLL 1<<8"        "256"     "24050001 00052200 00802025 24020001 0000000C 2402000A 0000000C"
run_test "SLT 10<20"       "1"       "2404000A 24050014 0085202A 24020001 0000000C 2402000A 0000000C"
run_test "XOR FF^0F"       "240"     "340400FF 3405000F 00852026 00802025 24020001 0000000C 2402000A 0000000C"
run_test "SRL 256>>4"      "16"      "24040100 00042102 24020001 0000000C 2402000A 0000000C"
run_test "SRA neg>>4"      "4294967280" "3C04FFFF 3484FF00 00042103 24020001 0000000C 2402000A 0000000C"

# I-type arithmetic
run_test "ADDIU 42"        "42"      "2404002A 24020001 0000000C 2402000A 0000000C"
run_test "ADDI 5"          "5"       "20040005 24020001 0000000C 2402000A 0000000C"
run_test "LUI 0x42"        "4325376" "3C040042 24020001 0000000C 2402000A 0000000C"

# Multiply/divide
run_test "MULTU 6*7"       "42"      "24040006 24050007 00850019 00002012 24020001 0000000C 2402000A 0000000C"
run_test "MULT 6*7"        "42"      "24040006 24050007 00850018 00002012 24020001 0000000C 2402000A 0000000C"
run_test "DIV 42/6"        "7"       "2404002A 24050006 0085001A 00002012 24020001 0000000C 2402000A 0000000C"

# Memory
run_test "SW/LW"           "42"      "341D0100 2404002A AC040000 8C040000 24020001 0000000C 2402000A 0000000C"
run_test "SB/LBU"          "171"     "341D0200 240400AB A0040100 90040100 24020001 0000000C 2402000A 0000000C"
run_test "SH/LH"           "4660"    "341D0200 34041234 A4040100 84040100 24020001 0000000C 2402000A 0000000C"

# Factorial (loop + multiply)
run_test "5!=120"          "120"     "24040001 24050005 10A00005 00000000 00850019 00002012 24A5FFFF 08000002 00000000 24020001 0000000C 2402000A 0000000C"

# Control flow (count 1-5 loop with BNE)
total=$((total + 1))
printf "341DFFFC\n24100001\n02002025\n24020001\n0000000C\n26100001\n2A010006\n1420FFFA\n00000000\n2402000A\n0000000C\n" > "$SCRIPT_DIR/$TARGET/program.hex"
result=$(cd "$SCRIPT_DIR/$TARGET" && ./sim 2>&1 | grep "cpu:" | wc -l | tr -d ' ')
if [ "$result" = "5" ]; then
    printf "  PASS  %-16s  %s lines\n" "count 1-5" "$result"
    pass=$((pass + 1))
else
    printf "  FAIL  %-16s  got=%s lines expected=5\n" "count 1-5" "$result"
    fail=$((fail + 1))
fi

# Full program (count5_stack.hex)
total=$((total + 1))
cp "$SCRIPT_DIR/program.hex" "$SCRIPT_DIR/$TARGET/program.hex"
result=$(cd "$SCRIPT_DIR/$TARGET" && ./sim 2>&1 | grep "cpu:" | tail -1 | sed 's/.*cpu: //')
exitcode=$?
if [ "$result" = "511" ] && [ "$exitcode" = "0" ]; then
    printf "  PASS  %-16s  %s\n" "count5_stack" "$result"
    pass=$((pass + 1))
else
    printf "  FAIL  %-16s  got=%s exit=%s\n" "count5_stack" "$result" "$exitcode"
    fail=$((fail + 1))
fi

echo ""
echo "=== Summary: $pass/$total pass, $fail fail ==="
exit $fail
