# Study — Porting MIPS Spec to RISC-V (RV32I)

**Date:** April 16, 2026
**Author:** Agent B
**Task:** T7 — feasibility of an RV32I port of the existing MIPS R3000
specification

## Executive Summary

Porting `mips_seq.cast3` to an RV32I spec is **structurally
straightforward** — roughly 40% direct reuse, 40% parallel rewrite
(same control-flow shape, different bit decoding), and 20% new
(CSR file, reshaped immediate reconstruction for B/J formats,
trap handling).  Estimated effort: **2–3 weeks** for a working
`rv32i_seq.cast3` + test harness + 6–8 hex benchmarks.

RV32I's simpler architecture (no branch delay slot, no load delay,
no MULT/DIV in base, no HI/LO registers, uniform 32-bit encoding)
*removes* several complexities from the MIPS version.  The main new
complexity is **immediate reconstruction** for B and J formats,
which scramble their bits to save encoding space.

**Recommendation:** Add RV32I as an **additional** target alongside
MIPS, not a replacement.  Having two ISA specs demonstrates the
language's generality and provides cross-validation for the compiler.

---

## 1. Existing MIPS spec

| Asset | Location | Lines |
|---|---|---|
| Sequential R3000 spec (CHP-3) | `cast3/designs/minimips/mips_seq.cast3` | 676 |
| Same (CSP / FCSP) | `csp/mips/mips_seq.csp` | ~420 |
| 5-stage pipeline | `cast3/designs/minimips/pipeline/` | 8 files |
| Parsed sexp | `cast3/cast3c/tests/mips-seq.sexp` | 378 |
| Hex toolchain | `csp/mips/mips2hex.sh` | ~80 |
| Hex test corpus | `cast3/tests/interp/hex/` | 16 files |
| Test harness | `cast3/cast3c/tests/run-all-mips.sh` | ~220 |
| Pass rate | 6/7 MIPS hex tests pass through cast3c | — |

The spec covers the **MIPS I integer subset** (~50 instructions):
R-type arithmetic, I-type arithmetic, J-type jumps, loads, stores,
branches, SYSCALL/BREAK, MULT/DIV/HI/LO, and CP0 (MFC0/MTC0/RFE).
Architectural features: 1-instruction branch delay slot, precise
exceptions via CP0, 32 GPRs with $0 hardwired zero.

---

## 2. RV32I overview

### Instruction count

RV32I base is **47 instructions**:

| Category | Count | Instructions |
|---|---|---|
| LUI / AUIPC | 2 | LUI, AUIPC |
| Jumps | 2 | JAL, JALR |
| Branches | 6 | BEQ, BNE, BLT, BGE, BLTU, BGEU |
| Loads | 5 | LB, LH, LW, LBU, LHU |
| Stores | 3 | SB, SH, SW |
| I-type ALU | 9 | ADDI, SLTI, SLTIU, XORI, ORI, ANDI, SLLI, SRLI, SRAI |
| R-type ALU | 10 | ADD, SUB, SLL, SLT, SLTU, XOR, SRL, SRA, OR, AND |
| Memory ordering | 2 | FENCE, FENCE.I |
| System | 2 | ECALL, EBREAK |
| CSR | 6 | CSRRW, CSRRS, CSRRC, CSRRWI, CSRRSI, CSRRCI |
| **Total** | **47** | — |

MIPS R3000 subset: ~50.  Near parity in count.  The actual
*complexity* of each instruction is comparable.

### Six encoding formats (vs MIPS's 3)

All RV32I instructions are 32 bits, but the immediate layout differs
per format:

| Format | Used by | Fields (high → low) |
|---|---|---|
| R | R-type ALU | `funct7[31:25] \| rs2[24:20] \| rs1[19:15] \| funct3[14:12] \| rd[11:7] \| opcode[6:0]` |
| I | ADDI, loads, JALR, system | `imm[11:0][31:20] \| rs1[19:15] \| funct3[14:12] \| rd[11:7] \| opcode[6:0]` |
| S | stores | `imm[11:5][31:25] \| rs2[24:20] \| rs1[19:15] \| funct3[14:12] \| imm[4:0][11:7] \| opcode[6:0]` |
| B | branches | `imm[12\|10:5][31:25] \| rs2[24:20] \| rs1[19:15] \| funct3[14:12] \| imm[4:1\|11][11:7] \| opcode[6:0]` |
| U | LUI, AUIPC | `imm[31:12][31:12] \| rd[11:7] \| opcode[6:0]` |
| J | JAL | `imm[20\|10:1\|11\|19:12][31:12] \| rd[11:7] \| opcode[6:0]` |

**Key wrinkles:**
- **B and J formats scramble immediate bits** to minimize multiplexer
  logic in a physical implementation.  Reconstruction requires a
  fixed bit-permutation.  Example: B-type offset bit 11 comes from
  instruction bit 7; bit 12 comes from bit 31; bits 10:5 come from
  31:25; bits 4:1 come from 11:8.  Implicit bit 0 is always 0
  (16-bit branch alignment, though RV32I actually allows 2-byte
  alignment with C extension — for base RV32I, only 4-byte-aligned
  targets are legal).
- **J-type offset bit 12 maps to bit 19** (etc).  Similarly scrambled.
- **All immediates sign-extend to 32 bits.**

In CHP-3, the scramble is one record-unpack per format plus a
sign-extension expression.  Not conceptually hard, but easy to
get wrong.

### Semantic differences from MIPS (R3000)

| Feature | MIPS R3000 | RV32I | Impact on spec |
|---|---|---|---|
| Branch delay slot | 1 instruction | **none** | Simpler PC update |
| Load delay slot | 1 instruction | none (interlock) | Simpler regfile protocol |
| Multiply / divide | MULT, DIV with HI/LO | **not in base RV32I** (M ext) | Remove HI/LO state if RV32I only |
| Jump targets | 26-bit absolute (`JAL`), +delay slot | ±1MB PC-relative (JAL), register+12-bit (JALR) | New PC math |
| Upper immediate | `LUI rt, imm16` loads upper 16 bits | `LUI rd, imm20` loads upper 20 bits | 20-bit slot |
| Link register | `$31 = PC + 8` (after delay slot) | `rd = PC + 4` | Saves differ by 4 |
| System call | SYSCALL instruction (funct=12) | ECALL (opcode 1110011, funct12=0) | Different opcode |
| Exception / trap | CP0 Status/Cause/EPC | mstatus/mcause/mepc CSRs | Different reg set |
| Exception vector | 0x80000180 (or 0x00000180) | mtvec CSR (programmable) | Vector is stored |
| Coprocessor framework | CP0/CP1/CP2/CP3 | CSR space (4096 CSRs) | Unified access |
| TLB | Optional in CP0 | N/A for RV32I (S-mode required) | Omitted both |

**Observation:** RV32I is *simpler* than MIPS R3000 for a reference
spec.  The branch delay slot, HI/LO, MULT/DIV, and delayed loads are
all removed.  The main added complexity is the scrambled B/J
immediates and the CSR access framework.

### Register file
- 32 GPRs `x0..x31`, each 32 bits.
- `x0` hardwired to zero (same as MIPS `$0`).
- Calling convention (ABI): `x1`=ra (return addr), `x2`=sp, `x3`=gp,
  `x4`=tp, `x5-7`=t0-2, `x8-9`=s0-1, `x10-17`=a0-7, `x18-27`=s2-11,
  `x28-31`=t3-6.
- The register file **structure** in the spec is identical to MIPS:
  `var reg : array [0..31] of bits[32]` with `reg[0] = 0` invariant.

### CSR file
- 12-bit CSR index → up to 4096 CSRs (very few implemented).
- Minimum set for a bare-metal spec:
  - `0x300 mstatus` — machine status
  - `0x305 mtvec` — trap vector
  - `0x341 mepc` — exception PC
  - `0x342 mcause` — exception cause
  - `0x343 mtval` — exception value
  - `0x344 mip` — pending interrupts (can stub)
  - `0x304 mie` — interrupt enable (can stub)
- Implementation: `var csr : array [0..4095] of bits[32]` with
  a side-effect-free read dispatch and a restricted-write dispatch.

---

## 3. How much of `mips_seq.cast3` translates?

### Direct reuse (~40%)

| Module | Keeps | Reason |
|---|---|---|
| Register file declaration | `var reg : array [0..31] of bits[32]` | Same shape |
| Data memory | `var mem : array [0..65535] of bits[8]` | Same shape |
| PC register | `var pc : bits[32]` | Same |
| `sign_ext16`, `sign_ext8` | as-is | Still needed for loads (LH/LB sign-extend) |
| `add_overflows`, `sub_overflows` | as-is | RV32I has no exception on overflow, but predicates are still useful |
| `signed_lt`, `arith_shr` | as-is | Same math |
| Main loop structure (fetch→decode→execute→writeback) | skeleton | Same shape |
| Instruction-fetch channel protocol | LoadAddr / LoadData | Same |
| Syscall-result channel | Result | Same (ECALL maps to this) |

### Parallel rewrite (~40%)

| Module | Translates To | Notes |
|---|---|---|
| Opcode enum (MIPS 6-bit `op`) | RV32I 7-bit `opcode[6:0]` | New set of opcodes, different values |
| Function-code enum (MIPS SPECIAL funct) | RV32I funct3 + funct7 split | Two-level dispatch |
| Record `rtype_fields` | `rv_r_fields` | New field layout (funct7/rs2/rs1/funct3/rd/opcode) |
| Record `itype_fields` | `rv_i_fields` | imm[11:0] contiguous |
| Record `jtype_fields` | `rv_s_fields`, `rv_b_fields`, `rv_u_fields`, `rv_j_fields` | Four new record types |
| Branch resolution | Drop delay slot; branch directly | Simpler PC logic |
| Load-hazard protocol | Remove load delay slot | Interlock or just commit |
| SYSCALL → ECALL | Same channel output | Map to existing Result port |

### New (~20%)

| Module | Why |
|---|---|
| B-format immediate reconstruction | Scrambled bits (bit 11 from instr[7], bit 12 from instr[31], etc.) |
| J-format immediate reconstruction | Same scramble issue |
| AUIPC execution | `rd = pc + (imm20 << 12)` — no MIPS analog |
| CSR file + CSRRW/CSRRS/CSRRC dispatch | Replaces CP0 MFC0/MTC0 |
| Trap handling (mstatus/mepc/mtvec) | Replaces CP0 Status/EPC/Cause |
| No HI/LO registers | Remove state |
| No MULT/DIV in base | Remove execution branches (add in M extension later) |
| ECALL→BREAK→trap vector | Replaces SYSCALL mechanism |

### Quantitative translation estimate

| MIPS `mips_seq.cast3` lines | Est. Lines in RV32I port | Reuse type |
|---|---|---|
| 1–200 (types, enums, procedures) | ~180 | ~150 reused, ~30 updated |
| 200–500 (main loop body — decode + execute) | ~350 | ~100 reused shell, ~250 rewritten body |
| 500–676 (memory ops, exceptions) | ~150 | ~80 reused, ~70 rewritten |
| **Total: 676** | **~680** | **~40% reuse, 40% rewrite, 20% new** |

RV32I spec will be roughly the same size — simpler per-instruction but more
instruction variants (6 branches vs MIPS's 4 after factoring).

---

## 4. Toolchain and test-vector generation

### Cross-compilers

Both gcc and LLVM target RV32I cleanly:

| Tool | Install | Invocation |
|---|---|---|
| `riscv32-unknown-elf-gcc` | Homebrew `riscv-tools` or build from `riscv-gnu-toolchain` | `-march=rv32i -mabi=ilp32` |
| Clang | System LLVM (any recent version) | `clang --target=riscv32 -march=rv32i -mabi=ilp32` |
| Assembler | `riscv32-unknown-elf-as` or Clang's integrated | standard |
| objcopy | `riscv32-unknown-elf-objcopy` or `llvm-objcopy` | extract `.text` to binary |
| objdump | `riscv32-unknown-elf-objdump -d` | disassemble |

Local status: `which riscv32-unknown-elf-gcc` probably fails today;
need `brew install riscv-tools` or equivalent.  Clang-based path
works out of the box on any LLVM install.

### Hex generation

Mirror `csp/mips/mips2hex.sh` but with RISC-V tools:

```sh
# Compile
clang --target=riscv32 -march=rv32i -mabi=ilp32 -nostdlib \
      -T rv32i.ld -o test.elf test.c

# Extract .text as raw binary (little-endian)
llvm-objcopy --dump-section .text=text.bin test.elf

# Format as 32-bit hex words, one per line
hexdump -v -e '1/4 "%08x\n"' text.bin > test.hex
```

Linker script `rv32i.ld` places `.text` at `0x00000000` to match
the existing minimips loader protocol.  Data memory at `0x00010000`
or similar.

### Test programs

The existing MIPS test corpus (`trivial.hex`, `arith.hex`,
`branch.hex`, `loop.hex`, `jal.hex`, `memory.hex`, `count10.hex`)
has source in `csp/mips/tests/` (`fibonacci.c`, `collatz.c`,
`count10k.c`, `count100k.c`).  These compile to RV32I unchanged —
the C source is ISA-agnostic.  Rebuilding for RV32I is a
Makefile update.

---

## 5. Hardware availability (for physical validation)

A MIPS R3000 physical board is hard to come by in 2026.  RV32I
hardware is abundant and cheap:

| Board | Core | Price (USD) | RAM | Notes |
|---|---|---|---|---|
| SiFive HiFive1 Rev B | FE310-G002 (RV32IMAC) | $69 | 16 KB | Classic dev board, Arduino-compatible |
| ESP32-C3 | RV32IMC | $5–10 | 400 KB | Dual-purpose Wi-Fi/BT; ships in vast quantities |
| ESP32-C6 | RV32IMAC + Wi-Fi 6 | $10–15 | 512 KB | Modern successor |
| GigaDevice GD32VF103 | Nuclei N200 (RV32IMAC) | $2–5 | 32–128 KB | Longan Nano, Wio Lite RISC-V |
| BL602 / BL702 | RV32IMAFC | $3–5 | — | Pine64 PineCone |
| CH32V003 | RV32EC | $0.20 | 2 KB | Tiny; RV32E (16 regs) rather than RV32I |
| Lichee Tang Nano 20K | FPGA (RV32 softcore) | $30–50 | — | For teaching: load your own softcore |
| VisionFive 2 | JH7110 (RV64GC) | $55 | 2/4/8 GB | Full Linux, but RV64 |
| Milk-V Mars | JH7110 (RV64GC) | $50 | 2/4/8 GB | Full Linux, but RV64 |

**Caveat:** most physical boards implement RV32IMAC (base +
integer multiply/divide + atomics + compressed instructions), not
pure RV32I.  The extra extensions don't *break* a base-I spec —
they just add instructions a base-I spec wouldn't decode.  For
emulating/tracing a purely RV32I workload on RV32IMAC silicon,
the workload just has to avoid M/A/C instructions (easy with
appropriate `-march=rv32i` compiler flag).

The VisionFive 2 and Milk-V Mars run RV64, not RV32.  If a future
RV64I port is wanted, those are Linux-capable dev boards ~$50.

---

## 6. Effort estimate

| Phase | Scope | Days | Notes |
|---|---|---|---|
| 1 | New `rv32i_seq.cast3` skeleton + type declarations | 1 | Adapt from `mips_seq.cast3` |
| 2 | Instruction decode (6 formats, opcode/funct3/funct7 dispatch) | 2 | Parallel to MIPS decode |
| 3 | ALU execute (I-type + R-type, 19 ops) | 1 | Small and parallel to MIPS |
| 4 | Branches and JAL/JALR (with immediate unscrambling) | 2 | Immediate reconstruction is the bulk |
| 5 | Loads and stores | 1 | Reuse MIPS memory ops with width dispatch |
| 6 | LUI and AUIPC | 0.5 | Trivial |
| 7 | CSR file + CSRRW/CSRRS/CSRRC | 1 | ~6 CSRs |
| 8 | ECALL/EBREAK trap handling | 1 | Minimal: vector to mtvec |
| 9 | Test harness adaptation (`run-all-rv32i.sh`) | 1 | Mirror `run-all-mips.sh` |
| 10 | Rebuild test programs with clang `-march=rv32i` | 0.5 | Reuse existing `.c` sources |
| 11 | Debug / first end-to-end test | 2–3 | Typical new-spec bring-up cost |
| 12 | Polish (remaining hex tests, documentation) | 2 | |
| **Total** | | **~15–16 days** | ≈ 2–3 weeks for one agent |

### Risk areas

1. **Immediate unscrambling.** The B and J formats permute bits.
   Easy to get wrong.  Mitigation: write a helper procedure
   `rv_b_imm(instr) : sbits[13]` with exhaustive unit tests
   before wiring into decode.

2. **Endianness.** RISC-V is little-endian by default, matching
   MIPS running in little-endian mode.  Hex files and memory
   ordering should be identical.  Verify against `llvm-objcopy`
   output.

3. **CHP-3 feature gaps surfacing.** The manual-walk study (doc/
   manual-walk-results.md) identified 12 silent-fail cases in
   cast3c.  A few (enum values, bool assign) might surface during
   RV32I bring-up.  Mitigation: build incrementally, test per
   instruction category, use the `bits[32]` everywhere instead of
   enums if enum codegen is fragile.

4. **Bit-field ergonomics.** CHP-3 records produce clean pack/unpack
   code.  RV32I's six formats mean six record types — slightly
   more boilerplate than MIPS's three.  No fundamental problem.

5. **CSR access protocol.** CSRRW "atomically" reads and writes.
   In the sequential spec, this is just two statements in
   sequence; in a pipelined spec, it'd need proper atomic
   guarantees.  Start with sequential.

### Non-risks (vs MIPS)

- **No branch delay slot.**  Removes ~30 lines of FSM
  bookkeeping from MIPS.
- **No load delay slot.**  Removes interlock logic.
- **No MULT/DIV or HI/LO.**  Removes ~50 lines of execute
  logic (push into future M-extension).
- **No CP1/CP2 hooks needed.**  Cleaner architectural surface.

---

## 7. What we gain by porting

1. **Contemporary relevance.**  RV32I is the modern teaching ISA.
   Papers, courses, and open-source designs increasingly target it.
   A MIPS-only demonstrator looks dated in 2026.

2. **Hardware validation path.**  Physical RV32 boards at $5–70
   enable real-silicon regression testing.  MIPS boards are
   essentially museum pieces.

3. **Toolchain maturity.**  gcc and llvm both target RV32I; no
   ELF/hex plumbing has to be invented.  `llvm-objcopy` works
   out of the box.  The existing `mips2hex.sh` (which had an
   `awk strtonum` portability bug fixed in commit 90bcf795a)
   translates to a cleaner `rv32i2hex.sh`.

4. **Cross-validation for cast3c.**  Two independent ISA specs
   running through the same compiler exercise different
   corner cases — a bug that only surfaces in one tells us
   something.

5. **Simpler reference spec.**  No branch delay slot / no load
   delay slot / no HI/LO — the RV32I spec is easier to read and
   verify than the MIPS one.

6. **Extensibility path.**  RV32IM (add multiply/divide),
   RV32IMC (add compressed 16-bit instructions), RV32IMA (add
   atomics), RV32IF (add single-precision float — connects with
   the CP1 study).  Each extension is a clean add-on, unlike
   MIPS's coprocessor-heavy model.

---

## 8. What we lose (or don't gain)

1. **Existing MIPS test corpus.**  7 hex files (`trivial`,
   `arith`, `branch`, `loop`, `jal`, `memory`, `count10`) must
   be regenerated.  Source (`csp/mips/tests/*.c`) is reusable
   if it doesn't use MIPS-specific inline asm.  (Spot check:
   `count10k.c` is plain C; should port clean.)

2. **CP1 integration plan (doc/cp1-study.md) becomes obsolete.**
   Instead: a similar study for the **F extension** (32
   single-precision FP registers + FLW/FSW/FADD.S/FMUL.S/...).
   Much of the F-extension work mirrors CP1 (FP register file,
   rounding mode CSR, exception flags).

3. **Delay slot design exercise.**  Pedagogically, MIPS's
   branch delay slot is a "feature" of classical RISC
   architectures.  RV32I eliminates it as a design lesson.
   Probably a good trade-off, but note it.

4. **Exception model differences.**  MIPS CP0 exception handling
   is a well-documented case study.  RV32I trap mechanism is
   cleaner (single mtvec vector) but less historical.

---

## 9. Recommendation: ADD RV32I, keep MIPS

Rather than replace MIPS with RV32I, **add** RV32I as a second
reference spec.  Rationale:

1. MIPS is already working (6/7 hex tests pass).  Throwing away
   working infrastructure is waste.
2. Having two ISA specs demonstrates language generality and
   provides a regression hedge (if the compiler breaks one but
   not the other, the diff localizes the bug).
3. Porting effort (~2–3 weeks) is bounded and largely parallels
   the MIPS work, not reinventing it.
4. MIPS has institutional value as a historical/pedagogical
   spec; RV32I has contemporary relevance.  Both have their
   audiences.
5. Follow-ons (RV32IM, RV32IF, F extension) naturally build on
   the RV32I base.

### Suggested phased plan

- **Phase 1 (week 1):** `rv32i_seq.cast3` — complete sequential
  spec, matching MIPS's structure.  Same I/O channels
  (LoadAddr, LoadData, Result).
- **Phase 2 (week 2):** Test harness + hex toolchain +
  port existing C test programs with clang
  `-march=rv32i`.  First 3–4 hex tests pass.
- **Phase 3 (week 3):** Debug remaining tests, documentation,
  integrate into cast3c regression suite.

### Stretch goals (not in initial port)

- RV32IM (add M extension: MUL, MULH, DIV, REM).  ~2 days.
- RV32IF (add F extension: 32 FPRs, FLW, FSW, FADD.S, FMUL.S,
  FDIV.S, FSQRT.S, FCMP.S, FCVT).  ~1–2 weeks; parallels the
  MIPS CP1 study's scope and reuses the same `cast3/designs/fp/`
  framework.
- 5-stage pipelined RV32I (parallel to minimips pipeline).
  ~1 week once sequential is solid.
- Formal verification (Lean extraction) of the sequential spec.
  ~1 week, using existing MIPS extraction as a template.

---

## 10. Decision matrix

| Question | Answer |
|---|---|
| Is it technically feasible? | **Yes** — parallel structure to MIPS, well-defined spec, mature toolchain |
| Is the effort bounded? | **Yes** — ~2–3 weeks for one agent |
| Does it surface CHP-3 gaps? | **Possibly** — manual-walk already noted silent-fail cases in codegen; RV32I will exercise similar paths |
| Does it obsolete existing work? | **Partially** — CP1 study would become F-extension study; MIPS spec continues to work as-is |
| Is physical hardware available? | **Yes** — many boards from $5 to $70 |
| Is toolchain mature? | **Yes** — clang/gcc both target RV32I, `llvm-objcopy` handles ELF |
| Are test vectors generatable? | **Yes** — existing C sources compile to RV32I; hex format identical |
| Contemporary relevance? | **High** — RV32I is the modern open ISA |
| Demonstrates language flexibility? | **Yes** — second ISA proves the first wasn't a fluke |

**Verdict:** a good use of 2–3 agent-weeks.  Recommend pursuing
after the current cast3c bring-up stabilizes (once all 7 MIPS
hex tests pass; commit `90bcf795a` achieved 7/7).

---

## 11. Out of scope (for this study)

- **RV64I.**  Eventually interesting (Linux-capable boards,
  64-bit data path), but significant extra work (register
  widths, PC, instruction encoding for some ops like `ADDIW`).
  Defer until RV32I is working.
- **Privileged architecture** (S-mode, U-mode, PMP).  Base
  RV32I runs in M-mode only; that's sufficient for a
  demonstrator.
- **Debug spec.**  JTAG debug interface; not needed for a
  software model.
- **Synthesis to RTL.**  This study is CHP-level; RTL synthesis
  is downstream.

---

## 12. Related studies

- `cast3/doc/cp1-study.md` — MIPS FPU integration plan.  If
  RV32I is pursued, this would be replaced by an **F extension**
  study with ~same scope.
- `cast3/doc/manual-walk-results.md` — cast3c feature coverage;
  RV32I will exercise many of the same codepaths.
- `cast3/doc/fcsp-chp3-gap-types.md` — type-system comparison.
  RV32I's CSR access pattern may exercise record/represents
  features that are currently underused.
