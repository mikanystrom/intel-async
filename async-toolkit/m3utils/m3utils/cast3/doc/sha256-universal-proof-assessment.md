# SHA-256 Universal Proof Assessment

**Agent**: D (proofs)
**Date**: 2026-04-08
**Question**: Is a universal proof (∀ inputs) of RTL-spec equivalence feasible in Lean 4?

## What We Have (T1: Concrete Proofs)

SHA256Refinement.lean contains five theorems, all using `native_decide`:

| Theorem | Statement | Method |
|---------|-----------|--------|
| `rtl_abc_correct` | RTL computes correct hash for "abc" | `native_decide` |
| `rtl_equals_spec_abc` | RTL = spec for "abc" | `rw` on two `native_decide` results |
| `rtl_schedule_matches_abc` | Shift register W[t] = messageSchedule for "abc" | `native_decide` |
| `rtl_eq_spec_zero` | RTL = spec for "abc" with zero initial state | `native_decide` |
| `rtl_eq_spec_zero_block` | RTL = spec for zero block with H0 | `native_decide` |

**These are honest T1 proofs**: the Lean kernel executes both sides on a
concrete input and confirms they are equal.  They have zero `sorry`, so
they are kernel-checked — but only for the specific inputs tested.

### Honesty note on current T3 classification

The existing docs classify SHA256Refinement.lean as "T3, 0 sorry."
This is technically correct (zero sorry markers, kernel-checked) but
**misleading**.  A `native_decide` proof on a concrete input does not
establish the universal claim.  It is a T1 proof *executed inside the
Lean kernel* — stronger than a testbench, weaker than a universal proof.

**Proposed reclassification**: T1+ (kernel-checked concrete instances).
True T3 requires `∀ (st : HashState) (blk : Array W32), ...`.

## What T3 Would Require

The universal theorem:

```lean
theorem rtl_eq_spec_universal :
    ∀ (st : HashState) (blk : Array W32),
      blk.size = 16 →
      rtlCompress st blk = compress st blk
```

This decomposes into two sub-lemmas:

### Sub-lemma 1: Shift register ≡ message schedule (the key lemma)

```lean
theorem shift_register_equiv :
    ∀ (blk : Array W32), blk.size = 16 →
      ∀ (t : Fin 64), rtlWtAt blk t = (messageSchedule blk)[t]
```

**Proof strategy**: Induction on `t` with loop invariant:

> At round t (for t ≥ 16), `wReg[i] = (messageSchedule blk)[t - 16 + i]`
> for all i ∈ {0, ..., 15}.

For t < 16: both sides return `blk[t]` directly — trivial.

For t ≥ 16: the shift register computes
`sigma1(wReg[14]) + wReg[9] + sigma0(wReg[1]) + wReg[0]`
which, by the invariant, equals
`sigma1(w[t-2]) + w[t-7] + sigma0(w[t-15]) + w[t-16]`
which is exactly the messageSchedule recurrence.

The shift operation then updates `wReg` to `[wReg[1], ..., wReg[15], wt]`,
maintaining the invariant for t+1.

**Mathematically**: straightforward induction.  No cleverness needed.

### Sub-lemma 2: Same W[t] → same compression result

Given sub-lemma 1, the compression rounds are structurally identical:
both compute `t1 = h + Σ1(e) + Ch(e,f,g) + K[t] + W[t]` and
`t2 = Σ0(a) + Maj(a,b,c)` with the same state update.

This follows by induction on the round number: if the states match at
round t and W[t] matches, then the states match at round t+1.

## Feasibility Verdict: Mathematically Trivial, Lean4 Engineering Hard

The proof is **mathematically straightforward** — it's a 64-step induction
with a clear invariant, no cleverness required.  Any human reviewer would
accept it in 30 seconds.

However, **mechanizing it in Lean 4 is a significant engineering effort**:

### Blocker 1: Array index arithmetic

Every `wReg[i]!` and `w[t]!` uses `Array.get!`, which panics on
out-of-bounds but carries no proof obligation.  A real proof needs
`Fin`-indexed access or explicit size invariants threaded through
every step.  The current code uses `!` (unsafe access) throughout.

Refactoring to proof-friendly array access means rewriting both
`messageSchedule` and `rtlStep` — substantial rework.

### Blocker 2: Loop invariant encoding

Lean 4 has no `for`-loop invariant mechanism.  The `Id.run do ... for`
in `messageSchedule` and `rtlRun` must be rewritten as tail-recursive
functions to enable structural induction.  The invariant (wReg contents
track the last 16 message schedule entries) must be stated as a
standalone lemma and proved by induction on the step count.

### Blocker 3: UInt32 reasoning

`native_decide` works for concrete `UInt32` values but not universally
quantified ones.  Universal `UInt32` proofs need `bv_omega` or manual
bitvector lemmas.  For this proof, the arithmetic is purely structural
(we never need to reason about *values*, only that both sides compute
the *same* expression) — so `rfl` and `congr` should suffice.  But
Lean's `UInt32` is `Fin (2^32)` under the hood, and even structural
equality proofs can require `Fin.val` unwrapping.

### Blocker 4: Heartbeat budget

Symbolic unfolding of 64 rounds may exceed `maxHeartbeats`.  The
concrete `native_decide` proofs already need `800000` heartbeats.
A symbolic proof that unfolds the loop would need careful staging
(prove the invariant once, apply it 64 times by induction rather
than unfolding).

### Effort estimate

Refactoring + proof: approximately 300–500 lines of Lean, requiring
expertise in Lean 4 array/bitvector libraries.  Not a weekend project.

## What I Can Do Now

1. **Document this assessment honestly** (this file) ✓
2. **Write the proof skeleton** with `sorry` for the hard parts,
   to show the structure is sound
3. **Reclassify existing proofs** from "T3" to "T1+" in status docs

## Recommendation

Keep the current `native_decide` proofs — they are valuable T1+ evidence
that the RTL model is correctly transcribed.  Add more test vectors
(two-block messages, all-zeros, all-ones) to increase confidence.

For true T3, the path is:
1. Rewrite `messageSchedule` and `rtlStep` with `Fin`-indexed arrays
2. State the shift-register invariant as a standalone lemma
3. Prove it by induction on `t`
4. Derive the full equivalence from sub-lemmas 1 and 2

This is feasible but requires dedicated effort.  It should be
prioritized after the multi-file import blocker (#1) is resolved,
since that blocks the SHA-256 trust chain at a more fundamental level.
