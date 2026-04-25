#!/bin/sh
# run-mips.sh — Compile C to MIPS and run on CAST-3 pipeline simulator
#
# Usage:
#   ./run-mips.sh test.c          # compile and run C source
#   ./run-mips.sh test.elf        # run pre-compiled ELF
#   ./run-mips.sh program.hex     # run pre-converted hex (no data)
#
# Requires: LLVM (clang + llvm-objcopy) with MIPS target
#   brew install llvm
#
# The sim binary must be built first:
#   cd src && cm3 -override

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
RUNTIME="$SCRIPT_DIR/../runtime"
SIM="$SCRIPT_DIR/ARM64_DARWIN/sim"

# LLVM toolchain
LLVM="${LLVM_DIR:-/opt/homebrew/opt/llvm/bin}"
CC="$LLVM/clang"
OBJCOPY="$LLVM/llvm-objcopy"

if [ ! -x "$SIM" ]; then
    echo "error: sim binary not found at $SIM" >&2
    echo "  Build it: cd $SCRIPT_DIR/src && cm3 -override" >&2
    exit 1
fi

INPUT="$1"
if [ -z "$INPUT" ]; then
    echo "usage: $0 <file.c|file.elf|program.hex>" >&2
    exit 1
fi

TMPDIR="${TMPDIR:-/tmp}/run-mips-$$"
mkdir -p "$TMPDIR"
trap "rm -rf $TMPDIR" EXIT

case "$INPUT" in
    *.c)
        # Compile C to MIPS ELF
        # Requires lld for cross-linking. If not available:
        #   brew install lld   (or install a MIPS cross-toolchain)
        echo "Compiling $INPUT..." >&2
        CFLAGS="--target=mipsel-unknown-elf -march=mips1 -mabi=32 \
            -nostdlib -fno-pic -mno-abicalls -c"
        "$CC" $CFLAGS "$RUNTIME/crt0.s" -o "$TMPDIR/crt0.o" 2>&1 | grep -v warning
        "$CC" $CFLAGS -O1 "$RUNTIME/syscalls.c" -o "$TMPDIR/syscalls.o" 2>&1 | grep -v warning
        "$CC" $CFLAGS -O1 "$INPUT" -o "$TMPDIR/user.o" 2>&1 | grep -v warning
        # Link with ld.lld (ELF linker)
        LLD="${LLVM}/ld.lld"
        if [ ! -x "$LLD" ]; then
            # Try system path
            LLD="$(command -v ld.lld 2>/dev/null || true)"
        fi
        if [ -z "$LLD" ]; then
            echo "error: ld.lld not found. Install: brew install lld" >&2
            exit 1
        fi
        "$LLD" -T "$RUNTIME/link.ld" \
            "$TMPDIR/crt0.o" "$TMPDIR/syscalls.o" "$TMPDIR/user.o" \
            -o "$TMPDIR/prog.elf"
        INPUT="$TMPDIR/prog.elf"
        ;;
    *.hex)
        # Direct hex file — copy and run
        cp "$INPUT" "$TMPDIR/program.hex"
        touch "$TMPDIR/data.hex"
        cd "$TMPDIR"
        exec "$SIM"
        ;;
esac

# ELF → hex conversion
echo "Extracting segments..." >&2
"$OBJCOPY" -O binary -j .text "$INPUT" "$TMPDIR/text.bin" 2>/dev/null || true
"$OBJCOPY" -O binary -j .data -j .rodata -j .sdata "$INPUT" "$TMPDIR/data.bin" 2>/dev/null || true

# Convert to hex format (32-bit words, one per line)
if [ -s "$TMPDIR/text.bin" ]; then
    hexdump -v -e '/4 "%08X\n"' "$TMPDIR/text.bin" > "$TMPDIR/program.hex"
else
    echo "error: no .text section in $INPUT" >&2
    exit 1
fi

if [ -s "$TMPDIR/data.bin" ]; then
    hexdump -v -e '/4 "%08X\n"' "$TMPDIR/data.bin" > "$TMPDIR/data.hex"
else
    touch "$TMPDIR/data.hex"
fi

echo "Running sim ($(wc -l < "$TMPDIR/program.hex") instructions)..." >&2
cd "$TMPDIR"
exec "$SIM"
