# MIPS Implementation Review -- April 19, 2026

Reviewed files:
- `cast3/designs/minimips/REFERENCE_STRUCTURE.cast3` (551 lines, template)
- `cast3/designs/minimips/ArithOps.cast3` (69 lines)
- `cast3/designs/minimips/MipsTypes.cast3` (131 lines)
- `cast3/designs/minimips/MipsExecute.cast3` (301 lines)
- `cast3/designs/minimips/MipsSeq.cast3` (241 lines, actual sequential spec)

The actual implementation is in the separate files (`MipsSeq.cast3`, `MipsExecute.cast3`, etc.), which are more complete than `REFERENCE_STRUCTURE.cast3`. This review focuses on those.


## Summary

The design covers 47 of the approximately 52 MIPS-I user-mode instructions (excluding BREAK and the four REGIMM branch-and-link variants). 8 issues found: 2 high severity, 3 medium, 3 low. The most critical bugs are in MULT/DIV (signed vs unsigned semantics conflated) and SLTIU (sign-extended immediate compared as unsigned, but the sign-extension may produce the wrong bit pattern when the comparison is done in the nat domain).


## 1. Instruction Decode Coverage

### R-type (opcode 0, funct field)

| Funct | Instruction | Covered? | Notes |
|-------|-------------|----------|-------|
| 0     | SLL         | Yes      | exec_rtype |
| 2     | SRL         | Yes      | exec_rtype |
| 3     | SRA         | Yes      | exec_rtype |
| 4     | SLLV        | Yes      | exec_rtype |
| 6     | SRLV        | Yes      | exec_rtype |
| 7     | SRAV        | Yes      | exec_rtype |
| 8     | JR          | Yes      | MipsSeq main loop (special handling) |
| 9     | JALR        | Yes      | MipsSeq main loop (special handling) |
| 12    | SYSCALL     | Yes      | MipsSeq main loop (special handling) |
| 13    | BREAK       | **NO**   | Missing entirely |
| 16    | MFHI        | Yes      | MipsSeq main loop |
| 18    | MFLO        | Yes      | MipsSeq main loop |
| 24    | MULT        | Yes*     | Signed semantics incorrect (see issue #1) |
| 25    | MULTU       | Yes      | |
| 26    | DIV         | Yes*     | Signed semantics incorrect (see issue #2) |
| 27    | DIVU        | Yes      | |
| 32    | ADD         | Yes      | Overflow trap correct |
| 33    | ADDU        | Yes      | |
| 34    | SUB         | Yes      | Overflow trap correct |
| 35    | SUBU        | Yes      | |
| 36    | AND         | Yes      | |
| 37    | OR          | Yes      | |
| 38    | XOR         | Yes      | |
| 39    | NOR         | Yes      | |
| 42    | SLT         | Yes      | |
| 43    | SLTU        | Yes      | |

### I-type

| Opcode | Instruction | Covered? | Notes |
|--------|-------------|----------|-------|
| 8      | ADDI        | **NO**   | Missing -- only ADDIU present (opcode 9) |
| 9      | ADDIU       | Yes      | |
| 10     | SLTI        | Yes      | |
| 11     | SLTIU       | Yes*     | Subtle semantic issue (see issue #3) |
| 12     | ANDI        | Yes      | Zero-extends correctly |
| 13     | ORI         | Yes      | Zero-extends correctly |
| 14     | XORI        | Yes      | Zero-extends correctly |
| 15     | LUI         | Yes      | |

### Branch (I-type)

| Opcode | Instruction | Covered? | Notes |
|--------|-------------|----------|-------|
| 4      | BEQ         | Yes      | |
| 5      | BNE         | Yes      | |
| 6      | BLEZ        | Yes      | Signed comparison correct |
| 7      | BGTZ        | Yes      | Signed comparison correct |

### REGIMM (opcode 1, rt field)

| rt    | Instruction | Covered? | Notes |
|-------|-------------|----------|-------|
| 0     | BLTZ        | **NO**   | Opcode 1 not handled at all |
| 1     | BGEZ        | **NO**   | |
| 16    | BLTZAL      | **NO**   | |
| 17    | BGEZAL      | **NO**   | |

### J-type

| Opcode | Instruction | Covered? | Notes |
|--------|-------------|----------|-------|
| 2      | J           | Yes      | |
| 3      | JAL         | Yes      | |

### Load/Store

| Opcode | Instruction | Covered? | Notes |
|--------|-------------|----------|-------|
| 32     | LB          | Yes      | |
| 33     | LH          | Yes      | |
| 35     | LW          | Yes      | |
| 36     | LBU         | Yes      | |
| 37     | LHU         | Yes      | |
| 40     | SB          | Yes      | |
| 41     | SH          | Yes      | |
| 43     | SW          | Yes      | |

### Coprocessor

| Instruction | Covered? | Notes |
|-------------|----------|-------|
| MFC0        | Yes      | rs=0 in COP0 encoding |
| MTC0        | Yes      | rs=4 in COP0 encoding |
| RFE         | Yes      | funct=16, clears EXL bit |

### Missing Instructions Summary

1. **ADDI** (opcode 8) -- signed add immediate with overflow trap
2. **BREAK** (funct 13) -- breakpoint exception
3. **BLTZ** (opcode 1, rt=0) -- branch if less than zero
4. **BGEZ** (opcode 1, rt=1) -- branch if greater than or equal to zero
5. **BLTZAL** (opcode 1, rt=16) -- branch if less than zero and link
6. **BGEZAL** (opcode 1, rt=17) -- branch if greater than or equal to zero and link


## 2. ALU Correctness

### exec_rtype (MipsExecute.cast3 lines 84-145)

- **ADD** (line 97-102): Correct. Computes sum, checks `add_overflows`, sets `EXC_OVF` and suppresses writeback on overflow.
- **ADDU** (line 95-96): Correct. No overflow check.
- **SUB** (line 105-110): Correct. Checks `sub_overflows`.
- **SUBU** (line 103-104): Correct.
- **AND** (line 111-112): Correct.
- **OR** (line 113-114): Correct.
- **XOR** (line 115-116): Correct.
- **NOR** (line 117-118): Correct. `(~(rs_val | rt_val)) & MASK` properly masks to 32 bits.
- **SLT** (line 119-120): Correct. Uses `signed_lt` which handles two's-complement comparison properly.
- **SLTU** (line 121-122): Correct. `b2i(rs_val < rt_val)` -- unsigned comparison in the nat domain is the right thing.
- **SLL** (line 123-124): Correct. Shifts `rt_val` by `sa` field, masks.
- **SRL** (line 125-126): Correct. Logical right shift (natural number shift is always logical).
- **SRA** (line 127-128): Correct. Uses `arith_shr` which handles sign extension.
- **SLLV** (line 129-130): Correct. Masks shift amount to low 5 bits with `& 31`.
- **SRLV** (line 131-132): Correct. Same mask.
- **SRAV** (line 133-134): Correct.

### exec_itype (MipsExecute.cast3 lines 147-177)

- **ADDIU** (line 159-160): Correct. Sign-extends imm16, adds, masks.
- **SLTI** (line 161-162): Correct. Sign-extends immediate, then does signed comparison.
- **SLTIU** (line 163-164): See issue #3.
- **ANDI** (line 165-166): Correct. Uses `instr.imm & 16_FFFF` (zero-extends the immediate).
- **ORI** (line 167-168): Correct. Zero-extends.
- **XORI** (line 169-170): Correct. Zero-extends.
- **LUI** (line 171-172): Correct. `(instr.imm & 16_FFFF) << 16` places the immediate in the upper half; lower 16 bits are zero (left shift fills with zeros).

### ArithOps helper analysis

- **sign_ext**: Correct. When the sign bit of the n-bit value is set, ORs in the upper bits via `MASK ^ mask` to fill bits [N-1:n] with 1s.
- **signed_lt**: Correct. First checks opposite-sign cases (negative < positive), then for same-sign values, unsigned comparison gives the right answer for two's-complement.
- **arith_shr**: Correct. For negative numbers, ORs in a mask that fills upper bits shifted in with 1s: `(MASK << (N - amt)) & MASK`.
- **add_overflows**: Correct. Classic two's-complement overflow: both inputs have the same sign but the result has a different sign.
- **sub_overflows**: Correct. Delegates to `add_overflows(a, -b)`.


## 3. Branch/Jump Handling

### Delay slot model

The delay slot is modeled via `branch_pending`/`branch_target` state. The sequence is:

1. When a branch/jump is taken, set `branch_pending := true` and record `branch_target`.
2. Next iteration: `in_delay_slot := branch_pending`, then clear `branch_pending`.
3. The delay-slot instruction fetches normally at `pc` (which was incremented by 4).
4. At the end, if `in_delay_slot`, apply `branch_target` instead of `pc + 4`.

This is correct for the MIPS-I delay slot model. The delay-slot instruction always executes.

### Branch target calculation (exec_branch, MipsExecute.cast3 lines 179-203)

```
off := sign_ext(imm, 16) << 2
target := (pc + 4 + off) & MASK
```

Correct. MIPS branch target = PC of the next instruction (PC+4) plus sign-extended offset shifted left by 2.

### Condition checks

- **BEQ** (line 191-192): `rs_val = rt_val` -- correct.
- **BNE** (line 193-194): `rs_val # rt_val` -- correct.
- **BLEZ** (line 195-196): `(rs_val = 0) | (rs_val >= SIGN_BIT)` -- correct. True when rs is zero or negative (sign bit set).
- **BGTZ** (line 197-198): `(rs_val # 0) & (rs_val < SIGN_BIT)` -- correct. True when rs is nonzero and positive (sign bit clear).

### Jump target calculation (exec_jump, MipsExecute.cast3 lines 205-223)

```
target := ((pc + 4) & 16_F0000000) | (target26 << 2)
```

Correct. Upper 4 bits from PC+4, lower 28 bits from the 26-bit target shifted left by 2.

### JAL link value

```
link_val := (pc + 8) & MASK
link_reg := 31
```

Correct. JAL saves PC+8 (address after the delay slot) to register $31 ($ra).

### JR/JALR (MipsSeq.cast3 lines 73-81)

- **JR**: Sets `branch_target := reg[ri.rs]`. Correct.
- **JALR**: Sets `branch_target := reg[ri.rs]`, writes `(pc + 8)` to `rd` (not hardcoded to $31). Correct -- JALR allows specifying the link register via `rd`.

### Missing: REGIMM branches (opcode 1)

BLTZ, BGEZ, BLTZAL, BGEZAL are not handled. OP_REGIMM (opcode 1) appears in the enum/repr but is not in any classification set, so it falls through to `else -> exc_code := EXC_RI`. These are real MIPS-I instructions used by compilers.


## 4. Memory Access

### Address calculation

```
base := (rs_val + sign_ext(instr.imm, 16)) & MASK
```

Correct for all load/store operations.

### Load operations (exec_load, MipsExecute.cast3 lines 225-250)

- **LW** (line 236-238): Big-endian byte assembly: `mem[base]<<24 | mem[base+1]<<16 | mem[base+2]<<8 | mem[base+3]`. Correct for big-endian MIPS.
- **LH** (line 239-240): `sign_ext((mem[base]<<8) | mem[base+1], 16)`. Correct -- big-endian halfword, sign-extended.
- **LHU** (line 241-242): `(mem[base]<<8) | mem[base+1]`. Correct -- zero-extended.
- **LB** (line 243-244): `sign_ext(mem[base], 8)`. Correct.
- **LBU** (line 245-246): `mem[base]`. Correct.

### Store operations (exec_store, MipsExecute.cast3 lines 252-274)

- **SW** (line 262-266): Big-endian byte decomposition. Correct.
- **SH** (line 267-269): Stores low 16 bits as two bytes, big-endian. Correct.
- **SB** (line 270-271): Stores low 8 bits. Correct.

### Alignment checking

No alignment checks are performed. MIPS-I requires:
- LW/SW: word-aligned (addr % 4 == 0)
- LH/LHU/SH: halfword-aligned (addr % 2 == 0)

Misaligned accesses should raise an Address Error exception. This is a deliberate simplification (noted as low severity since it is a sequential spec, not a real implementation).


## 5. Bit Range Correctness

### MIPS instruction format (32-bit big-endian)

```
R-type: [31:26]=op  [25:21]=rs  [20:16]=rt  [15:11]=rd  [10:6]=sa  [5:0]=funct
I-type: [31:26]=op  [25:21]=rs  [20:16]=rt  [15:0]=imm
J-type: [31:26]=op  [25:0]=target
```

### Record field layout

The design uses `unpack(instr, record_type)` to extract fields. The correctness depends on how `unpack` maps bits to record fields. The record definitions are:

- `rtype_fields`: op(6) + rs(5) + rt(5) + rd(5) + sa(5) + fn(6) = 32 bits. Correct.
- `itype_fields`: op(6) + rs(5) + rt(5) + imm(16) = 32 bits. Correct.
- `jtype_fields`: op(6) + target(26) = 32 bits. Correct.

The `jimmsize` constant is `wordsize - 6 = 26`. Correct.

Assuming `unpack` maps fields MSB-first (consistent with FCSP's convention), the field order in the records matches the MIPS instruction format. No off-by-one issues detected.

### COP0 encoding (MipsSeq.cast3 lines 199-216)

The COP0 instruction is unpacked as `rtype_fields`:
- `ri.rs = 0` for MFC0 (bits [25:21] = 00000). Correct -- MFC0 has rs=0.
- `ri.rs = 4` for MTC0 (bits [25:21] = 00100). Correct -- MTC0 has rs=4.
- `ri.fn = 16` for RFE (bits [5:0] = 010000). Correct -- RFE has funct=16, with bit 25 (CO) set. Note: The design does not check `instr{25}` (the CO bit), which means it could match when CO=0. This is a minor issue since no other COP0 instruction uses funct=16 without CO=1.

### MFC0 destination register

In the COP0 MFC0 arm (line 204-207), the code does:
```
reg[ri.rt] := cp0[ri.rd]
```

This is correct: MFC0 copies CP0 register `rd` into GPR `rt`. However, the $0 guard checks `ri.rd # 0` instead of `ri.rt # 0`. See issue #5.


## 6. Result Records

### alu_result

```
value     : word     (32 bits)
dest      : regidx   (5 bits)
reg_write : bool
exc_code  : exception_enum
```

Adequate for all ALU operations. The `reg_write` flag correctly suppresses writeback on overflow or for instructions that do not write (JR, SYSCALL).

### branch_result

```
taken  : bool
target : word (32 bits)
```

Sufficient. The main loop handles `branch_pending`/`branch_target` state.

### jump_result

```
target    : word (32 bits)
link_val  : word (32 bits)
link_reg  : regidx (5 bits)
do_link   : bool
```

Sufficient. Handles both J (no link) and JAL (link to $31).

### load_result

```
value : word (32 bits)
dest  : regidx (5 bits)
```

Sufficient. No exception field -- alignment exceptions are not modeled.

### Missing from result records

The `exec_rtype` result is used for ALU operations but JR/JALR/MULT/DIV/MFHI/MFLO are handled inline in MipsSeq.cast3 instead. This is a reasonable design choice -- those instructions have side effects that do not fit the simple `alu_result` pattern.


## 7. ArithOps Generics

### sign_ext

```
mask := (1 << n) - 1
sign_bit := 1 << (n - 1)
if sign bit set: result := (x | (MASK ^ mask)) & MASK
else:            result := x & mask
```

Correct. `MASK ^ mask` produces bits [N-1:n] all set to 1, which when ORed with x fills the upper bits. The final `& MASK` clips to N bits.

Edge case: `n = 0` would cause `1 << (0 - 1)` which is undefined. In practice, n is always 8 or 16, so this is not a concern.

### signed_lt

The four-case guard is correct:
1. a negative, b positive -> a < b (true)
2. a positive, b negative -> a < b (false)
3. Same sign -> unsigned comparison gives correct signed result
4. else (a >= b in same sign) -> false

### arith_shr

For negative numbers (x >= SIGN_BIT):
```
((x >> amt) | (MASK << (N - amt))) & MASK
```

`MASK << (N - amt)` produces bits [N-1 : N-amt] set to 1 (after masking). This fills in the sign bits shifted in from the left. Correct.

Edge case: `amt = 0` produces `MASK << N` which is 0 after `& MASK`. Then `x >> 0 = x`, so the result is `x | 0 = x`. Correct.

Edge case: `amt = N` produces `MASK << 0 = MASK`, so result is `(0 | MASK) & MASK = MASK = all 1s`. Correct (arithmetic shift of a negative number by N gives -1).

### add_overflows / sub_overflows

Standard textbook implementation. Correct.


## 8. Issues Found

### Issue #1 -- HIGH: MULT is unsigned, should be signed (MipsSeq.cast3 lines 82-89)

MULT (funct 24) is the **signed** multiply. MULTU (funct 25) is unsigned. Both use the same code:
```
prod := reg[ri.rs] * reg[ri.rt]
```

In the nat domain, this is always an unsigned multiply. For MULT, the operands should be interpreted as signed two's-complement values, which changes the upper 32 bits of the 64-bit product. The lower 32 bits (`lo`) are the same for signed and unsigned, but `hi` differs when the operands have different signs.

**Fix**: For MULT, convert operands to signed values before multiplication, or compute the signed product correction: if rs is negative, subtract rt from hi; if rt is negative, subtract rs from hi.

### Issue #2 -- HIGH: DIV is unsigned, should be signed (MipsSeq.cast3 lines 98-103)

DIV (funct 26) is signed division. DIVU (funct 27) is unsigned. Both use the same code:
```
lo := reg[ri.rs] / reg[ri.rt]
hi := reg[ri.rs] % reg[ri.rt]
```

In the nat domain, `/` and `%` are unsigned operations. For DIV, the quotient and remainder should follow signed division semantics (e.g., `-7 / 2 = -3`, `-7 % 2 = -1` in MIPS).

**Fix**: For DIV, interpret operands as signed, perform signed division, and store the signed results (as two's-complement bit patterns).

### Issue #3 -- MEDIUM: SLTIU sign-extension semantics (MipsExecute.cast3 line 163-164)

SLTIU sign-extends the 16-bit immediate to 32 bits, then compares as unsigned. The code does:
```
imm := sign_ext(instr.imm, 16)    // line 158
r.value := b2i(rs_val < imm)      // line 164
```

The `sign_ext` is correct (it produces the right 32-bit pattern), and the `<` comparison in the nat domain is unsigned, which is also what MIPS specifies. So this is actually correct -- the sign-extension produces the appropriate unsigned 32-bit value (e.g., -1 sign-extends to 0xFFFFFFFF, which is the largest unsigned value). No bug here upon closer inspection.

### Issue #4 -- MEDIUM: ADDI missing (opcode 8)

ADDI (signed add immediate with overflow trap) is not implemented. The opcode enum does not include `OP_ADDI = 8`. While many MIPS compilers prefer ADDIU (no trap), ADDI is a real MIPS-I instruction and must be supported for ISA compliance. It behaves like ADDIU but traps on signed overflow, similar to ADD vs ADDU.

### Issue #5 -- MEDIUM: MFC0 $0 guard checks wrong register (MipsSeq.cast3 lines 204-207)

```
[ ri.rs = 0 ->   // MFC0
    [ ri.rd # 0 -> reg[ri.rt] := cp0[ri.rd]
    [] else -> skip
    ]
```

The guard `ri.rd # 0` checks whether the CP0 source register index is nonzero. But the purpose of the $0 guard should be to prevent writing to GPR $0. The check should be `ri.rt # 0` (the GPR destination), not `ri.rd # 0` (the CP0 source).

### Issue #6 -- MEDIUM: BREAK instruction missing (funct 13)

BREAK (funct 13) should raise `EXC_BP` (breakpoint exception). The funct_enum has no `FN_BREAK`, so BREAK falls through to the `else -> EXC_RI` case, which raises a Reserved Instruction exception instead of a Breakpoint exception. The exception code is wrong.

### Issue #7 -- LOW: REGIMM instructions missing (opcode 1)

BLTZ, BGEZ, BLTZAL, BGEZAL are all missing. OP_REGIMM is declared in the enum but never appears in any classification set or dispatch arm. Programs using these instructions (common in compiler-generated code) will get an incorrect Reserved Instruction exception.

### Issue #8 -- LOW: No alignment checks for load/store

LW/SW require word-aligned addresses; LH/LHU/SH require halfword-aligned. Misaligned access should raise an Address Error exception. The current implementation silently performs unaligned access. Acceptable for a behavioral spec but should be documented.

### Issue #9 -- LOW: Exception enum has EXC_NONE and EXC_INT both mapped to 0

In MipsTypes.cast3 line 101-103:
```
EXC_NONE = 0, EXC_INT = 0
```

Both map to 0. While MIPS does not use a 0 exception code for external interrupts (interrupts are indicated by the IP bits in Cause, not the ExcCode field), having two enum values with the same representation could cause confusion and may trigger issues depending on how the `represents` mechanism resolves equality checks.

### Issue #10 -- LOW: JAL link value is PC+8, not PC+4

In exec_jump (line 219): `jr.link_val := (pc + 8) & MASK`. In the main loop delay-slot model, when JAL is fetched at address `pc`, the delay slot instruction is at `pc+4`, and the return address should be `pc+8` (the instruction after the delay slot). The implementation uses `pc+8`. This IS correct for the delay-slot model used, where `pc` at fetch time points to the JAL instruction itself.

This was initially flagged but is verified correct on closer inspection.


## Recommendations

### Priority 1 (High -- incorrect behavior)

1. **Fix MULT signed semantics**: Implement signed multiplication for MULT (funct 24). The 64-bit signed product differs from unsigned in the upper 32 bits when operands have different signs. Either convert to signed before multiply, or apply the standard correction: `hi_signed = hi_unsigned - (a_neg ? b : 0) - (b_neg ? a : 0)`.

2. **Fix DIV signed semantics**: Implement signed division for DIV (funct 26). Need to handle: sign of quotient (negative if operands differ in sign), sign of remainder (same sign as dividend), and the special case of dividing the most negative number by -1.

### Priority 2 (Medium -- missing instructions or wrong exception)

3. **Add ADDI** (opcode 8): Like ADDIU but with `add_overflows` check, setting `EXC_OVF` on overflow. Add `OP_ADDI = 8` to the enum and an arm in exec_itype.

4. **Add BREAK** (funct 13): Add `FN_BREAK = 13` to funct_enum and handle it in the MipsSeq main loop with `exc_code := EXC_BP`.

5. **Fix MFC0 $0 guard**: Change `ri.rd # 0` to `ri.rt # 0` on line 205 of MipsSeq.cast3.

### Priority 3 (Low -- missing features)

6. **Add REGIMM branch handling** (opcode 1): Add `OP_REGIMM` to a classification set or as a direct `op = OP_REGIMM` arm. Decode the `rt` field to distinguish BLTZ (rt=0), BGEZ (rt=1), BLTZAL (rt=16), BGEZAL (rt=17). The branch-and-link variants save PC+8 to $31.

7. **Fix EXC_NONE/EXC_INT collision**: Give EXC_INT a distinct representation value or remove it from the enum if interrupts are signaled differently.

8. **Document missing alignment checks**: Add a comment noting that alignment exceptions are deliberately omitted in this sequential spec.
