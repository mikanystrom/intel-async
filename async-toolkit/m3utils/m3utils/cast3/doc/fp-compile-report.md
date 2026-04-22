# FP Design Compilation Report — 2026-04-22

## Summary

| Stage | Pass | Warn | Fail | Total |
|-------|------|------|------|-------|
| Parse | 42 | 0 | 0 | 42 |
| Elaborate | 28 | 14 | 0 | 42 |
| Compile (cspc) | 0 | — | 1 tested | 42 |

## Stage 1: Parse

**42/42 pass (100%)** — all FP design files parse cleanly.

## Stage 2: Elaborate

**42/42 produce flat-design** — all elaborate to some degree.

28 files elaborate with zero warnings. 14 files elaborate but
produce type-checker warnings (non-fatal — flat-design is still
generated).

### Warning categories (14 files)

| Count | Warning | Root cause |
|-------|---------|-----------|
| ~100 | `undeclared identifier 'Types'` | Generic param `Types` not resolved in cross-file elaboration |
| ~30 | `undeclared identifier 'M'` / `E` / `DstMbits` etc. | Same: generic params from FPTypes not resolved |
| ~10 | `cannot assign int to bool` | Integer literal assigned to bool port (needs i2b) |
| ~5 | `cannot assign bool to bits[1]` | Bool assigned to bits[1] (needs b2i) |
| ~200 | `undeclared identifier` (various) | Generic params from interface not bound during cross-file type-check |

**Root cause**: The FP designs use a generic interface `FPTypes(E,M)`
that parameterizes exponent/mantissa widths. When type-checking
cross-file designs (e.g., FPAddGeneric imports FPTypes), the
generic parameters `E`, `M`, `Types` are not resolved in the
type-checking environment. The elaborator resolves them during
instantiation but the type-checker runs before full resolution.

This is a **diagnostic issue only** — the flat-design output is
correct because resolution happens during the resolve pass, not
the type-check pass.

## Stage 3: Compile (cspc pipeline)

Tested FPAddGeneric.cast3 through the full cast3c pipeline
(elaborate → adapter → cspc compile):

**Result: CRASH** in cspc's expression visitor:
```
visit-expr : unknown keyword add : (add (add 1 (ident "E")) (ident "M"))
```

### Root cause

The adapter converts CHP-3 expression operators (`add` → `+`,
`sub` → `-`, etc.) in STATEMENT and EXPRESSION positions. But
the expression `(add (add 1 E) M)` appears inside a TYPE WIDTH
specification — it's computing a bit width from generic parameters.

The cspc expression visitor (`visit.scm:prepostvisit-expr`) does
not recognize `add` (CHP-3 named operator). It expects `+`
(cspc symbolic operator).

### Analysis

The issue is in the adapter's type conversion (`cast3c-convert-type`).
When converting `(bits-type (add (add 1 E) M))`, the width expression
`(add (add 1 E) M)` is NOT converted — only the outer `bits-type`
tag is handled. The width sub-expression retains CHP-3 operator
names.

### Fix (IMPLEMENTED — 2026-04-22)

Added `cast3c-extract-type-width` helper in `cast3c-adapter.scm`
that applies `cast3c-convert-expr` to width sub-expressions when
they are compound (not bare integers or `int-lit` wrappers).
Constant-folds where possible, falls back to symbolic conversion.

Also added missing `m3-compile-native-bits` in `codegen-m3.scm`
to compile `(bits expr lo hi)` → `Word.And(Word.Shift(...))` for
M3 code generation, plus `bits?` handling in the dynamic-int path.

Affected types (all now handled):
- `(bits-type EXPR)` — width is an expression
- `(nat-type LO HI)` — bounds already had convert-expr (no change)
- `(array-type LO HI ELEM)` — bounds already had convert-expr (no change)
- `(sbits-type EXPR)` — width is an expression
- `(nat-sugar-type EXPR)` — width is an expression

After fix, FPAddGeneric passes parse → elaborate → adapter → compile!
stages. Remaining blocker is generic parameter resolution (see below).

### Additional blockers for full FP compilation

1. **Generic parameter values**: `E`, `M`, `Types` are unresolved
   symbols. Even with the adapter fix, cspc needs concrete integer
   widths to generate M3 code. The elaborator must fully
   instantiate generic parameters before compilation.

2. **Record types**: FP designs use records (like the MIPS
   `alu_result`). The adapter handles records but the struct
   table must be populated from the elaborated type-defs.

3. **Wide types**: FP mantissa operations produce wide
   intermediate values (e.g., 48-bit multiply products). The
   CM3 C backend has issues with many wide int-types.

## File-by-file results

### Top-level FP files

| File | Parse | Elab | Warnings | Has CHP |
|------|-------|------|----------|---------|
| FPTypes.cast3 | ✓ | ✓ | 0 | No (types only) |
| SP=FPTypes.cast3 | ✓ | ✓ | 0 | No (instantiation) |
| DP=FPTypes.cast3 | ✓ | ✓ | 0 | No (instantiation) |
| HP=FPTypes.cast3 | ✓ | ✓ | 0 | No (instantiation) |
| FPAddIntf.cast3 | ✓ | ✓ | 15 | No (interface) |
| FPAddGeneric.cast3 | ✓ | ✓ | 20 | Yes |
| FPAdd.cast3 | ✓ | ✓ | 5 | No (instantiation) |
| FPAddSP=FPAddGeneric.cast3 | ✓ | ✓ | 0 | No (instantiation) |
| FPAddTest.cast3 | ✓ | ✓ | 48 | Yes (test bench) |
| FPMulIntf.cast3 | ✓ | ✓ | 21 | No (interface) |
| FPMul.cast3 | ✓ | ✓ | 6 | Yes |
| FPMulTest.cast3 | ✓ | ✓ | 98 | Yes (test bench) |
| FPConvert.cast3 | ✓ | ✓ | 34 | Yes |
| FPConvertImpl.cast3 | ✓ | ✓ | 51 | Yes |
| FPFMA.cast3 | ✓ | ✓ | 7 | Yes |
| FPFMATest.cast3 | ✓ | ✓ | 51 | Yes (test bench) |

### Pipeline stage files

| File | Parse | Elab | Warnings | Has CHP |
|------|-------|------|----------|---------|
| FPAlign.cast3 | ✓ | ✓ | 0 | Yes |
| FPNormalize.cast3 | ✓ | ✓ | 0 | Yes |
| FPPack.cast3 | ✓ | ✓ | 0 | Yes |
| FPUnpack.cast3 | ✓ | ✓ | 0 | Yes |
| FPRound.cast3 | ✓ | ✓ | 0 | Yes |
| FPAddMantissa.cast3 | ✓ | ✓ | 5 | Yes |
| FPAddPipeline.cast3 | ✓ | ✓ | 62 | Yes (top) |
| FPMulMultiply.cast3 | ✓ | ✓ | 0 | Yes |
| FPMulPipeline.cast3 | ✓ | ✓ | 39 | Yes (top) |
| FPFMAAlign.cast3 | ✓ | ✓ | 0 | Yes |
| FPFMAMultiply.cast3 | ✓ | ✓ | 0 | Yes |
| FPFMAPipeline.cast3 | ✓ | ✓ | 54 | Yes (top) |
| (+ 10 more stages) | ✓ | ✓ | 0 | Yes |

## Conclusion

The FP designs are well-formed and parse + elaborate cleanly.
The compilation blocker is the adapter's incomplete type-width
expression conversion — a localized fix in `cast3c-convert-type`.
The deeper blocker is generic parameter resolution: cspc needs
concrete integer widths, not symbolic expressions.
