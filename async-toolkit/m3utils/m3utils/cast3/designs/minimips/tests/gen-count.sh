#!/bin/sh
# gen-count.sh — generate counting programs for various N.
# Usage: sh gen-count.sh N > countN.hex
# Modifies the SLTI immediate in count10k.hex.
set -eu

N="$1"
HEX=$(printf "%04X" "$N")

# Base: count10k.hex — SLTI at instructions 15 and 24 have imm=2710
# Instruction format: 28210000 + imm (SLTI $at, $at, imm)
SLTI="2821${HEX}"

# Read count10k.hex, replace the two SLTI lines
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BASE="$SCRIPT_DIR/../../../tests/interp/hex/count10k.hex"

awk -v slti="$SLTI" '
NR == 1 { sub(/54 words/, "54 words"); sub(/count10k/, "count"ENVIRON["N"]); print; next }
/^28212710$/ { print slti; next }
{ print }
' N="$N" "$BASE"
