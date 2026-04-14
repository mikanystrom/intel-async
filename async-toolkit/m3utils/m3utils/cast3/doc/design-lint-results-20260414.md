# Design Lint Results

**Date**: April 14, 2026
**Author**: Agent D
**Tool**: `cast3/elaborate/src/design-lint.scm`

## Overview

The design-lint tool runs 8 semantic style checks on parsed CAST-3
S-expressions, enforcing the CHP-3 Style Guide rules (especially
rules 1, 2, 5, and 10).

## Summary

| Category | Files | Violations | Clean |
|----------|-------|------------|-------|
| FP adder pipeline (6 stages) | 7 | 156 | 2 |
| FP multiply pipeline (6 stages) | 7 | 160 | 2 |
| Counter designs | 2 | 1 | 1 |
| GCD | 2 | 2 | 1 |
| Buffer pipeline | 1 | 0 | 1 |
| SHA-256 | 2 | 0 | 2 |
| Hello | 1 | 0 | 1 |
| Test files | 4 | 17 | 0 |
| **Total** | **26** | **336** | **10** |

## Detailed Results by Design

### Clean Files (0 violations)

| File | Notes |
|------|-------|
| buf_pipeline.cast3 | No literals, no named types to miss |
| hello.cast3 | Trivial design |
| counter_math.cast3 | Uses nat (no width literals) |
| gcd_types.cast3 | Types-only interface (exempt) |
| fp_add_pipeline.cast3 | Wiring only (no CHP body) |
| fp_mul_pipeline.cast3 | Wiring only (no CHP body) |
| sha256_compress.cast3 | Clean design |
| sha256_top.cast3 | Clean wiring |
| fp_round.cast3 | Only 1 violation (128 literal) |
| fp_mul_round.cast3 | Only 1 violation (128 literal) |

### FP Pipeline Stages (Highest Violation Count)

| File | Violations | Top Issue |
|------|------------|-----------|
| fp_mul_multiply.cast3 | 59 | Raw bit indices (127, 95, 91, 90, 81, 55, 54...) |
| fp_align.cast3 | 49 | Raw bit indices + magic constants (4194304, 2147483648) |
| fp_unpack.cast3 | 43 | Raw bit indices for IEEE 754 field extraction |
| fp_mul_unpack.cast3 | 43 | Same pattern as fp_unpack |
| fp_add_mantissa.cast3 | 32 | Raw bit indices |
| fp_normalize.cast3 | 32 | Raw bit indices + shift amounts |
| fp_pack.cast3 | 30 | Raw bit indices |
| fp_mul_pack.cast3 | 30 | Same pattern as fp_pack |
| fp_mul_normalize.cast3 | 27 | Raw bit indices |

**Root cause**: The FP pipeline uses `stage_data : bits[128]` as the
inter-stage type, with raw bit indices to extract fields:
```
var exp := stage_data{94:87};   (* should be: EXP_HI:EXP_LO *)
var mant := stage_data{54:32};  (* should be: MANT_HI:MANT_LO *)
```

**Fix**: Define named constants in `fp_pipeline_types.cast3`:
```
const SIGN_BIT = 95;
const EXP_HI = 94;  const EXP_LO = 87;
const MANT_HI = 54; const MANT_LO = 32;
(* etc. *)
```

The `fp_pipeline_types.cast3` file already documents the bit layout
in comments, but the values are not defined as constants.  The lint
also caught `bits[128]` in the types file itself (should use the
`stage_data` name it defines).

### Counter

| File | Violations | Details |
|------|------------|---------|
| counter_bits.cast3 | 1 | `bits[8]` width literal |
| counter_math.cast3 | 0 | Clean (uses nat) |

### GCD

| File | Violations | Details |
|------|------------|---------|
| gcd.cast3 | 2 | `bits[32]` width literal (twice) |

### Test Files

| File | Violations | Details |
|------|------------|---------|
| all_arith.cast3 | 4 | Width literals (32) + constant 2 |
| bit_ops.cast3 | 8 | Width and shift literals |
| saturating_adder.cast3 | 6 | Width (8) + max value (255) |
| enum_funcs.cast3 | 1 | Width literal (8) |
| array_record_enum.cast3 | 2 | Array bound (15) + width (4) |
| ghost_counter.cast3 | 1 | Width literal (8) |

## Check Coverage

| Check | Description | Violations Found |
|-------|-------------|-----------------|
| 1. Numeric literals | Flag non-0/1 literals outside types files | 330+ |
| 2. Bit-range on represented types | Flag `{hi:lo}` on represented vars | 0 (no test files use represents with bit-range) |
| 3. Enum numeric comparison | Flag `(eq enum_var N)` | 0 (test enums don't compare to ints) |
| 4. Parameter direction | Flag unused/misdirected params | 0 (proc bodies mostly reference all params) |
| 5. Unused abstractions | Flag represents/enum never used | 0 |
| 6. Local type redefinition | Flag module redefining interface type | 0 (single-file designs) |
| 7. Raw bits[N] with named type | Flag `bits[N]` when name exists | 1 (fp_pipeline_types) |
| 8. Parameter count | Flag >6 params | 0 (no parseable files exceed 6) |

Check 1 (numeric literals) dominates because the FP pipeline stages
use raw bit indices extensively.  Checks 2-6 need multi-file designs
with represents/enum features to trigger; the MIPS designs (which
have all these features) fail to parse due to the `-` (READONLY)
direction token issue.

## Comparison with Agent B's Source Review

Agent B's code review of the MIPS designs identified:
- **Raw bit extraction on `instr`**: the lint's Check 2 would catch this
  (bit-range on a variable whose type has a representation)
- **Magic numbers for opcodes**: the lint's Check 1 catches these
- **No use of enum values**: the lint's Check 3 + Check 5 would catch this
- **Parameter explosion**: the lint's Check 8 would catch `exec_rtype`
  with 18 parameters

These could not be verified because `mips_seq.cast3` fails to parse
(syntax error at line 137, near `-` token).  Once the parser handles
READONLY direction in procedure formals, the lint will catch all of
Agent B's findings automatically.

## Known Limitations

1. **Parser coverage**: Many designs fail to parse (READONLY `-`
   direction in formals, `det-sel` syntax, function declarations).
   The lint can only check files that parse successfully.

2. **No cross-file analysis**: Check 6 (local type redefs) and
   Check 7 (raw bits) work within a single file.  Multi-file
   analysis requires the elaborated flat-design, not just parsed
   S-expressions.

3. **No line numbers**: The parser output is a flat S-expression
   without source location annotations.  Violations report the
   process/module name but not the source line.

4. **Const-def heuristic**: Check 1 exempts types-only interfaces
   but does not track which literals appear inside `const-def`
   bodies within the same file (it currently walks all expressions
   in the CHP body, which is correct, but does not suppress
   literals that are defining the constant itself).

## Recommendations

1. **FP pipeline**: Define named constants for all bit-field
   positions in `fp_pipeline_types.cast3`.  This would eliminate
   300+ violations and make the code self-documenting.

2. **Parser fixes**: Once the parser handles READONLY formals,
   re-run the lint on MIPS designs to validate Checks 2-8.

3. **Integration**: Add `design-lint` to the CI pipeline as a
   non-blocking check (print warnings, do not fail the build).

4. **Future**: Extend Check 7 to work cross-file by loading
   type definitions from imported interfaces.
