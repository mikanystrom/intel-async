#!/bin/sh
# mips2hex.sh — Convert MIPS ELF binary to hex files for MiniMIPS simulator.
#
# Usage: mips2hex.sh <input.elf> [--text program.hex] [--data data.hex]
#
# Reads a MIPS ELF binary and produces:
#   program.hex — .text section as 32-bit hex words (one per line)
#   data.hex    — .data/.rodata/.sdata sections combined, 32-bit hex words
#
# Shell-only replacement for mips2hex.py.  Uses llvm-objcopy to extract
# sections to raw binary, then hexdump + awk to format as 32-bit words.
# Assumes little-endian MIPS (mipsel) — matches the MiniMIPS Makefile.

set -eu

INPUT=""
TEXT_OUT="program.hex"
DATA_OUT=""
INFO=0

while [ $# -gt 0 ]; do
    case "$1" in
        --text)  TEXT_OUT="$2"; shift 2 ;;
        --data)  DATA_OUT="$2"; shift 2 ;;
        --info)  INFO=1;        shift   ;;
        -h|--help)
            grep '^#' "$0" | head -20
            exit 0
            ;;
        *)       INPUT="$1";    shift   ;;
    esac
done

if [ -z "$INPUT" ]; then
    echo "Usage: $0 <input.elf> [--text program.hex] [--data data.hex]" >&2
    exit 1
fi

# Locate llvm-objcopy / llvm-readelf.  Prefer homebrew llvm; fall back
# to system binaries.
LLVM_BIN="${LLVM_BIN:-/opt/homebrew/opt/llvm/bin}"
OBJCOPY="$LLVM_BIN/llvm-objcopy"
READELF="$LLVM_BIN/llvm-readelf"
[ -x "$OBJCOPY" ] || OBJCOPY="$(command -v llvm-objcopy || command -v objcopy)"
[ -x "$READELF" ] || READELF="$(command -v llvm-readelf || command -v readelf)"

if [ ! -x "$OBJCOPY" ] || [ ! -x "$READELF" ]; then
    echo "error: need llvm-objcopy and llvm-readelf on PATH or in \$LLVM_BIN" >&2
    exit 1
fi

# --info: list sections and exit.
if [ "$INFO" = "1" ]; then
    echo "ELF: $INPUT"
    "$READELF" -S "$INPUT" | awk '
        /\[.*\]/ && $3 ~ /PROGBITS|NOBITS/ {
            printf "  %-16s  addr=0x%s  size=0x%s (%d)\n", $2, $5, $6, strtonum("0x" $6)
        }
    '
    exit 0
fi

# Section address helper: print base address of section in hex (no prefix).
# Returns empty if section is absent.
section_addr() {
    "$READELF" -S "$INPUT" | awk -v s="$1" '
        $0 ~ "\\["[ ]*"[0-9]+"[ ]*"\\][ ]+"s"[ ]" {
            # Field 4 is Addr in readelf -S output
            print $5; exit
        }'
}

# Section size helper: print size of section in hex.
section_size() {
    "$READELF" -S "$INPUT" | awk -v s="$1" '
        $0 ~ "\\["[ ]*"[0-9]+"[ ]*"\\][ ]+"s"[ ]" {
            print $6; exit
        }'
}

# Dump a section to a temporary raw-binary file; returns path or empty on failure.
dump_section() {
    local section="$1"
    local tmp; tmp="$(mktemp)"
    # llvm-objcopy --dump-section succeeds only if the section exists.
    if "$OBJCOPY" --dump-section "$section"="$tmp" "$INPUT" >/dev/null 2>&1; then
        echo "$tmp"
    else
        rm -f "$tmp"
        echo ""
    fi
}

# Convert a raw-binary file to little-endian 32-bit hex words, one per line.
# Pads the final word with zero bytes if size is not a multiple of 4.
raw_to_hex() {
    # hexdump prints one 32-bit word per format unit.  "-e" format:
    #   '/4 "%08X\n"' — four bytes, little-endian unsigned int.
    # Using -v avoids duplicate-line suppression.
    hexdump -v -e '/4 "%08X\n"' "$1"
}

# --- .text ---
TEXT_ADDR="$(section_addr .text || true)"
TEXT_BIN="$(dump_section .text)"
if [ -z "$TEXT_BIN" ]; then
    echo "error: no .text section in $INPUT" >&2
    exit 1
fi
TEXT_WORDS="$(raw_to_hex "$TEXT_BIN")"
TEXT_COUNT="$(echo "$TEXT_WORDS" | wc -l | tr -d ' ')"
{
    printf "// %s -- %d words, base address 0x%s\n" "$TEXT_OUT" "$TEXT_COUNT" "${TEXT_ADDR:-00000000}"
    echo "$TEXT_WORDS"
} > "$TEXT_OUT"
echo "Wrote $TEXT_COUNT words to $TEXT_OUT"
rm -f "$TEXT_BIN"

# --- .data (+ .rodata + .sdata) combined ---
if [ -n "$DATA_OUT" ]; then
    combined="$(mktemp)"
    base=""
    end=0
    # Collect sections in address order.
    for sect in .data .rodata .sdata; do
        bin="$(dump_section "$sect")"
        [ -z "$bin" ] && continue
        addr_hex="$(section_addr "$sect")"
        size_hex="$(section_size "$sect")"
        [ -z "$addr_hex" ] && continue
        addr=$(printf "%d" "0x$addr_hex")
        size=$(printf "%d" "0x$size_hex")
        if [ -z "$base" ]; then
            base=$addr
            # Start combined image with this section.
            cat "$bin" > "$combined"
            end=$((base + size))
        else
            # Pad with zeros up to this section's address.
            gap=$((addr - end))
            if [ "$gap" -gt 0 ]; then
                dd if=/dev/zero bs=1 count="$gap" >> "$combined" 2>/dev/null
            fi
            cat "$bin" >> "$combined"
            end=$((addr + size))
        fi
        rm -f "$bin"
    done
    if [ -z "$base" ]; then
        # No data sections — write empty data file.
        printf "// %s -- 0 bytes (no data section)\n" "$DATA_OUT" > "$DATA_OUT"
        echo "Wrote 0 words to $DATA_OUT (no data section)"
    else
        # Pad combined to word boundary.
        total="$(wc -c < "$combined" | tr -d ' ')"
        rem=$((total % 4))
        if [ "$rem" -ne 0 ]; then
            pad=$((4 - rem))
            dd if=/dev/zero bs=1 count="$pad" >> "$combined" 2>/dev/null
            total=$((total + pad))
        fi
        DATA_WORDS="$(raw_to_hex "$combined")"
        {
            printf "// %s -- %d bytes, base address 0x%08X\n" "$DATA_OUT" "$total" "$base"
            echo "$DATA_WORDS"
        } > "$DATA_OUT"
        echo "Wrote $total bytes ($((total / 4)) words) to $DATA_OUT"
    fi
    rm -f "$combined"
fi
