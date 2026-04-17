# Multi-File Compilation Evaluation

Date: April 17, 2026.
Agent: A (adversarial evaluation).

## Infrastructure Summary

Multi-file compilation uses two components:
1. **Elaborator** (`elaborate-design` in `elaborate.scm`) — demand-loads
   imports via `resolve-file-import!` → `find-source-file` → parse.
2. **cast3c** (`cast3c-compile-design-file!` in `cast3c-driver.scm`) —
   compiles the resulting flat-design through cspc's 9-pass pipeline.

File discovery: `find-source-file(InterfaceName)` tries three name
variants in the search path:
- `interface_name.cast3` (PascalCase→snake_case via `interface-name->filename`)
- `InterfaceName.cast3` (exact PascalCase)
- `interfacename.cast3` (all lowercase)
Then tries one level of subdirectories with the same variants.

## Test 1: Factored MIPS — PARTIAL

### Parse: 4/4 PASS
All four MIPS files parse individually:
- `mips_types.cast3` (interface MipsTypes)
- `arith_ops.cast3` (interface ArithOps)
- `mips_execute.cast3` (interface MipsExecute)
- `mips_seq.cast3` (interface MipsSeq + module)

### Elaborate: PARTIAL (2/4 imports resolved)

```
elaborate: generic not found for inst: ArithOps
elaborate warning: import not found: MipsArith
```

| Import | Expected file | Actual file | Found? |
|--------|---------------|-------------|--------|
| `MipsTypes` | `mips_types.cast3` | `mips_types.cast3` | **YES** (but warning persists) |
| `MipsExecute` | `mips_execute.cast3` | `mips_execute.cast3` | YES |
| `MipsArith` | `mips_arith.cast3` | DOES NOT EXIST | **NO** |
| `ArithOps` | (generic, needs inst) | `arith_ops.cast3` | YES (but generic) |

**Bug 1: `MipsArith` import — no such module.**
`mips_seq.cast3` imports `MipsArith` and references `MipsArith.MASK`,
but no file named `mips_arith.cast3` exists.  The file `arith_ops.cast3`
defines `ArithOps(N : nat)` — a GENERIC interface requiring
instantiation.  The `mips_seq.cast3` file needs either:
- An `interface MipsArith = ArithOps(32) end MipsArith.` instantiation
- Or a non-generic `MipsArith` module

**Bug 2: `MipsTypes` import warning despite file existing.**
The file `mips_types.cast3` exists and contains `interface MipsTypes;`.
The elaborator finds it (the design elaborates with some MipsTypes
references resolved) but still emits `import not found: MipsTypes`.
This may be a false warning or a registration-order issue.

### Compile/Build/Run: NOT TESTED (elaborate incomplete)

## Test 2: FP Pipeline — SUCCESSFUL (13/14 processes)

### Elaborate: 14 items in flat-design

| Import | Found? | Notes |
|--------|--------|-------|
| FPPipelineTypes | **NO** | file `fp_pipeline_types.cast3` → converts to `f_p_pipeline_types.cast3` (wrong) |
| FPUnpack | YES | `fp_unpack.cast3` |
| FPAlign | YES | `fp_align.cast3` |
| FPAddMantissa | YES | `fp_add_mantissa.cast3` |
| FPNormalize | YES | `fp_normalize.cast3` |
| FPRound | YES | `fp_round.cast3` |
| FPPack | YES | `fp_pack.cast3` |

**Bug 3: `FPPipelineTypes` → `f_p_pipeline_types.cast3`.**
The PascalCase→snake_case converter inserts `_` between each
uppercase letter, so `FP` → `f_p`. But the actual file is
`fp_pipeline_types.cast3` (where `fp` is treated as a single
abbreviation, not two uppercase letters).

Processes materialized (13):
- FPAddPipeline (top with subcells)
- s1–s6 (stage instances)
- FPAlign, FPNormalize, FPPack, FPRound, FPAddMantissa, FPUnpack

### Compile: NOT TESTED (1 missing import would block topology)

## Test 3: Edge Cases

### 3a. Circular import (`cycle_detection/`)
- Result: 1 item (empty flat-design)
- No crash, no error message about cycle detection
- **Bug 4: cycle detection is silent.** The elaborator doesn't flag
  the cycle; it just produces an empty design.

### 3b. Transitive import (`transitive_import/`)
- Result: 2 items, 1 process (TransTop)
- Base and Middle imported successfully
- **PASS** — transitive imports work

### 3c. Diamond import (`shared_types/`)
- Result: 6 items, 5 processes (Top, a, b, ModA, ModB)
- `Types` import warning (possible false warning — file exists)
- **PARTIAL** — processes materialize despite the warning

## Test 4: REFERENCE_GENERICS Patterns

Not directly testable because the REFERENCE_GENERICS file is a
template, not a compilable design.  Testing would require
extracting each interface + module into separate files with
matching filenames.

## Bugs Found

| # | Severity | Description | File |
|---|----------|-------------|------|
| 1 | HIGH | `MipsArith` import: no matching file exists | `mips_seq.cast3` line 4 |
| 2 | MEDIUM | `MipsTypes` false "not found" warning despite resolution | elaborator |
| 3 | MEDIUM | PascalCase→snake_case: `FP` → `f_p_` (should be `fp_`) | `interface-name->filename` |
| 4 | LOW | Circular import detected silently (no error message) | `elaborate.scm` |

## Overall Verdict

**Multi-file elaboration infrastructure is functional but has naming
gaps.** The demand-loading mechanism works: files are parsed on
demand, declarations registered, and processes materialized across
file boundaries.

The main blocker is Bug 3 (PascalCase→snake_case conversion for
abbreviations like FP, CDC, UART).  A design that uses conventional
abbreviation-based file naming (fp_types, cdc_fifo, uart_tx) won't
be found from interface names like FPTypes, CDCFifo, UARTTx.

**Ready for production?** NO — until the naming convention is
fixed or a filename-override mechanism is added.

## Recommended Fix

Option A: add a `.cast3-imports` manifest file that maps interface
names to filenames explicitly:
```
MipsTypes    mips_types.cast3
ArithOps     arith_ops.cast3
FPPipelineTypes  fp_pipeline_types.cast3
```

Option B: fix the PascalCase→snake_case converter to handle
common abbreviations (FP, CDC, UART, USB, NIC, SHA) as single
tokens rather than letter-by-letter.

Option C: adopt a naming convention where files match interface
names exactly (case-insensitive): `MipsTypes.cast3` or
`mipstypes.cast3`.
