# MipsSeq Redesign

## Process Body

```
begin
    init;
    RESET ?;
    *[ instr := imem[pc >> 2];
       execute(instr);
       [ in_delay_slot -> pc := branch_target
       [] else -> pc := (pc + 4) & MASK
       ]
    ]
end
```

## Ports

One port only:

```
-RESET : port channel
```

No data on RESET — just synchronization.  No Result port.
No LoadAddr/LoadData ports.

## Memory

Both instruction and data memory are internal arrays:

```
var
    imem : array [0..IMEM_SIZE - 1] of word;
    mem  : dmem_t;
```

`init` loads `program.hex` into `imem` via `readHexInts`.
Data memory starts zeroed.

## State

```
var
    reg            : regfile_t;
    mem            : dmem_t;
    imem           : array [0..IMEM_SIZE - 1] of word;
    pc             : addr;
    hi, lo         : word;
    cp0            : cp0_t;
    branch_pending : bool;
    branch_target  : addr;
    in_delay_slot  : bool;
    instr          : word;
    exc_code       : exception_enum;
```

## Procedures

All in MipsExecute.  MipsSeq calls them; does not inline.

### `init`

Loads `program.hex` into `imem`.  Zeroes `pc`, `hi`, `lo`,
`branch_pending`.  Sets `reg[0] := 0`.

### `execute(instr)`

Decodes `instr`, dispatches on opcode class:

- R-type ALU → `exec_rtype`
- R-type multiply/divide → `exec_multiply`, `exec_divide`
- R-type JR/JALR → sets `branch_pending`, `branch_target`
- R-type MFHI/MFLO → register move
- R-type SYSCALL → dispatches on `reg[2]`:
  - `$v0 = 1` → `print(reg[4])` (print_int)
  - `$v0 = 11` → `print(reg[4])` (print_char, as ASCII)
  - `$v0 = 10` → `RESET ?` (halt — blocks)
- Branch → `exec_branch`, sets `branch_pending` if taken
- Jump → `exec_jump`, sets `branch_pending`
- Load → `exec_load` (reads from `mem`)
- Store → `exec_store` (writes to `mem`)
- I-type ALU → `exec_itype`
- CP0 → `exec_cop0`
- Illegal → sets `exc_code`

`execute` is a procedure except for the SYSCALL path which
does `print(...)` and `RESET ?` — these are communication
actions and must be in the process body or a task.

### Factoring SYSCALL

Since `print` and `RESET ?` are communication, the SYSCALL
dispatch cannot be inside a pure procedure.  Options:

A) SYSCALL is a task (inlined, can communicate)
B) `execute` sets flags (`syscall_pending`, `syscall_type`,
   `syscall_value`), the loop body handles the communication
C) The SYSCALL dispatch stays in the loop body as a special
   case after `execute` returns

Option B keeps the loop clean:

```
    *[ instr := imem[pc >> 2];
       execute(instr);
       [ syscall_pending ->
           [ syscall_num = 1  -> print(syscall_arg)
           [] syscall_num = 11 -> print(syscall_arg)
           [] syscall_num = 10 -> RESET ?
           ]
       [] else -> skip
       ];
       [ exc_code # EXC_NONE ->
           handle_exception(exc_code, pc, in_delay_slot)
       [] else -> skip
       ];
       [ in_delay_slot -> pc := branch_target
       [] else -> pc := (pc + 4) & MASK
       ]
    ]
```

## Delay Slots

Follows MIPS I exactly.  When a branch or jump is taken,
`branch_pending := true` and `branch_target` is set.  The
next instruction (at `pc + 4`) executes normally — this is
the delay slot.  After the delay slot, `pc := branch_target`.

The delay slot bookkeeping is at the TOP of each iteration
(before fetch), matching MipsSeq's current implementation.
But since `execute` is now a procedure that sets
`branch_pending`/`branch_target`, the bookkeeping moves
to just before the fetch:

```
    *[ in_delay_slot := branch_pending;
       [ branch_pending -> branch_pending := false
       [] else -> skip
       ];
       instr := imem[pc >> 2];
       execute(instr);
       ...
       [ in_delay_slot -> pc := branch_target
       [] else -> pc := (pc + 4) & MASK
       ]
    ]
```

## Instruction Coverage — ALL MIPS I Instructions

The procedures in MipsExecute MUST cover EVERY MIPS I
instruction.  No exceptions.  No "we'll add it later."
If it's in the MIPS I ISA, it must be implemented.

### R-type (opcode 0, funct field)

| Funct | Mnemonic | Procedure |
|-------|----------|-----------|
| 0x00 | SLL | exec_rtype |
| 0x02 | SRL | exec_rtype |
| 0x03 | SRA | exec_rtype |
| 0x04 | SLLV | exec_rtype |
| 0x06 | SRLV | exec_rtype |
| 0x07 | SRAV | exec_rtype |
| 0x08 | JR | exec_rtype (sets branch_pending) |
| 0x09 | JALR | exec_rtype (sets branch_pending, link) |
| 0x0C | SYSCALL | loop body (communication) |
| 0x0D | BREAK | exec_rtype (sets exc_code) |
| 0x10 | MFHI | exec_rtype |
| 0x12 | MFLO | exec_rtype |
| 0x18 | MULT | exec_multiply |
| 0x19 | MULTU | exec_multiply |
| 0x1A | DIV | exec_divide |
| 0x1B | DIVU | exec_divide |
| 0x20 | ADD | exec_rtype |
| 0x21 | ADDU | exec_rtype |
| 0x22 | SUB | exec_rtype |
| 0x23 | SUBU | exec_rtype |
| 0x24 | AND | exec_rtype |
| 0x25 | OR | exec_rtype |
| 0x26 | XOR | exec_rtype |
| 0x27 | NOR | exec_rtype |
| 0x2A | SLT | exec_rtype |
| 0x2B | SLTU | exec_rtype |

### I-type

| Opcode | Mnemonic | Procedure |
|--------|----------|-----------|
| 0x01 | REGIMM (BLTZ/BGEZ/BLTZAL/BGEZAL) | exec_branch |
| 0x04 | BEQ | exec_branch |
| 0x05 | BNE | exec_branch |
| 0x06 | BLEZ | exec_branch |
| 0x07 | BGTZ | exec_branch |
| 0x08 | ADDI | exec_itype |
| 0x09 | ADDIU | exec_itype |
| 0x0A | SLTI | exec_itype |
| 0x0B | SLTIU | exec_itype |
| 0x0C | ANDI | exec_itype |
| 0x0D | ORI | exec_itype |
| 0x0E | XORI | exec_itype |
| 0x0F | LUI | exec_itype |
| 0x20 | LB | exec_load |
| 0x21 | LH | exec_load |
| 0x23 | LW | exec_load |
| 0x24 | LBU | exec_load |
| 0x25 | LHU | exec_load |
| 0x28 | SB | exec_store |
| 0x29 | SH | exec_store |
| 0x2B | SW | exec_store |

### J-type

| Opcode | Mnemonic | Procedure |
|--------|----------|-----------|
| 0x02 | J | exec_jump |
| 0x03 | JAL | exec_jump |

### CP0

| Encoding | Mnemonic | Procedure |
|----------|----------|-----------|
| rs=0 | MFC0 | exec_cop0 |
| rs=4 | MTC0 | exec_cop0 |
| fn=16 | RFE | exec_cop0 |

Every instruction in these tables MUST be implemented in the
corresponding procedure.  Missing instructions are bugs.

## Acceptance Test: Complete ISA Coverage

An acceptance test must exist for EVERY instruction in the
tables above.  Each test:

1. Sets up operands
2. Executes the instruction
3. Verifies the result via print

The existing 50-test acceptance suite covers most ALU and
branch instructions but is MISSING:

- REGIMM: BLTZ, BGEZ, BLTZAL, BGEZAL
- ADDI (with overflow)
- SUB (with overflow)
- BREAK
- LB, LH, LBU, LHU (byte/halfword loads)
- SB, SH (byte/halfword stores)
- CP0: MFC0, MTC0, RFE
- MULT (signed, negative operands)
- DIV (signed, negative operands)
- JALR (with non-$ra dest)
- Delay slot after EVERY branch/jump type

An agent must design and implement these missing tests.
The target is one test per instruction, plus edge cases
for signed operations, overflow, and delay slots.

## What Changes From Current MipsSeq

1. Remove LoadAddr/LoadData ports — internal imem array
2. Remove Result port — use `print()` builtin
3. Add RESET port — synchronization only
4. Factor all inlined code into MipsExecute procedures:
   - MULT/MULTU → `exec_multiply`
   - DIV/DIVU → `exec_divide`
   - JR/JALR → part of `exec_rtype` or separate
   - MFHI/MFLO → part of `exec_rtype` or separate
   - CP0 → `exec_cop0`
5. SYSCALL communication in loop body, not procedure
6. `var`-`begin`-`end` blocks per M3 style
7. `init` procedure loads program.hex

## What Does NOT Change

- MipsTypes.cast3 — types, opcodes, enums
- ArithOps.cast3 — arithmetic helpers
- MipsExecute.cast3 — procedures (extended with new ones)
- Delay slot semantics
- Exception handling
- Instruction set coverage
