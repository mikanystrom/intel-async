#!/bin/sh
# run-mips.sh — Run a MIPS ELF binary on the CAST-3 pipeline simulator.
#
# Usage:
#   ./run-mips.sh program.elf
#   ./run-mips.sh program.elf --text-only    # no data section
#
# Prerequisites:
#   - sim binary built: cd src && cm3 -override
#   - llvm tools: brew install llvm
#
# The script:
#   1. Extracts .text and .data from the ELF
#   2. Converts to hex (one 32-bit word per line)
#   3. Runs the simulator which reads program.hex and data.hex

set -eu

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
MIPS2HEX="$SCRIPT_DIR/../../../csp/mips/mips2hex.sh"
SIM="$SCRIPT_DIR/ARM64_DARWIN/sim"

if [ $# -lt 1 ]; then
    echo "Usage: $0 <program.elf>" >&2
    exit 1
fi

ELF="$1"
if [ ! -f "$ELF" ]; then
    echo "Error: $ELF not found" >&2
    exit 1
fi

if [ ! -x "$SIM" ]; then
    echo "Error: sim binary not found at $SIM" >&2
    echo "Build with: cd src && cm3 -override" >&2
    exit 1
fi

# Convert ELF to hex
cd "$SCRIPT_DIR"
bash "$MIPS2HEX" "$ELF" --text program.hex --data data.hex

# Run simulator
exec "$SIM"
