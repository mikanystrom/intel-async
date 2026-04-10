# MiniMIPS Rewrite Review

**Date**: 2026-04-10
**Reviewer**: Agent C
**Files reviewed**:
- `cast3/designs/minimips/minimips_types.cast3` (178 lines)
- `cast3/designs/minimips/mips_seq.cast3` (486 lines)
- `cast3/designs/minimips/mips_types.cast3` (symlink → minimips_types.cast3)

**Restructuring commit**: `8a0bdb901` (Agent B, "MiniMIPS Phase 2 —
restructure mips_seq per human review")

---

## Checklist from Human Review

### 1. Does it use generics for sign extension?

**NO.** The human review requested generic sign extension, presumably
a parameterized procedure `sign_ext(W)` that works for any width.
Agent B implemented two separate, width-specific procedures instead:

```
procedure sign_ext16(x : -word) : word = begin ... end;
procedure sign_ext8(x : -word) : word = begin ... end;
```

These are hardcoded for 16-bit and 8-bit extension respectively,
using fixed constants (`16_8000`, `16_FFFF0000`, `16_80`,
`16_FFFFFF00`).

**Recommendation**: Write a generic interface:

```
interface SignExt(W : nat);
  procedure sign_ext(x : -bits[32]) : bits[32];
end SignExt.
```

Then instantiate as `SignExt(16).sign_ext(x)` and
`SignExt(8).sign_ext(x)`. This is a natural use of CAST-3's
parameterized interfaces and would exercise the generic machinery.
However, the parser does not yet support calling procedures on
inline-instantiated interfaces (`SignExt(16).sign_ext(x)`), so
this would require separate interface instantiations:

```
interface SignExt16 = SignExt(16) end SignExt16.
interface SignExt8 = SignExt(8) end SignExt8.
```

**Severity**: Low. The current approach is correct and readable.
The generic version would be better for exercising the language
but depends on multi-file import resolution working.

### 2. Does it use concrete enums (represents) for opcodes?

**NO.** The human review suggested using enumerations with
concrete representations for opcodes and funct codes. Agent B
used named constants instead:

```
const OP_SPECIAL = 16_00;
const OP_REGIMM  = 16_01;
...
const FN_SLL     = 16_00;
const FN_SRL     = 16_02;
...
```

There is no `type opcode = { SPECIAL, REGIMM, J, JAL, ... };` and
no `represents opcode as { SPECIAL = 0, REGIMM = 1, ... };`.

**Why this matters**: The `represents` mechanism was designed for
exactly this use case — giving abstract names to concrete bit
patterns. Using it would exercise a language feature that has few
other test cases.

**Why constants are acceptable**: The dispatch logic uses range
comparisons like `op >= OP_ADDI && op <= OP_LUI` which wouldn't
work naturally with enums (enums don't support `>=`/`<=` on the
underlying representation without `ord()`). The constants approach
is more natural for the existing dispatch structure.

**Severity**: Medium. The enum approach would be better language
design practice, but would require restructuring the dispatch to
use individual guards or adding range support for represented
types.

### 3. Does it read the program from a channel, not internal memory?

**PARTIALLY.** The interface declares channel ports:

```
type T <: process (
    LoadAddr : +word;    (* address output for instruction fetch *)
    LoadData : -word;    (* instruction data from memory *)
    Result   : +word     (* output channel for results / syscall *)
);
```

However, the implementation does NOT use these ports. The CHP body
fetches from a local `imem` array:

```
instr := imem[pc >> 2];   (* line 104: fetches from internal memory *)
```

The `LoadAddr` and `LoadData` ports are declared but never used in
the process body. No `LoadAddr!pc; LoadData?instr` sequence
appears. Similarly, `Result` is never sent to.

**Why this matters**: The human review specifically requested I/O
via channels for instruction fetch, replacing internal memory with
channel-based communication. The current implementation declares
the ports but then ignores them, still using `imem` internally.

**Severity**: High. This is the most significant gap. The ports
are dead declarations. The process is functionally self-contained
with no external I/O, which defeats the purpose of channel-based
composition.

**Recommendation**: Replace `instr := imem[pc >> 2]` with:

```
LoadAddr!pc;
LoadData?instr;
```

And remove the `imem` array. The data memory (`mem`) should
similarly be accessed via channels if the intent is to separate
the CPU from the memory subsystem.

### 4. Does it use the word type alias?

**YES.** The `word` type alias is defined in `MipsTypes`:

```
type word = bits[32];
```

And used throughout `mips_seq.cast3`:
- `var pc : word;` (line 48)
- `var hi : word;` (line 49)
- `var result : word;` (line 65)
- `var branch_off : word;` (line 301)
- Process ports: `LoadAddr : +word; LoadData : -word; Result : +word`

No raw `bits[32]` appears in the main logic (the only `bits[32]`
is in `MipsTypes.word` definition itself). The sub-word types
(`opfield`, `regidx`, `shamt`, `funct`, `jimm`, `memcode`) are
also used consistently.

**Status**: Fully compliant.

### 5. Named opcode/funct constants

**YES.** All opcode constants (27 entries: OP_SPECIAL through
OP_SW) and function codes (28 entries: FN_SLL through FN_SLTU)
are defined as named constants in `MipsTypes` and used in
dispatch. No raw hex literals remain in the dispatch logic.

Supporting constants for REGIMM (RT_BLTZ, etc.), COP0
(COP0_MFC0, etc.), memory ops (MEM_LB through MEM_SW),
exceptions (EXC_ADEL through EXC_OVF), and CP0 registers
(CP0_STATUS, etc.) are all named.

**Status**: Fully compliant.

---

## Parse Verification

Both files parse cleanly with `cast3fe`:

| File | Status | Output |
|------|--------|--------|
| minimips_types.cast3 | PASS | `(cast3-file (interface "MipsTypes" ...))` |
| mips_seq.cast3 | PASS | `(cast3-file (interface "MipsSeq" ...) (module "MipsSeq" ...))` |

The symlink `mips_types.cast3 → minimips_types.cast3` is in place
for multi-file import resolution.

---

## Additional Observations

### A1. Selection semantics: deterministic where nondeterministic would be clearer

The dispatch uses `[]` (deterministic selection) throughout, which
is correct since opcodes are mutually exclusive. However, some
inner selections mix guards that are not obviously exclusive. For
example, in the COP0 block (line 344-353), `rs = COP0_MFC0` and
`funct_v = COP0_RFE` could theoretically overlap if the
instruction encoding is pathological. The `[]` form asserts mutual
exclusivity; this is fine for a reference model.

### A2. Missing `begin..end` block structure

The CHP body uses the old flat style — declarations and statements
intermixed without explicit `begin..end` block structure. The
M3-style block structure (declarations before `begin`) introduced
in the rework edition is not used. This is not wrong (the parser
accepts both), but future revisions should adopt the new style.

### A3. Data memory still internal

The data memory (`mem : array [0..65535] of bits[8]`) is internal
to the process. For a decomposable design, this should also be
externalized via channels (MemAddr, MemWrite, MemRead, etc.).
This is related to finding #3 above.

### A4. Helper procedures in interface vs module

The arithmetic helpers (`sign_ext16`, `sign_ext8`, `signed_lt`,
`arith_shr`, `add_overflows`, `sub_overflows`) are declared in
the `MipsTypes` interface with bodies. In M3 convention,
interface procedure bodies are unusual — bodies normally go in
modules. However, for pure computational procedures with no hidden
state, having bodies in the interface is reasonable and follows
the FCSP pattern.

---

## Summary

| Criterion | Status | Severity |
|-----------|--------|----------|
| Generic sign extension | NOT DONE | Low |
| Concrete enums (represents) | NOT DONE — uses named constants | Medium |
| Channel-based I/O | PARTIAL — ports declared but unused | **High** |
| Word type alias | DONE | — |
| Named opcode constants | DONE | — |
| Parse verification | PASS | — |

**Overall assessment**: The restructuring is a significant
improvement — the code is much more readable with named constants
and type aliases. The `MipsTypes` interface properly separates
concerns. However, the channel-based I/O requirement is not met:
the ports are declared but the implementation still uses internal
memory for instruction fetch. This is the critical gap.

### Recommended next steps (priority order)

1. **HIGH**: Wire `LoadAddr`/`LoadData` ports for instruction
   fetch. Remove `imem` array.
2. **MEDIUM**: Consider `represents` for opcodes (or document
   why constants are preferred).
3. **LOW**: Generic sign extension when multi-file imports work.
4. **LOW**: Adopt M3-style block structure in CHP body.
