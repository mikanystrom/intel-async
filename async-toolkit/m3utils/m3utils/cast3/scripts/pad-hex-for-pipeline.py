#!/usr/bin/env python3
"""
Pad MIPS hex files with 4 NOPs after each instruction for the 5-stage
pipeline (no forwarding). Recalculates branch offsets and jump targets.

Usage: python3 pad-hex-for-pipeline.py input.hex > output-pipeline.hex
"""
import sys, re

NOP_COUNT = 4  # NOPs after each non-NOP instruction

def decode_op(word):
    return (word >> 26) & 0x3F

def decode_rs(word):
    return (word >> 21) & 0x1F

def decode_rt(word):
    return (word >> 16) & 0x1F

def decode_imm(word):
    imm = word & 0xFFFF
    if imm & 0x8000:
        imm -= 0x10000  # sign extend
    return imm

def decode_target(word):
    return word & 0x3FFFFFF

def encode_beq(rs, rt, offset):
    return (4 << 26) | (rs << 21) | (rt << 16) | (offset & 0xFFFF)

def encode_bne(rs, rt, offset):
    return (5 << 26) | (rs << 21) | (rt << 16) | (offset & 0xFFFF)

def encode_j(target):
    return (2 << 26) | (target & 0x3FFFFFF)

def encode_jal(target):
    return (3 << 26) | (target & 0x3FFFFFF)

def is_branch(word):
    op = decode_op(word)
    return op in (4, 5, 6, 7)  # BEQ, BNE, BLEZ, BGTZ

def is_jump(word):
    op = decode_op(word)
    return op in (2, 3)  # J, JAL

def is_nop(word):
    return word == 0

def pad_hex(input_file):
    # Read original instructions
    comments = []
    orig_words = []
    for line in open(input_file):
        stripped = re.sub(r'//.*', '', line).strip()
        if stripped and len(stripped) >= 8:
            try:
                word = int(stripped[:8], 16)
                orig_words.append(word)
            except ValueError:
                pass
        if line.startswith('//'):
            comments.append(line.rstrip())

    # Build address map: orig_addr -> new_addr
    # Each non-NOP instruction gets NOP_COUNT NOPs after it
    # NOPs in the original (delay slots) are kept as-is
    addr_map = {}
    new_addr = 0
    for i, word in enumerate(orig_words):
        orig_addr = i * 4
        addr_map[orig_addr] = new_addr
        new_addr += 4
        op = decode_op(word)
        fn = word & 0x3F
        is_syscall = (op == 0 and fn == 12)
        is_jr_jalr = (op == 0 and fn in (8, 9))
        if (not is_nop(word) and not is_branch(word) and not is_jump(word)
                and not is_syscall and not is_jr_jalr):
            new_addr += NOP_COUNT * 4  # add NOPs

    # Build padded instruction list with adjusted branches/jumps
    padded = []
    for i, word in enumerate(orig_words):
        orig_addr = i * 4

        if is_branch(word):
            # Recalculate offset
            op = decode_op(word)
            rs = decode_rs(word)
            rt = decode_rt(word)
            imm = decode_imm(word)
            orig_target = orig_addr + 4 + imm * 4
            if orig_target in addr_map:
                new_target = addr_map[orig_target]
                new_pc_plus_4 = addr_map[orig_addr] + 4
                new_offset = (new_target - new_pc_plus_4) // 4
                if op == 4:
                    word = encode_beq(rs, rt, new_offset)
                elif op == 5:
                    word = encode_bne(rs, rt, new_offset)
                else:
                    # BLEZ, BGTZ: same encoding pattern
                    word = (op << 26) | (rs << 21) | (rt << 16) | (new_offset & 0xFFFF)

        elif is_jump(word):
            # Recalculate target
            op = decode_op(word)
            orig_target_word = decode_target(word)
            orig_target_byte = orig_target_word * 4
            if orig_target_byte in addr_map:
                new_target_byte = addr_map[orig_target_byte]
                new_target_word = new_target_byte // 4
                if op == 2:
                    word = encode_j(new_target_word)
                elif op == 3:
                    word = encode_jal(new_target_word)

        padded.append(word)
        # Add NOPs after register-writing instructions, but NOT after:
        # - NOPs (already padding)
        # - Branches (BEQ, BNE, etc.) — must not overwrite branch_pending
        # - Jumps (J, JAL) — must not overwrite branch_pending
        # - SYSCALL (op=0, fn=12) — no register write
        op = decode_op(word)
        fn = word & 0x3F
        is_syscall = (op == 0 and fn == 12)
        is_jr_jalr = (op == 0 and fn in (8, 9))  # JR, JALR
        if (not is_nop(word) and not is_branch(word) and not is_jump(word)
                and not is_syscall and not is_jr_jalr):
            for _ in range(NOP_COUNT):
                padded.append(0)  # NOP

    return padded, comments, addr_map

def main():
    if len(sys.argv) < 2:
        print("Usage: python3 pad-hex-for-pipeline.py input.hex", file=sys.stderr)
        sys.exit(1)

    input_file = sys.argv[1]
    padded, comments, addr_map = pad_hex(input_file)

    # Extract expected output from comments
    expected = ""
    for c in comments:
        m = re.search(r'Expected output:\s*(.*)', c)
        if m:
            expected = m.group(1).strip()

    # Print header
    base = input_file.split('/')[-1].replace('.hex', '')
    print(f"// {base}-pipeline.hex — pipeline-safe with {NOP_COUNT}-NOP padding")
    print(f"// Expected output: {expected}")
    print(f"// Auto-generated from {base}.hex by pad-hex-for-pipeline.py")
    print(f"//")

    # Print instructions
    for word in padded:
        print(f"{word:08X}")

if __name__ == '__main__':
    main()
