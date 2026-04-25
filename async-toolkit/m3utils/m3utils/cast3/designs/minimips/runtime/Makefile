# Makefile — Compile C programs for MiniMIPS simulator
#
# Usage:
#   make hello.elf   # compile hello.c → hello.elf
#   make hello.hex   # compile + convert to hex
#
# Prerequisites:
#   clang with MIPS target (brew install llvm)

LLVM_BIN ?= /opt/homebrew/opt/llvm/bin
CC       = $(LLVM_BIN)/clang
OBJCOPY  = $(LLVM_BIN)/llvm-objcopy
LD       = $(LLVM_BIN)/ld.lld

CFLAGS   = --target=mipsel-unknown-elf -mcpu=mips1 -mno-abicalls \
           -fno-pic -ffreestanding -nostdlib -O2 -c
LDFLAGS  = -T link.ld --oformat=elf32-tradlittlemips

RUNTIME  = crt0.s syscalls.c

MIPS2HEX = ../../../scripts/mips2hex.sh
ifeq (,$(wildcard $(MIPS2HEX)))
  MIPS2HEX = ../../../../csp/mips/mips2hex.sh
endif

%.o: %.c
	$(CC) $(CFLAGS) -o $@ $<

%.o: %.s
	$(CC) --target=mipsel-unknown-elf -mcpu=mips1 -c -o $@ $<

%.elf: %.o crt0.o syscalls.o
	$(LD) $(LDFLAGS) crt0.o syscalls.o $< -o $@

%.hex: %.elf
	bash $(MIPS2HEX) $< --text $*_text.hex --data $*_data.hex

clean:
	rm -f *.o *.elf *_text.hex *_data.hex

.PHONY: clean
