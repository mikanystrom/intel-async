# Final Test Report — 2026-06-13

## Summary

| Suite | Total | Pass | Fail | Skip | Notes |
|-------|-------|------|------|------|-------|
| Type tests | 611 | 600 | 2 | 9 | 2 expected-fail (ghost runtime) |
| MiniMIPS | 1 | 1 | 0 | — | PASS: output = 42 |
| Parser tests | 1234 | 1212 | 0 | — | 22 expected-fail, 0 unexpected-pass |
| Design files | 110 | 110 | 0 | — | All parse OK |

## Type Tests (600/611)

### Failures (2) — expected-fail (ghost-type runtime errors)

1. **ghost-map-get-missing** (build-error): ghost map get on missing
   key — not yet implemented in the compiler.

2. **ghost-unwrap-none** (build-error): ghost unwrap of None value —
   not yet implemented in the compiler.

### Skip (9)

Tests without expected files or with infrastructure issues.

### Improvement vs June 9 baseline

- June 9: 585 pass
- June 13: 600 pass (+15)
- New tests added: 13 (div-truncated-zero, floored-div-zero,
  succ-last-error, pred-first-error, reduce-empty-sum, plus 8
  ghost/unbounded tests from upstream merges)

## MiniMIPS

- **Result:** PASS
- **Output:** 42
- **Warnings:** 0 undeclared-identifier warnings

## Parser Tests (1212/1234)

- **Pass:** 1212
- **Fail:** 0
- **Expected-fail:** 22 (known parser limitations)
- **Unexpected-pass:** 0

## Design Files (110/110)

All 110 .cast3 files across all designs parse successfully.

## Changes Since June 9

### Fixes (this branch)
1. Enum-array COMPILE-ERR — resolved-enum case in array-type-bounds
2. Represents-type onehot width — symbol→string comparison
3. Else guard resolution — chp3-resolve-else-guards
4. range-% — CHP-3 truncated modulo in interval analysis
5. Parser #144 — reject bare replicated guard
6. Enum ordinal dedup (2.1b) — enum-member-value shared function
7. Node accessor migration batches 1 and 5
8. array-type → array tag unification (#137)
9. peel-array for cspc open-array format
10. Open array Phase 2.2 — .i3 return type import
11. SIntNOps/UIntNOps import for signed record fields
12. UIntNOps for anon struct + procedure-signature types
13. Reduce empty range — identity element
14. succ(last(T)) / pred(first(T)) — runtime abort per LRM §13.14
15. Floored div/mod by zero — runtime abort per LRM §13.2
16. Parser test regression fixes from #144

### No Regressions
All failures are either pre-existing expected-fail tests or newly
added tests that document known tool limitations.
