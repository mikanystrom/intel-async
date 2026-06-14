# Final Full Test Report — 2026-06-14

## Summary

| Suite | Total | Pass | Fail | Skip | Notes |
|-------|-------|------|------|------|-------|
| Type tests | 609 | 608 | 1 | 0 | 1 non-deterministic timing test |
| MiniMIPS | 1 | 1 | 0 | — | PASS: output = 42 |
| Parser tests | 1236 | 1214 | 0 | — | 22 expected-fail, 0 unexpected-pass |
| Design files | 110 | 110 | 0 | — | All parse OK |

## Type Tests (608/609)

### Failures (1)

1. **timing-elapsed** (wrong-output): Non-deterministic simulation
   timing test. Output varies by run (1000–2100 range). Not a code bug.

### Improvement vs June 9 baseline

- June 9: 585 pass
- June 14: 608 pass (+23)

## MiniMIPS

- **Result:** PASS
- **Output:** 42

## Parser Tests (1214/1236)

- **Pass:** 1214 (including 2 newly converted from expected-error)
- **Fail:** 0
- **Expected-fail:** 22
- **Unexpected-pass:** 0

## Design Files (110/110)

All 110 .cast3 files parse successfully.

## All Fixes Applied (this branch, June 9–14)

1. Enum-array COMPILE-ERR — resolved-enum in array-type-bounds
2. Represents-type onehot width — symbol→string comparison
3. Else guard resolution — chp3-resolve-else-guards
4. range-% — CHP-3 truncated modulo interval analysis
5. Parser #144 — reject bare replicated guard
6. Enum ordinal dedup (2.1b) — enum-member-value
7. Node accessor migration batches 1 + 5
8. array-type → array tag unification (#137)
9. peel-array for cspc open-array format
10. Open array Phase 2.2 — .i3 return type import
11. SIntNOps/UIntNOps import — struct + var + signature types
12. Reduce empty range — identity element
13. succ(last(T)) / pred(first(T)) — runtime abort per LRM
14. Floored div/mod by zero — runtime abort per LRM
15. Parser test regressions — 5 expected.sexp + 14 expected-error
16. 16 expected files — strip stale simulation prefix
