# Source Code Style Review: MIPS and FP Designs

**Date**: April 14, 2026
**Reviewer**: Agent B (Proofs + Lean Extraction)
**Files reviewed**: 9 source files (3 MIPS + 6 pipeline stages + 3 FP)

---

## minimips_types.cast3 (184 lines)

**This is the TYPES file — magic numbers here ARE the definitions. No violations expected.**

Violations: 0

This file is exemplary. Named types for every field width (`word`, `regidx`, `opfield`, `funct`, `shamt`, `jimm`, `memcode`, `exccode`). Enum types for opcodes and function codes with `represents` mappings. Named constants for masks, exception codes, COP0 registers. Every other file should import and use these definitions.

---

## minimips_seq.cast3 (270 lines)

Main loop: **55 lines** (lines 211-265), target ≤20
Violations: **38 total**

### A. Magic numbers (0 violations in code logic)

The sequential spec uses named constants from MipsTypes throughout: `FN_SLL`, `SPECIAL`, `ADDI`, `MASK32`, `MEM_NONE`, etc. No raw hex or decimal constants in dispatch logic. **PASS.**

### B. Main loop length — FAIL

The main loop (lines 211-265) is **55 lines**, not ≤20. The dispatch section (lines 219-236) is ~18 lines of procedure calls — that part is well-factored. But the **post-execute section** (lines 238-264) is ~27 lines of inline code that should be in procedures:

- Lines 238: Branch pending logic (1 line) — OK inline
- Lines 241-250: Exception handling (10 lines) — should be a procedure
- Lines 252-262: Memory access dispatch (11 lines with 9 cases) — should be a procedure
- Lines 263: Writeback (1 line) — OK inline
- Lines 264: HI/LO update (1 line) — OK inline
- Lines 265: PC update (1 line) — OK inline

### C. Default assignments — FAIL (4 violations)

**Line 80**: `exc_code := 0; taken_v := 0; hilo_wr := 0; memop_v := MEM_NONE;`
This is at the TOP of `exec_rtype`, before the case dispatch. It sets defaults for outputs that individual cases may not set. This is the "default then override" pattern.

**Line 122**: `taken_v := 0; memop_v := MEM_NONE; hilo_wr := 0; exc_code := 0;`
Same pattern at the top of `exec_itype`.

**Line 236**: `reg_write := 0; taken_v := 0; memop_v := MEM_NONE; hilo_wr := 0; exc_code := EXC_RI`
The `else` branch of the main dispatch sets "defaults" for unknown opcodes. This is acceptable (it IS the explicit behavior for unknown opcodes, not a default-then-override).

**Line 232**: COP0 inline: `taken_v := 0; memop_v := MEM_NONE; hilo_wr := 0; exc_code := 0;`
Default assignments at the top of the COP0 case. Each sub-case then overrides only the outputs it needs.

**Bottom line**: Lines 80 and 122 are clear "default then override" violations. Each R-type case should explicitly set ALL its outputs (`reg_write`, `taken_v`, `hilo_wr`, `memop_v`, `exc_code`). Currently, branches like `fn = FN_SLL` set only `result`, `dest`, `reg_write` and rely on the defaults for `taken_v`, `hilo_wr`, `memop_v`, `exc_code`.

### D. Direction syntax — FAIL (30+ violations)

**Every** procedure declaration uses direction-on-TYPE (`x : -word`) instead of direction-on-NAME (`-x : word`):

- Line 12: `procedure sign_ext16(x : -word)` → should be `(-x : word)`
- Line 13: `procedure sign_ext8(x : -word)` → same
- Line 14: `procedure signed_lt(a : -word; b : -word)` → `(-a : word; -b : word)`
- Line 15: `procedure arith_shr(x : -word; amt : -nat)` → `(-x : word; -amt : nat)`
- Line 16: `procedure add_overflows(a : -word; b : -word)` → same
- Line 17: `procedure sub_overflows(a : -word; b : -word)` → same
- Lines 57-61: `instr_decode` — all 10 formals have direction on type
- Lines 72-78: `exec_rtype` — all 18 formals have direction on type
- Lines 116-121: `exec_itype` — all 12 formals have direction on type
- Lines 138-143: `exec_branch` — all 14 formals have direction on type
- Lines 165-169: `exec_loadstore` — all 10 formals have direction on type
- Repeated in the `= begin` definitions (lines 24, 28, 32, 38, 42, 48)

**Total**: 30+ formals with wrong direction syntax across 11 procedure declarations/definitions.

### E. Enum usage — PASS

The dispatch uses enum values (`SPECIAL`, `ADDI`, `LUI`, `REGIMM`, `BGTZ`, `COP0`, `LB`, `SW`) and function code enum values (`FN_SLL`, `FN_JR`, `FN_ADD`, etc.). **This is correct** — the enums are used, not `OP_` constants.

### F. Factoring — PARTIAL

**Well-factored**:
- `instr_decode` — separate procedure ✓
- `exec_rtype` — separate procedure ✓
- `exec_itype` — separate procedure ✓
- `exec_branch` — separate procedure ✓
- `exec_loadstore` — separate procedure ✓

**Still inline (should be procedures)**:
- Memory dispatch (lines 252-262): LB/LH/LW/LBU/SB/SH/SW — 11 lines inline. Should be `exec_memory(memop_v, addr, rt, mem, result, reg_write)`.
- Exception handling (lines 241-250): 10 lines inline. Should be `handle_exception(exc_code, pc, in_delay_slot, cp0, reg_write, memop_v, branch_pending)`.
- COP0 handling (lines 232-235): 4 inline cases. Could be `exec_cop0(rs, rd, rt, fn, cp0, reg, result, dest, reg_write, exc_code)`.

### G. Named types — MIXED

**Good**: Most variables use named types: `var op : opfield`, `var rs : regidx`, `var pc : word`, `var fn : funct`, etc.

**Bad** (10 violations):
- Line 76: `reg_write : +-bits[1]` — should be a named type (e.g., `bool` or `flag`)
- Line 76: `taken_v : +-bits[1]` — same
- Line 77: `hilo_wr : +-bits[1]` — same
- Line 79: `var prod : bits[64]` — no named type for 64-bit product
- Line 119: `reg_write : +-bits[1]` — repeated
- Line 119: `taken_v : +-bits[1]` — repeated
- Line 120: `hilo_wr : +-bits[1]` — repeated
- Lines 140-142: same pattern repeated
- Line 196: `var reg_write : bits[1]` — raw bits in local declaration
- Lines 198-199: `var taken_v : bits[1]`, `var hilo_wr : bits[1]` — same

### H. Consistency — N/A (pipeline stages don't share procedures)

The pipeline stages do NOT import MipsTypes and do NOT use the sequential spec's procedures. They redefine `type word = bits[32]` locally and inline all logic. This is a major architectural issue (addressed in the MIPS proof refactoring), but outside the scope of individual file review.

---

## Pipeline Files (6 files, 10-303 lines each)

### Common violations across ALL pipeline files

**NONE of the 6 pipeline stage files import MipsTypes.** They each redefine `type word = bits[32]` locally and use raw `bits[N]` for every other type. This is the single biggest style violation in the codebase.

### minimips_fetch.cast3 (pipeline/, 66 lines)

- Line 15: `type word = bits[32]` — local redefinition instead of `import MipsTypes`
- Line 21: `WbTaken : bits[1]` — should be named type
- Line 30: `var imem : array [0..4095] of bits[32]` — should be `word`
- Lines 31-36: All `bits[32]` and `bits[1]` — should use named types
- No direction on port names — ports use bare names without `port` keyword in some places

Violations: **8**

### minimips_decode.cast3 (pipeline/, 88 lines)

- Line 14: `type word = bits[32]` — local redefinition
- Lines 30, 34: `bits[5]` — should be `regidx`
- Lines 43-52: Every var uses raw `bits[N]` — 10 violations (`bits[32]`, `bits[6]`, `bits[5]`, `bits[16]`)

Violations: **12**

### minimips_execute.cast3 (pipeline/, 303 lines)

- Line 13: `type word = bits[32]` — local redefinition
- Lines 60-63: Ports use `bits[5]`, `bits[1]`, `bits[4]` — should be `regidx`, flag, `memcode`
- Lines 71-87: Every var uses raw `bits[N]` — 17 violations
- **Default assignments** at lines 88-94: `result := 0; store_data := rt_val; dest := 0; rw := 0; memop := 0; taken := 0; target := 0;` — classic default-then-override pattern

Violations: **25+** (17 type + 7 default + 1 redefinition)

### minimips_memstage.cast3 (pipeline/, 56 lines)

- Line 11: `type word = bits[32]` — local redefinition
- Lines 16-28: Ports use raw `bits[N]` — 8 violations
- Lines 38-45: Vars use raw `bits[N]` — 8 violations

Violations: **17**

### minimips_writeback.cast3 (pipeline/, 56 lines)

- Line 10: `type word = bits[32]` — local redefinition
- Lines 14-28: Ports use raw `bits[N]` — 7 violations
- Lines 37-41: Vars use raw `bits[N]` — 5 violations

Violations: **13**

### minimips_pipeline_top.cast3 (pipeline/, 91 lines)

- Line 19: `type word = bits[32]` — local redefinition
- Lines 35-59: **25 channels** all declared with raw `bits[N]` types — `channel(bits[32])`, `channel(bits[5])`, `channel(bits[1])`, `channel(bits[4])`
- Should use: `channel(word)`, `channel(regidx)`, `channel(flag)`, `channel(memcode)`

Violations: **26**

---

## fp_types.cast3 (51 lines)

Violations: 0

Exemplary types file. Parameterized by `(E : nat, M : nat)`. Named constants for every bit position, mask, and special value. Named types `fp_word`, `fp_exp`, `fp_mant`. This is the gold standard.

---

## fp_add.cast3 (291 lines)

Violations: **14**

### A. Magic numbers

**Good**: Uses named constants throughout the algorithm body (`SIGN_BIT`, `EXP_HI`, `EXP_LO`, `MANT_HI`, `MANT_LO`, `IMPLICIT_ONE`, `MAXEXP`, `MANT_MASK`, `EXP_MASK`, `QNAN_BIT`, `CANON_QNAN`, `NEG_ZERO`). The constant DEFINITIONS (lines 31-46) have numeric values — that's fine, they ARE the definitions.

**Bad**:
- Line 17: `procedure clz25(-m : bits[25])` — `bits[25]` should be `bits[M+2]` or a named type
- Line 21: `port -A : bits[32]` — should be `fp_word`
- Line 22: `port -B : bits[32]` — same
- Line 24: `port +Result : bits[32]` — same
- Line 25: `port +Flags : bits[4]` — should be a named flags type
- Line 71-75: `var a : bits[32]` etc. — should use `fp_word`

### B. Direction syntax — PASS

Line 17: `procedure clz25(-m : bits[25])` — direction on NAME (`-m`). **Correct.**

### C. Default assignments — PASS

No default-then-override patterns.

### D. Named types — PARTIAL

The algorithm body uses `bits[M + 2]` for mantissa (parameterized), `bits[1]` for flags. The ports and top-level vars use raw `bits[32]` instead of `fp_word`.

---

## fp_mul.cast3 (222 lines)

Violations: **12**

### A. Magic numbers

**Mostly good**: Uses named constants (same set as fp_add).

**Bad**:
- Line 99: `(r_sign << SIGN_BIT) | 16_7F800000` — `16_7F800000` should be `POS_INF` (defined in fp_types.cast3)
- Line 108: Same violation repeated
- Line 19-23: `bits[32]` in ports — should be `fp_word`
- Lines 47-51: `bits[32]` in vars — should be `fp_word`
- Line 122: `var product : bits[48]` — should be `bits[2*(M+1)]` or a named type

### B. Direction syntax — N/A (no procedures)

### C. Default assignments — PASS

### D. Named types — PARTIAL

Same issues as fp_add: ports and vars use `bits[32]` instead of `fp_word`.

---

## Summary Statistics

| File | Lines | Violations | Worst Category |
|------|-------|-----------|----------------|
| minimips_types.cast3 | 184 | 0 | — |
| minimips_seq.cast3 | 270 | 38 | Direction syntax (30+) |
| pipeline/fetch.cast3 | 66 | 8 | Named types |
| pipeline/decode.cast3 | 88 | 12 | Named types |
| pipeline/execute.cast3 | 303 | 25+ | Default assignments + named types |
| pipeline/memstage.cast3 | 56 | 17 | Named types |
| pipeline/writeback.cast3 | 56 | 13 | Named types |
| pipeline/top.cast3 | 91 | 26 | Named types (channels) |
| fp_types.cast3 | 51 | 0 | — |
| fp_add.cast3 | 291 | 14 | Port types (bits[32] vs fp_word) |
| fp_mul.cast3 | 222 | 12 | Magic 16_7F800000 + port types |
| **Total** | **1678** | **165+** | |

## Style Rule Compliance

| Rule | MIPS seq | MIPS pipeline | FP add/mul |
|------|----------|--------------|------------|
| Magic numbers | **90%** | **0%** | **85%** |
| Main loop ≤20 lines | **FAIL** (55) | N/A | N/A |
| No default assigns | **FAIL** (2 procedures) | **FAIL** (execute) | **PASS** |
| Direction on name | **FAIL** (30+ formals) | N/A | **PASS** |
| Enum values | **PASS** | **0%** (no enums) | N/A |
| Named types | **80%** (bits[1] leak) | **0%** (all raw bits) | **70%** (ports raw) |
| Import MipsTypes | **PASS** | **FAIL** (0/6 files) | N/A |

## Honest Overall Verdict

**The types files (minimips_types.cast3, fp_types.cast3) are excellent** — exemplary naming, enums, constants, everything right.

**The sequential MIPS (minimips_seq.cast3) is 80% there** — good factoring into procedures, proper enum usage, but direction syntax is UNIFORMLY wrong on every procedure and there are 2 default-assignment violations. Main loop is 55 lines (target: 20).

**The pipeline stages are a disaster** — 0 of 6 files import MipsTypes, every single one redefines `type word = bits[32]` locally, and ALL variables use raw `bits[N]`. The execute stage has classic default-then-override assignments. These files need a complete rewrite to use the shared types.

**The FP files (fp_add.cast3, fp_mul.cast3) are solid** — named constants used throughout the algorithm body, correct direction syntax on procedures. The main gap is that ports still use `bits[32]` instead of `fp_word`, and fp_mul has 2 instances of `16_7F800000` instead of `POS_INF`.
