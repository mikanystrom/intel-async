# Style Review: MIPS and FP Documents

**Date**: April 14, 2026
**Reviewer**: Agent B (Proofs + Lean Extraction)
**Documents reviewed**:
1. `cast3/doc/minimips-port-report.tex` (738 lines)
2. `cast3/doc/fadd-decomposition-example.tex` (811 lines)

---

## 1. minimips-port-report.tex

### PASS / FAIL summary

| Check | Result | Count |
|-------|--------|-------|
| Magic numbers | **FAIL** | 5 violations |
| Procedure factoring | **PASS** | Main loop ~18 lines (claimed "half a page") |
| Default assignments | **PASS** | Explicitly avoided (line 190 comment) |
| Direction syntax | **MIXED** | 1 wrong direction + correct elsewhere |
| Enum usage | **FAIL** | 8 violations (uses `OP_` constants, not enums) |
| Named types | **FAIL** | 6 violations |
| Consistency with source | **FAIL** | 3 major divergences |
| Elisions | **MIXED** | 7 elisions, 4 hiding real code |

### Violations (line-by-line)

#### A. Magic numbers

- **Line 117**: `const OP_MASK = 16_3F` — OK (this IS the constant definition)
- **Line 142**: `const EXC_SYSCALL = 8` — bare numeric. Should use a named constant from an enum representation. Minor: these ARE the definitions.
- **Line 232**: `type word = bits[32]` — local redefinition instead of `import MipsTypes`. The actual pipeline file imports MipsTypes.
- **Line 236**: `port -WbTaken : nat` — should be `bits[1]` or a named bool/flag type. Actual source uses `bits[1]`.
- **Line 293**: `type word = bits[32]` — again, local redefinition instead of import.
- **Line 307**: `var wb_taken : channel(nat)` — inconsistent with line 236 which uses `nat`. Actual source uses `bits[1]`.

#### B. Procedure factoring — PASS

The main loop (lines 182-217) is approximately 36 lines of listing, but the actual dispatch body is ~18 lines (with 5 procedure calls). The claim "main loop fits on half a page" (line 159) is accurate for the dispatch section. The post-execute handling is elided with `...` (line 216).

#### C. Default assignments — PASS

Line 190 explicitly states "No defaults --- each branch sets its own outputs." The listing shows each opcode branch assigning its own variables. No `result := 0; dest := 0` pattern visible.

#### D. Direction syntax

- **Line 147**: `procedure sign_ext16(x : -word) : word` — **FAIL**. Direction is on the TYPE (`-word`), not on the NAME. Should be `procedure sign_ext16(-x : word) : word`.
- **Line 148**: `procedure signed_lt(a : -word; b : -word) : nat` — **FAIL**. Same issue. Should be `(-a : word; -b : word)`.
- **Line 149-150**: Same pattern repeated.
- **Lines 162-166**: `instr : -word` and `op : +-opfield` — **FAIL**. Direction on type. Should be `-instr : word` and `+-op : opfield`.
- **Lines 234-237**: `port +FdPc : word` etc. — **PASS**. Direction on name, correct syntax.

**Wait**: comparing with the ACTUAL source `minimips_types.cast3`:
```
procedure sign_ext16(x : -word) : word;
```
The actual source ALSO has direction on the type. So the doc matches the source, but the style rule says direction should be on the NAME. The source itself violates the style. **Doc matches source but both violate the style rule.** Count: 6 violations (lines 147-150, 162-166).

#### E. Enum usage — FAIL

The doc shows `OP_SPECIAL`, `OP_ADDI`, `FN_SLL`, `FN_ADD` (lines 127-138) as named CONSTANTS (`const OP_SPECIAL = 16_00`), not as enum values. The actual `minimips_types.cast3` file DOES define enums (`type opcode_enum = { SPECIAL, REGIMM, J, ... }`) with representations, but the code dispatch uses the `const OP_` style, not enum values.

- **Line 127**: `const OP_SPECIAL = 16_00` — should use enum
- **Line 128**: `const OP_ADDI = 16_08` — should use enum
- **Lines 129-131**: same pattern
- **Lines 135-138**: `const FN_SLL = 16_00` etc. — should use enum
- **Line 191**: `op = OP_SPECIAL` — uses const, should be `op = SPECIAL`
- **Line 197**: `op >= OP_ADDI` — uses const range check. With enums, this would be a pattern match or explicit case list.

The types file defines both enums AND constants. The code uses constants. The enums are unused decoration. **The style rule says use enum values.**

#### F. Named types — FAIL

- **Line 232**: The Fetch listing redefines `type word = bits[32]` locally instead of importing from MipsTypes.
- **Line 293**: Pipeline top also redefines `type word = bits[32]`.
- **Line 236**: `port -WbTaken : nat` — actual source uses `bits[1]`. Neither is a named type.
- **Line 307**: `var wb_taken : channel(nat)` — should match port type.
- **Line 444-450**: The Lean listing uses `Word` (Lean alias) — acceptable in Lean context.
- **Line 106-114**: The types definitions themselves are fine (they ARE the definitions).

#### G. Consistency with source — FAIL (3 major divergences)

**Divergence 1: Fetch stage listing (lines 230-281) vs actual source**

The doc shows a 51-line Fetch implementation with `type word = bits[32]` and ports like `port +FdPc : word`. The actual `minimips_fetch.cast3` (root level) is a 10-line stub:
```
interface Fetch;
  import MipsTypes;
  type T <: process (
    port +FD_pc : bits[32];
    ...
  );
end Fetch.
```
The actual `pipeline/minimips_fetch.cast3` (66 lines) uses `type word = bits[32]` locally and different port names (`FdPc` in doc vs `FD_pc` in source). The doc listing appears to be a CLEANED-UP version that doesn't match either actual file.

**Divergence 2: Line count claims**

- Doc says "minimips_types.cast3 (241 lines)" (line 96). Actual: 184 lines. **57-line discrepancy.**
- Doc says "minimips_seq.cast3 (260 lines)" (line 156). Actual: 270 lines (post-refactor: 487 lines). **Stale count.**
- Doc metric table (line 557) says 260 lines. Same stale count.

**Divergence 3: Lean proof listing (lines 381-399)**

The doc shows the OLD circular proof:
```lean
def pipeStep (s : PipeState) : PipeState :=
  let arch := seqStep (flush s) s.imem
  { s with pc := arch.pc, reg := arch.reg, ... }
```
But the ACTUAL `MipsPipelineRefinement.lean` now uses shared procedures via `MipsShared.lean` (the recent refactoring). The doc listing is STALE and shows the version that was correctly identified as a tautology.

#### H. Elisions

| Line | Elision | Hiding real code? |
|------|---------|-------------------|
| 132 | `(* ... 25 opcodes total ... *)` | Yes — hiding 20+ opcode constants |
| 139 | `(* ... 28 function codes total ... *)` | Yes — hiding 24+ funct constants |
| 203 | `exec_branch(...)` | Yes — hiding procedure arguments |
| 204-205 | `...` | Yes — hiding COP0 inline cases |
| 208 | `exec_loadstore(...)` | Yes — hiding procedure arguments |
| 216 | `...` | Yes — hiding post-execute (branch, exception, memory, writeback, PC update) |
| 304 | `(* ... Execute -> MemStage ... *)` | Acceptable — channel list truncation |
| 315-316 | `(* ... *)` | Acceptable — similar channels |
| 324-328 | `new Execute.T(...)` etc. | Mixed — hiding process instantiation arguments |
| 450 | `...` in Lean listing | Acceptable — instruction field extraction |

4 elisions hide significant code (argument lists for procedure calls, post-execute logic, COP0 cases). The doc claims the main loop "fits on half a page" but uses elisions to achieve this claim.

### OVERALL VERDICT: minimips-port-report.tex

**NOT READY for the user without a cleanup pass.**

Critical issues:
1. The Lean proof listing shows the OLD circular proof, not the current shared-procedures version.
2. Line counts are wrong (241 vs 184, 260 vs 270+).
3. The Fetch listing is a cleaned-up version that doesn't match any actual file.
4. Direction syntax on procedures is wrong (direction on type, not name).
5. Enum values are defined but never used — dispatch uses `OP_` constants.

---

## 2. fadd-decomposition-example.tex

### PASS / FAIL summary

| Check | Result | Count |
|-------|--------|-------|
| Magic numbers | **FAIL** | 8 violations |
| Procedure factoring | N/A | Sequential spec, not factored |
| Default assignments | **PASS** | No default-then-override patterns |
| Direction syntax | **FAIL** | 1 violation |
| Enum usage | N/A | FP ops don't use opcode enums |
| Named types | **FAIL** | 6 violations |
| Consistency with source | **PASS** | Doc listings match actual sources |
| Elisions | **MIXED** | 9 elisions, 4 hiding real code |

### Violations (line-by-line)

#### A. Magic numbers

The fadd doc has a SPLIT personality. The FPTypes section (lines 62-80) defines proper named constants. But many listings still use raw numbers:

- **Line 94**: `port -A : bits[32]` — should be `fp_word`. Actual source also uses `bits[32]`.
- **Line 95**: `port -B : bits[32]` — same.
- **Line 97**: `port +Result : bits[32]` — same.
- **Line 313**: `var a_sign : bits[1] = a{31:31}` — magic `31`. Should be `a{SIGN_BIT:SIGN_BIT}`. The actual fp_add.cast3 DOES use `a{SIGN_BIT:SIGN_BIT}`. Doc listing is stale.
- **Line 314**: `var a_exp : nat = a{30:23}` — magic `30:23`. Should be `a{EXP_HI:EXP_LO}`. Actual source uses named constants.
- **Line 315**: `var a_mant : bits[26] = a{22:0}` — magic `22:0`. Should be `a{MANT_HI:MANT_LO}`. Actual source uses named constants.
- **Line 317**: `(1 << 23)` — should be `IMPLICIT_ONE`. Actual source uses `IMPLICIT_ONE`.
- **Line 350**: `ra | 16_00400000` — should be `ra | QNAN_BIT`. Actual source uses named constant.
- **Line 444**: `channel(bits[32])` — should be `fp_word` or at least `word`.
- **Line 445**: same.

**Critical finding**: the Stage 1 listing (lines 310-325) uses RAW BIT POSITIONS (`31:31`, `30:23`, `22:0`, `1 << 23`) while the actual `fp_add.cast3` source uses NAMED CONSTANTS (`SIGN_BIT`, `EXP_HI:EXP_LO`, `MANT_HI:MANT_LO`, `IMPLICIT_ONE`). **The doc listing is stale — it predates the named-constants refactoring.**

#### B. Direction syntax

- **Line 18 of fp_add.cast3** (shown at line 94 of doc): `port -A : bits[32]` — direction on name, correct format.
- **Actual fp_add.cast3 line 18**: `procedure clz25(-m : bits[25]) : nat` — direction on NAME (`-m`), correct.
- But the doc's FPTypes listing (line 62) doesn't show procedures, so no direction violations in the doc's FP interface listings.

**However**: the actual `fp_add.cast3` has `procedure clz25(-m : bits[25])` with direction on NAME. This is CORRECT per the style rule. But the `minimips_types.cast3` has `procedure sign_ext16(x : -word)` with direction on TYPE. **Inconsistency between MIPS and FP code styles.**

#### C. Default assignments — PASS

No default-then-override patterns in any listing.

#### D. Named types — FAIL

- **Line 94**: `bits[32]` — should be `fp_word` (defined in FPTypes).
- **Line 95**: same.
- **Line 97**: same.
- **Line 98**: `bits[4]` — should be a named flags type.
- **Line 137**: `bits[1]` — minor, but could be a named sign type.
- **Line 249**: `stage_data = bits[128]` — this IS the definition, OK.
- **Line 444-445**: `bits[32]` in the composition listing.

#### E. Consistency with source — MOSTLY PASS

The FPTypes listing (lines 62-80) matches the actual `fp_types.cast3` well.
The FPAdd interface (lines 86-100) matches the actual `fp_add.cast3` structure.
The Pack stage listing (lines 401-423) uses named constants (MAXEXP, SIGN_BIT, EXP_LO, EXP_MASK, MANT_MASK) — matches the actual source.

**However**: the Unpack stage listing (lines 310-325) does NOT match the actual source. The actual source uses named constants; the doc uses magic numbers. **This is a stale listing from before the named-constants refactoring.**

#### F. Elisions

| Line | Elision | Hiding real code? |
|------|---------|-------------------|
| 91 | `(* ... *)` after constants | Yes — hiding remaining constants |
| 142-143 | `...` for phases 2-7 | Acceptable — deliberately showing only unpack and pack |
| 319 | `(* ... same for b ... *)` | Yes — hiding b operand unpacking |
| 321 | `var a_is_nan : bits[1] = ... ;` | Yes — hiding expression |
| 350-354 | `: ...` in special cascade | Yes — hiding special case branches |
| 356 | `... shift b_mant ...` | Acceptable — high-level description |
| 304 | `(* ... Execute -> MemStage ... *)` | Acceptable |

4 elisions hide real code. The Stage 1 listing (lines 310-325) uses `...` for the b operand and special-case flags, making the listing misleadingly short.

### OVERALL VERDICT: fadd-decomposition-example.tex

**MOSTLY ACCEPTABLE but needs a Stage 1 listing update.**

The document is well-structured with proper FPTypes constants in most listings. The Pack stage (lines 401-423) is exemplary — all named constants, no magic numbers.

Critical issue: **The Stage 1 Unpack listing (lines 310-325) is stale.** It uses magic bit positions (`31:31`, `30:23`, `22:0`, `1 << 23`) while the actual `fp_add.cast3` source uses named constants (`SIGN_BIT`, `EXP_HI:EXP_LO`, `MANT_HI:MANT_LO`, `IMPLICIT_ONE`). This listing should be updated to match the refactored source.

Secondary issue: The FPAdd interface (lines 94-98) uses `bits[32]` instead of `fp_word`. The actual source also does this, so the doc matches the source — but both should use the named type.

---

## Overall Assessment

### minimips-port-report.tex: NEEDS ANOTHER PASS

The biggest problems are:
1. **Stale Lean proof listing** — shows the circular proof, not the shared-procedures version
2. **Wrong line counts** — 241 vs 184, 260 vs 270
3. **Fabricated Fetch listing** — doesn't match any actual file
4. **Direction syntax** — procedures use `x : -word` instead of `-x : word` throughout

### fadd-decomposition-example.tex: MINOR UPDATES NEEDED

The document is solid overall. Fix:
1. **Stale Stage 1 listing** — update to use named constants
2. **`bits[32]` in interface** — use `fp_word`
3. **`bits[32]` in pipeline composition** — use `fp_word`

### The Deeper Issue

Both documents were written at a point in time and NOT updated as the source code evolved. The code has been refactored (named constants, shared procedures, direction syntax changes) but the docs still show old versions. **Documents that contain code listings MUST be treated as living documents** — when the source changes, the listings must be updated or the document must be marked as historical.
