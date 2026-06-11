# Final Test Report — 2026-06-11

## Summary

| Suite | Total | Pass | Fail | Skip | Notes |
|-------|-------|------|------|------|-------|
| Type tests | 598 | 587 | 2 | 9 | 2 expected-fail (LRM gaps) |
| MiniMIPS | 1 | 1 | 0 | — | PASS: output = 42 |
| Parser tests | 1224 | 1203 | 0 | — | 21 expected-fail, 0 unexpected-pass |
| Design files | 110 | 110 | 0 | — | All parse OK |

## Type Tests (587/598)

### Failures (2) — both are EXPECTED-FAIL (LRM gap tests)

1. **reduce-empty-sum** (build-error): `(+ i : 0 : i)` — loop-expression
   not yet implemented in the lowerer.  Correct behavior per LRM: return 0
   (additive identity for empty reduction).

2. **succ-last-error** (should-abort): `succ(blue)` where blue is the
   last enum value — should abort at runtime.  Currently wraps instead
   of aborting.

### Skip (9)

Tests without expected files or with infrastructure issues.

### Improvement vs June 9 baseline

- June 9: 585 pass, ~8 fail
- June 11: 587 pass, 2 fail (+2 pass from new passing tests, ~6 fixes)

## MiniMIPS

- **Result:** PASS
- **Output:** 42
- **Warnings:** 0 undeclared-identifier warnings

## Parser Tests (1203/1224)

- **Pass:** 1203
- **Fail:** 0
- **Expected-fail:** 21 (known parser limitations)
- **Unexpected-pass:** 0

## Design Files (110/110)

All 110 .cast3 files across all designs parse successfully.

## Fixes Applied This Session

1. **SIntNOps/UIntNOps import** — codegen now generates Ops modules for
   variable types, struct field types, AND procedure-signature types
   (fixes ~35 sbits/int record tests and ~5 anonymous record tests)

2. **array-type → array tag unification** (#137) — single tag everywhere,
   formal-declared-type double-convert fix, array-type-bounds range handling

3. **Represents-type onehot width** — symbol→string comparison fix

4. **Else guard resolution** — chp3-resolve-else-guards for selections

5. **range-%** — CHP-3 truncated modulo in interval analysis

6. **Parser #144** — reject bare replicated guard, update test expectations

7. **Open array Phase 2.2** — .i3 return type import fix

8. **Enum ordinal dedup (2.1b)** — enum-member-value shared function

9. **Node accessor migration** — formal (batch 1), recv/send (batch 5)

10. **Enum-array-type bounds** — resolved-enum case in array-type-bounds

11. **peel-array** — open-array cspc format fix

## No Regressions

All failures are either pre-existing expected-fail tests or newly added
LRM gap tests that document known tool limitations.
