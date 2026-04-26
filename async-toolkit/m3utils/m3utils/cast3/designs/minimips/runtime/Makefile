# Makefile — Compile C programs for MiniMIPS simulator
#
# Usage:
#   make program.hex PROG=test_printf.c    # build test_printf → program.hex + data.hex
#   make hello.elf                         # just compile hello.c → hello.elf
#
# Prerequisites:
#   clang with MIPS target (brew install llvm)

LLVM_BIN ?= /opt/homebrew/opt/llvm/bin
CC       = $(LLVM_BIN)/clang
OBJCOPY  = $(LLVM_BIN)/llvm-objcopy
LD       = $(shell command -v ld.lld 2>/dev/null || echo $(LLVM_BIN)/ld.lld)

CFLAGS   = --target=mipsel-unknown-elf -mcpu=mips1 -mno-abicalls \
           -fno-pic -ffreestanding -nostdlib -O2 -c -Iinclude
LDFLAGS  = -T link.ld --oformat=elf32-tradlittlemips

MIPS2HEX = ../../../../csp/mips/mips2hex.sh

# Default target: build program.hex from PROG
program.hex: $(PROG:.c=.elf)
	bash $(MIPS2HEX) $< --text program.hex --data data.hex

# Generic rules
%.o: %.c
	$(CC) $(CFLAGS) -o $@ $<

%.o: %.s
	$(CC) --target=mipsel-unknown-elf -mcpu=mips1 -c -o $@ $<

# Link: crt0 first, then libc, then user program
%.elf: %.o crt0.o libc.o
	$(LD) $(LDFLAGS) crt0.o libc.o $< -o $@

clean:
	rm -f *.o *.elf program.hex data.hex

.PHONY: clean program.hex
