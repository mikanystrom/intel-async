# FPAdd Nondeterministic Guard Findings

Date: 2026-04-24

## Summary

The Fisher-Yates shuffle added to `interp-sel-nd` randomizes guard
evaluation order in nondeterministic selections (`:` guards). This
report examines the impact on IEEE 754 floating-point adder designs.

## Key Finding: Interpreter Tests Are Not Affected

The four interpreter FP test files all **PASS consistently** across
multiple runs:

| Test                    | Result | Runs |
|-------------------------|--------|------|
| InterpFadd              | PASS   | 5/5  |
| InterpFaddComprehensive | PASS   | 5/5  |
| InterpFaddHP            | PASS   | 5/5  |
| InterpFaddPipeline      | PASS   | 5/5  |

**Reason**: These tests use sequential `#[` conditional skips with an
`is_special` flag, NOT nondeterministic `:` selection. The cascade is
deterministic by construction:

```
#[ (a_exp = EXP_MAX) & (a_mant # 0) ->
    result := a | QNAN_BIT; is_special := true ];
#[ is_special = false & (b_exp = EXP_MAX) & (b_mant # 0) ->
    result := b | QNAN_BIT; is_special := true ];
...
```

Each `#[` guard includes `is_special = false`, so once any special case
fires, all subsequent guards are false. The evaluation order of these
independent `#[` statements is irrelevant — they execute sequentially.

## The Real Design DOES Use Nondeterministic Selection

`FPAddGeneric.cast3` (the actual hardware design) uses `:` for both
priority cascades:

### Special-case cascade (lines 100-138)

```
[ a_is_nan = true ->
    result := a | QNAN_BIT; is_special := true
: b_is_nan = true ->
    result := b | QNAN_BIT; is_special := true
: a_is_inf = true & b_is_inf = true ->
    ...
: a_is_inf = true ->
    result := a; is_special := true
: b_is_inf = true ->
    result := b; is_special := true
: a_is_zero = true & b_is_zero = true ->
    ...
[] else -> skip
];
```

### Rounding mode cascade (lines 248-257)

```
[ mode = 0 -> round_up := ...  (* RNE *)
: mode = 1 -> round_up := false  (* RTZ *)
: mode = 2 -> round_up := ...  (* RDN *)
: mode = 3 -> round_up := ...  (* RUP *)
[] else -> round_up := false
];
```

## Analysis: Is the Nondeterminism a Bug?

### Special-case cascade: **No bug in practice, but fragile**

The guards are **mutually exclusive by IEEE 754 semantics**:
- A number cannot be both NaN and Inf (NaN has nonzero mantissa, Inf has zero)
- A number cannot be both NaN and zero
- A number cannot be both Inf and zero

The only overlap is `a_is_nan` vs `b_is_nan` when BOTH inputs are NaN.
IEEE 754 says "return either NaN" — so both orderings are valid. The
current cascade returns `a`'s NaN when both are NaN, but returning `b`'s
NaN would also be conformant.

The `a_is_inf & b_is_inf` case overlaps with `a_is_inf` and `b_is_inf`
alone, but the compound guard is more specific and would fire first in
any reasonable evaluation. With shuffling, if `a_is_inf` (alone) fires
before `a_is_inf & b_is_inf`, the result is still +Inf — which is wrong
for `Inf + (-Inf)` (should be NaN). **This is a real potential bug with
shuffled evaluation.**

### Rounding mode cascade: **No bug**

The mode values (0, 1, 2, 3) are mutually exclusive. Exactly one guard
is true at a time. Shuffling has no effect.

## Recommendation

The `FPAddGeneric.cast3` special-case cascade should use deterministic
`[]` guards (or sequential `#[` with flags like the interpreter tests)
to enforce IEEE 754 priority:

1. NaN (highest) — either operand NaN → propagate NaN
2. Inf ± Inf — same sign → Inf, different sign → NaN
3. Inf ± finite → Inf
4. Zero ± Zero → special sign rules
5. Zero ± finite → finite
6. Normal case (lowest)

Using `:` here is defensible because the guards are _almost_ mutually
exclusive, but the `Inf + (-Inf)` overlap makes it fragile. A
deterministic cascade would be both safer and clearer.

## Test Coverage

The interpreter tests cover all edge cases thoroughly (103 vectors in
InterpFaddComprehensive), including:
- NaN + finite, finite + NaN, NaN + NaN (tests 43-51)
- Inf + (-Inf), (-Inf) + Inf (tests 40-41)
- 0.0 + 0.0, (-0.0) + 0.0, 0.0 + (-0.0), (-0.0) + (-0.0) (tests 28-31)
- Denormals, overflow, underflow, cancellation (tests 52-65)

These pass because the tests use deterministic `#[`, not `:`.
