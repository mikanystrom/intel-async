# Bitwise Lemma Spec for FP Add Correctness

Every remaining sorry in `FPAddCorrectness.lean` (excluding the 2 Mathlib-dependent
definitions and `fadd_correct` which depends on everything) is blocked on **bitwise
reasoning about `Nat`**. This document lists the exact lemma statements needed, whether
they exist in Lean 4 Init or Mathlib, and estimated effort.

## Available Init Lemmas (Lean 4.16.0)

These are **already available** — no imports needed:

| Lemma | Statement |
|-------|-----------|
| `Nat.testBit_and` | `(x &&& y).testBit i = (x.testBit i && y.testBit i)` |
| `Nat.testBit_or` | `(x \|\|\| y).testBit i = (x.testBit i \|\| y.testBit i)` |
| `Nat.testBit_shiftRight` | `(x >>> i).testBit j = x.testBit (i + j)` |
| `Nat.testBit_shiftLeft` | `(x <<< i).testBit j = (decide (j ≥ i) && x.testBit (j - i))` |
| `Nat.eq_of_testBit_eq` | `(∀ i, x.testBit i = y.testBit i) → x = y` |
| `Nat.testBit_two_pow` | `(2^n).testBit m = decide (n = m)` |
| `Nat.testBit_two_pow_sub_one` | `(2^n - 1).testBit i = decide (i < n)` |
| `Nat.testBit_lt_two_pow` | `x < 2^i → x.testBit i = false` |
| `Nat.shiftRight_or_distrib` | `(a \|\|\| b) >>> i = a >>> i \|\|\| b >>> i` |
| `Nat.shiftRight_and_distrib` | `(a &&& b) >>> i = a >>> i &&& b >>> i` |
| `Nat.and_pow_two_sub_one_eq_mod` | `x &&& (2^n - 1) = x % 2^n` |
| `Nat.or_zero` | `x \|\|\| 0 = x` |
| `beq_false_of_ne` | `a ≠ b → (a == b) = false` |

## Lemmas Needed Per Sorry

### §A. `or_preserves_nan` — **PROVED** (was the last blocker for fadd_nan_propagation)

Used `Nat.shiftRight_or_distrib`, `Nat.testBit_and`, `Nat.testBit_or`, `native_decide`
for constant facts. No additional lemmas needed.

### §B. `unpack_pack_roundtrip`

**Statement:** `pack (unpack x).sign (unpack x).exp ((unpack x).mant &&& 0x7FFFFF) = x`

This requires showing that the IEEE 754 32-bit encoding is invertible: extracting the
three fields (sign, exp, mant) and re-packing them recovers the original value.

**Approach:** Use `Nat.eq_of_testBit_eq` to reduce to a per-bit argument. For each bit
position `i` in `0..31`, show that `(pack sign exp mant).testBit i = x.testBit i`.

**Needed lemmas** (all provable from Init):

```lean
-- B1: OR of disjoint shifted fields
-- If a < 2^n and b < 2^m with n + m ≤ 32, then
-- (a <<< n ||| b).testBit i behaves as expected.
-- This follows directly from testBit_or + testBit_shiftLeft + testBit_lt_two_pow.
-- No separate lemma needed — just combine the Init lemmas.

-- B2: Shift-right then shift-left roundtrip for a single field
-- (x >>> k) <<< k = x &&& ~~~(2^k - 1)   (clear low bits)
-- Provable from testBit_shiftRight + testBit_shiftLeft.

-- B3: AND with mask extracts low bits
-- x &&& (2^k - 1) = x % 2^k
-- Already available: Nat.and_pow_two_sub_one_eq_mod

-- B4: x = (x >>> 31 &&& 1) <<< 31 ||| (x >>> 23 &&& 0xFF) <<< 23 ||| (x &&& 0x7FFFFF)
-- This is the main decomposition: a 32-bit value splits into sign|exp|mant.
-- Provable bit-by-bit using B1–B3 + testBit lemmas.
```

**Estimated effort:** 40–60 lines of Lean tactic proof. All lemmas from Init, no Mathlib.

### §C. `pack_correct`

**Statement:** `(unpack (pack sign exp mant)).sign = sign &&& 1`

A special case of unpack_pack_roundtrip for the sign field only.

**Approach:** Same testBit strategy. Show `(pack sign exp mant) >>> 31 &&& 1 = sign &&& 1`
by proving the exp and mant fields don't reach bit 31 (they're bounded by `exp < 255 < 2^8`
and `mant < 2^23`).

**Needed lemmas:**

```lean
-- C1: testBit of bounded value at high position is false
-- Already available: Nat.testBit_lt_two_pow

-- C2: (a <<< k).testBit i = false when i < k
-- Already available: Nat.testBit_shiftLeft (with decide (i ≥ k) = false)
```

**Estimated effort:** 20–30 lines. Subset of B4.

### §D. `invalid_flag_correct`

**Statement:** `(fadd a b mode).2.invalid = true ↔ (both-inf-opposite-sign ∨ both-NaN)`

**Approach:** This is NOT a bitwise lemma per se — it's a case analysis over all 9 branches
of `fadd`. The forward direction (→) requires showing that `.invalid = true` only in two
branches. The backward direction (←) is similar.

**Needed lemmas:**

```lean
-- D1: In the non-special branches, ExcFlags.invalid defaults to false.
-- Follows from the ExcFlags structure default: invalid := false.
-- No separate lemma needed.

-- D2: unpack_inf_not_nan, unpack_nan_not_inf (already proved)

-- D3: For the sorry branch (normal addition), the sorry'd result
-- has unknown flags. This theorem CANNOT be fully proved until
-- fadd's normal-case sorry is filled in.
```

**Estimated effort:** 40–60 lines for the special-case branches. BLOCKED on fadd's
normal-case sorry for completeness.

### §E. `fadd_correct` (main theorem)

Depends on: realValue, ieeeRound (Mathlib), unpack_pack_roundtrip, pack_correct,
and the currently sorry'd normal-case computation in `fadd` itself.

**BLOCKED on:**
1. Mathlib import for Real type
2. `fadd` normal-case implementation (currently sorry'd in FPAdd_Step.lean)
3. All stage lemmas (align, add, normalize, round, pack) with real statements

**Estimated effort:** Major — this is the multi-month FPU demonstrator goal.

## Summary

| Sorry | Blocked on | In Init? | Est. Lines | Priority |
|-------|-----------|----------|-----------|----------|
| `unpack_pack_roundtrip` | B1–B4 | YES | 40–60 | Medium |
| `pack_correct` | C1–C2 | YES | 20–30 | Medium |
| `invalid_flag_correct` | D1–D3 | Partially | 40–60 | Low (blocked on fadd sorry) |
| `fadd_correct` | Everything | No (Mathlib) | 500+ | Deferred |
| `realValue` | Mathlib Real | No | 20 | Deferred |
| `ieeeRound` | Mathlib Real | No | 50 | Deferred |

**Bottom line:** All bitwise lemmas needed are available in Lean 4.16.0 Init. No Mathlib
import is needed for the bitwise proofs. The proofs are mechanical (testBit decomposition)
but verbose. The main blocker for `fadd_correct` is the missing normal-case implementation
in `fadd` itself and the Mathlib Real type.
