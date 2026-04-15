# cast3c Native Integer Audit

Date: April 15, 2026.
Agent: A.

## Purpose

Verify that cast3c's adapter produces type widths that allow cspc's
codegen to classify all expressions as `native` (Word.T, fast) rather
than `dynamic` (DynamicInt, 100x slower) or `wide` (Mpz, slowest).

The classification depends on the WIDTH field in cspc's type tuple
`(integer signed? unsigned? WIDTH range)`:
- Width <= 63 (unsigned) or <= 64 (signed) -> native
- Width = () (unbounded) -> dynamic
- Width > 64 -> wide

## Adapter Type Conversion Analysis

| CHP-3 type | Example | cspc output | Width | Classification |
|------------|---------|-------------|-------|----------------|
| `nat-sugar-type` | `nat[8]` | `(integer #f #f 8 ())` | 8 | native |
| `bits-type` | `bits[32]` | `(integer #f #f 32 ())` | 32 | native |
| `sbits-type` | `sbits[16]` | `(integer #f #t 16 ())` | 16 | native |
| `nat-type` (const) | `nat[0..255]` | `(integer #f #f 8 ())` | 8 | native |
| `int-type` (const) | `int[-128..127]` | `(integer #f #t 8 ())` | 8 | native |
| `bool-type` | `bool` | `(integer #f #f 1 ())` | 1 | native |
| `nat-unbounded` | `nat` | `(integer #f #f () ())` | () | **dynamic** |
| `int-unbounded` | `int` | `(integer #f #t () ())` | () | **dynamic** |
| `named-type` (resolved) | `word` | `(integer #f #f 32 ())` | 32 | native |
| `named-type` (unresolved) | `mystery` | `(integer #f #f () ())` | () | **dynamic** |
| `nat-type` (non-const) | `nat[0..N]` | `(integer #f #f () ())` | () | **dynamic** |

Correctly dynamic: `nat-unbounded`, `int-unbounded` (these genuinely
have no bound and must use arbitrary precision).

Potential concern: `named-type` falls back to `()` width with a
warning if not found in the record type registry or the
`*cast3c-type-widths*` table. The `cast3c-process-type-defs!` function
populates this table from `type-def` nodes in the S-expression, so
elaborated files should have all types resolved.

## Test Results

### Buffer (`*[ L?x; R!x ]`, nat[8])

| Metric | Value |
|--------|-------|
| Total classify-expr-type calls | 1 |
| Native | 1 |
| Dynamic | 0 |
| Wide | 0 |
| dynamics list | () |
| wides list | () |
| Warnings | 0 |

Variable `x`: `UInt9.T` (9 bits after cspc's interval widening pass).

### Counter (`*[ i < 10 -> R!i; i := i + 1 ]`, nat[8])

| Metric | Value |
|--------|-------|
| Total classify-expr-type calls | 10 |
| Native | 10 |
| Dynamic | 0 |
| Wide | 0 |
| dynamics list | () |
| wides list | () |
| Warnings | 0 |

### MIPS sequential spec (~34 variables, 3 record types)

| Metric | Value |
|--------|-------|
| Total classify-expr-type calls | 996 |
| Native | 996 |
| Dynamic | 0 |
| Wide | 0 |
| dynamics list | () |
| wides list | () |
| Warnings | 0 |

All 34 user variables use concrete `UInt*` types:
- `pc`, `instr`, `rf`, `itf`, `jtf`, `target`, `branch_target`: UInt33.T
- `op`, `funct_v`: UInt7.T
- `rs`, `rt`, `rd`: UInt6.T
- `jtarget`: UInt27.T
- `imm`: UInt20.T
- `addr`: UInt21.T
- `running`, `taken`, `in_delay_slot`, `branch_pending`: UInt2.T
- `mem`: ARRAY OF UInt9.T
- `reg`, `cp0`: ARRAY OF UInt33.T / UInt1.T

Record types correctly registered:
- `rtype_fields`: 6 fields, 32 bits
- `itype_fields`: 4 fields, 32 bits
- `jtype_fields`: 2 fields, 32 bits

Named types (`opfield`, `regidx`, `shamt`, `funct`) resolved via record
field widths. No unresolved named-type warnings.

The DynamicInt references in the generated M3 code (9 occurrences) are
all cspc infrastructure (scratch variables `a,b,c`, dynamic pack/unpack
variant procedures), not CHP-3 user variables.

## Conclusion

**cast3c's adapter produces correct type widths.** All three test
designs (buffer, counter, MIPS) achieve 100% native classification
with zero dynamic or wide variables. The adapter matches cspc's type
width semantics for all concrete CHP-3 types.

The only path to dynamic classification is:
1. `nat-unbounded` / `int-unbounded` (correct — genuinely unbounded)
2. Unresolved `named-type` (warned at compile time)
3. `nat-type` / `int-type` with non-constant bounds (rare edge case)

None of these occur in the current test suite.
