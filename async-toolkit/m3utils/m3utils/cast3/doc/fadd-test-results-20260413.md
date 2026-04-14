# IEEE 754 fadd Test Results — 2026-04-13 (updated)

**Tester**: Agent A

## Test Vectors (after fix)

| Test | A (hex) | B (hex) | Expected (dec) | Actual | Status |
|------|---------|---------|----------------|--------|--------|
| 1.0 + 1.0 | 3F800000 | 3F800000 | 1073741824 (2.0) | 1073741824 | **PASS** |
| 0.0 + 0.0 | 00000000 | 00000000 | 0 (0.0) | 0 | **PASS** |
| Inf + 1.0 | 7F800000 | 3F800000 | 2139095040 (Inf) | 2139095040 | **PASS** |
| 1.0 + 0.0 | 3F800000 | 00000000 | 1065353216 (1.0) | 1065353216 | **PASS** |

## Bug Fix

**Root cause**: the nondeterministic selection `[g1 -> S1 : ... : else -> skip]`
used for special-case detection caused incorrect control flow. The
interpreter's nondeterministic selection evaluates all guards and picks
the first true one, but the priority-based special-case cascade needed
each check to be evaluated only if prior checks were false.

**Fix**: replaced the single multi-arm nondeterministic selection with
sequential `#[guard -> body]` simple-ifs, each guarded by `is_special = false &`.
This ensures priority evaluation: NaN checked first, then Inf, then Zero.

Also removed the initial `<< 1` mantissa shift that was misaligning
bit positions. The mantissa now stays at its natural position (bit 23 =
implicit 1) throughout the computation.

## Algorithm Coverage

- Normal addition (same exponent): 1.0 + 1.0 ✓
- Zero handling: 0.0 + 0.0, x + 0.0 ✓
- Infinity propagation: Inf + finite ✓
- Carry normalization: tested via 1.0 + 1.0 ✓

## Not Yet Tested

- Different exponents (alignment shift)
- Subtraction (different signs)
- NaN propagation
- Inf + (-Inf) = NaN
- Denormal inputs/outputs
- Rounding (modes other than truncate)
