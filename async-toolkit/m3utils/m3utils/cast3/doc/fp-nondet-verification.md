# FPAdd Nondeterministic Guard Verification

Date: 2026-04-26

## Summary

This report tests whether the interpreter's randomized nondet guard
evaluation can catch semantic bugs in FPAddGeneric.cast3. The answer
is **no** — but not because the test is weak. The reason is more
fundamental: the FPAdd design uses `[]` (deterministic selection),
not `:` (nondeterministic selection), so guard shuffling doesn't
apply. The interpreter instead catches the bug through its
**deterministic mutual-exclusivity check**.

## Key Finding: Parser Preserves Selection Type

The parser distinguishes `[]` (deterministic, outputs `det-sel`) from
`:` (nondeterministic, outputs `sel`). Contrary to earlier analysis,
**FPAddGeneric.cast3 uses `[]` for all selections**, including the
special-case cascade.

Verification:
```
$ cast3fe FPAddGeneric.cast3 | grep -oE '\(sel\b|\(det-sel\b' | sort | uniq -c
  20 (det-sel
```

All 20 selections are `det-sel`. The source confirms:
```
[ a_is_nan = true ->
    ...
[] b_is_nan = true ->
    ...
[] a_is_inf = true & b_is_inf = true ->
```

These are `[]` separators (deterministic), not `:` (nondeterministic).

## Test Results

Ran 17 IEEE 754 edge cases through FPAddSP (E=8, M=23), 10 runs each:

| Test Case               | Result    | Status  |
|-------------------------|-----------|---------|
| 1.0 + 2.0              | 1077936128 (3.0) | Correct |
| NaN + 1.0              | 2143289344 (NaN) | Correct |
| 1.0 + NaN              | 2143289344 (NaN) | Correct |
| NaN(payload) + 1.0     | 2143346349       | Correct |
| sNaN + 1.0             | 2143289345       | Correct (*) |
| Inf + 1.0              | 2139095040 (Inf) | Correct |
| 0.0 + 1.0              | 1065353216 (1.0) | Correct |
| **NaN + NaN**          | **ERROR**        | **Bug caught** |
| **Inf + (-Inf)**       | **ERROR**        | **Bug caught** |
| **Inf + Inf**          | **ERROR**        | **Bug caught** |
| **(-Inf) + Inf**       | **ERROR**        | **Bug caught** |
| **(-Inf) + (-Inf)**    | **ERROR**        | **Bug caught** |
| **0.0 + (-0.0)**       | **ERROR**        | **Bug caught** |
| **(-0.0) + 0.0**       | **ERROR**        | **Bug caught** |
| **(-0.0) + (-0.0)**    | **ERROR**        | **Bug caught** |
| **NaN + Inf**          | **ERROR**        | **Bug caught** |
| **Inf + NaN**          | **ERROR**        | **Bug caught** |

(*) sNaN result differs from canonical quiet NaN — worth investigating
separately (IEEE 754 says sNaN should be quieted).

**All results are stable** — 10/10 identical results for every test.
No randomization effect (expected, since selections are deterministic).

## How the Bug Is Caught

The interpreter's `interp-sel-det` (deterministic selection handler)
evaluates ALL guards before choosing. If more than one guard is true
simultaneously, it reports:

```
ERROR: Deterministic selection error: 2 guards simultaneously true
(guards #0 1 — must be mutually exclusive)
```

This catches the following non-mutually-exclusive cases:

### NaN + NaN
- Guard 0: `a_is_nan = true` → TRUE
- Guard 1: `b_is_nan = true` → TRUE

Both guards true. IEEE 754 says "propagate first NaN", but the
code uses `[]` which requires mutual exclusivity.

### Inf + (-Inf)
- Guard 2: `a_is_inf = true & b_is_inf = true` → TRUE
- Guard 3: `a_is_inf = true` → TRUE
- Guard 4: `b_is_inf = true` → TRUE

Three guards simultaneously true. The compound guard (which returns
NaN for opposite-sign Inf) overlaps with the individual Inf guards
(which would incorrectly return Inf).

### NaN + Inf (and Inf + NaN)
- Guard 0: `a_is_nan = true` → TRUE (for NaN + Inf)
- Guard 4: `b_is_inf = true` → TRUE

Two guards true.

### 0.0 + (-0.0), (-0.0) + 0.0
- Guard 5: `a_is_zero & b_is_zero` → TRUE
- Guard 6: `a_is_zero` → TRUE
- Guard 7: `b_is_zero` → TRUE

Three guards true.

## Design Bug Analysis

FPAddGeneric.cast3 uses deterministic `[]` for a cascade that
requires priority ordering. The correct fix is either:

1. **Use `:` (nondeterministic selection)** — appropriate if the
   overlapping guards produce the same result (they don't all do,
   e.g., Inf + (-Inf) requires the compound guard to fire).

2. **Restructure with `is_special` flag** — sequential `#[` with
   an `is_special` flag (as InterpFadd.cast3 already does). This
   is deterministic and correct.

3. **Make guards mutually exclusive** — add negative conditions:
   ```
   [ a_is_nan & ~b_is_nan -> ...
   [] b_is_nan & ~a_is_nan -> ...
   [] a_is_nan & b_is_nan -> ...
   ```

## Conclusion

The interpreter's mutual-exclusivity check for `det-sel` is an
effective static-ish verification: it catches overlapping guard
conditions at runtime when they actually overlap. This found 10
distinct guard overlap bugs in FPAddGeneric.cast3's special-case
cascade.

The nondeterministic guard shuffling feature is irrelevant here
because the design uses `[]`, not `:`. If the design were changed
to use `:`, the shuffling would be relevant for detecting
priority-dependent behavior.

## Test Script

`cast3/scripts/run-fp-nondet-test.sh` — runs 17 edge cases,
10 iterations each, reports stability and correctness.
