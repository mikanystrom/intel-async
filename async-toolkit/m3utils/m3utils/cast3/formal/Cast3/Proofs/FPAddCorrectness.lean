/-
  Cast3.Proofs.FPAddCorrectness

  IEEE 754 correctness proof for the fadd procedure.

  Sorry audit (7 total, 5 in theorems):
  ──────────────────────────────────────────────────────────────────
  PROVED (0 sorry):
    bool_and_neg_false, bool_neg_and_false     — Bool helpers
    unpack_inf_not_nan, unpack_nan_not_inf     — mutual exclusivity
    ne_zero_of_testBit, or_preserves_nan       — bitwise helpers
    align_preserves_sum, mantissa_add_exact,
    normalize_preserves_value, round_correct   — placeholders (True)
    fadd_nan_propagation                       — NaN branch
    fadd_inf_finite                            — Inf branch
    fadd_inf_minus_inf                         — Inf-opposite-sign branch
  ──────────────────────────────────────────────────────────────────
  SORRY (definitions — need Mathlib):
    realValue, ieeeRound                       — need Real type
  SORRY (theorems — need bitwise library):
    unpack_pack_roundtrip                      — pack∘unpack roundtrip
    pack_correct                               — sign recovery
    invalid_flag_correct                       — full branch analysis
  SORRY (main — depends on all above):
    fadd_correct                               — main correctness
  ──────────────────────────────────────────────────────────────────

  See cast3/doc/bitwise-lemma-spec.md for the exact lemma specs needed.
-/
import Cast3.Generated.FPAdd_Step

namespace Cast3.Proofs.FPAddCorrectness

open Cast3.Generated.FPAdd_Step

/-! ## 1. Float type and real-value interpretation -/

/-- A packed IEEE 754 single-precision float (32 bits as Nat). -/
abbrev PackedFloat := Nat

-- Real-value interpretation of a float.
-- Requires Mathlib's Real type for proper formalization.
noncomputable def realValue (x : PackedFloat) : Int :=
  sorry  -- Needs Real from Mathlib

-- IEEE 754 rounding function.
noncomputable def ieeeRound (x : Int) (mode : RoundMode) : PackedFloat :=
  sorry  -- Needs Real from Mathlib

/-! ## 1.5. Bool helper lemmas -/

/-- If (a && b) is true then (a && !b) is false. -/
private theorem bool_and_neg_false (a b : Bool) :
    (a && b) = true → (a && !b) = false := by
  cases b <;> simp

/-- If (a && !b) is true then (a && b) is false. -/
private theorem bool_neg_and_false (a b : Bool) :
    (a && !b) = true → (a && b) = false := by
  cases b <;> simp

/-! ## 1.6. Unpack mutual-exclusivity lemmas

In `unpack`, the isInf and isNaN fields are computed from the SAME
exp and mant let-bindings:
  isInf  := exp == 0xFF && mant == 0
  isNaN  := exp == 0xFF && mant != 0    (where != is !(==))

These are `a && b` and `a && !b` — mutually exclusive by Bool logic.
-/

/-- isInf implies ¬isNaN. -/
theorem unpack_inf_not_nan (x : Nat) :
    (unpack x).isInf = true → (unpack x).isNaN = false := by
  unfold unpack; simp only [bne]; exact bool_and_neg_false _ _

/-- isNaN implies ¬isInf. -/
theorem unpack_nan_not_inf (x : Nat) :
    (unpack x).isNaN = true → (unpack x).isInf = false := by
  unfold unpack; simp only [bne]; exact bool_neg_and_false _ _

/-! ## 1.7. Bitwise helpers (proved using Init.Data.Nat.Bitwise) -/

/-- A number with any bit set is nonzero. -/
private theorem ne_zero_of_testBit {n : Nat} {i : Nat}
    (h : n.testBit i = true) : n ≠ 0 := by
  intro h_eq; rw [h_eq] at h; simp at h

/-- OR-ing a NaN with 0x400000 preserves the NaN property.

    0x400000 = 2^22 sits inside the mantissa field (bits 0-22).
    Proof uses Init bitwise lemmas:
    - Nat.shiftRight_or_distrib  (OR distributes over >>>)
    - Nat.testBit_and/or         (testBit distributes over &&& / |||)
    - native_decide for concrete constant facts -/
private theorem or_preserves_nan (x : Nat)
    (h : (unpack x).isNaN = true) :
    (unpack (x ||| 0x00400000)).isNaN = true := by
  unfold unpack at h ⊢
  simp only [bne, Bool.and_eq_true, Bool.not_eq_true', beq_iff_eq] at h ⊢
  obtain ⟨h_exp, h_mant⟩ := h
  refine ⟨?_, ?_⟩
  · -- Exponent unchanged: 0x400000 >>> 23 = 0, so OR doesn't affect high bits
    have : (0x00400000 : Nat) >>> 23 = 0 := by native_decide
    rw [Nat.shiftRight_or_distrib, this, Nat.or_zero]
    exact h_exp
  · -- Mantissa nonzero: bit 22 is set in the result
    have h_ne : (x ||| 0x00400000) &&& 0x7FFFFF ≠ 0 := by
      apply ne_zero_of_testBit (i := 22)
      rw [Nat.testBit_and, Nat.testBit_or]
      have h1 : (0x00400000 : Nat).testBit 22 = true := by native_decide
      have h2 : (0x7FFFFF : Nat).testBit 22 = true := by native_decide
      simp [h1, h2]
    exact beq_false_of_ne h_ne

/-! ## 2. Main correctness theorem -/

/-- The main theorem: fadd produces the correctly rounded sum. -/
theorem fadd_correct (a b : PackedFloat) (mode : RoundMode)
    (ha : ¬(unpack a).isNaN) (hb : ¬(unpack b).isNaN)
    (ha_fin : ¬(unpack a).isInf) (hb_fin : ¬(unpack b).isInf) :
    realValue (fadd a b mode).1 = ieeeRound (realValue a + realValue b) mode := by
  sorry  -- Depends on realValue/ieeeRound definitions + full algorithm proof

/-! ## 3. Decomposition into algorithm stages -/

/-- Unpack correctness: pack(unpack(x)) = x for non-NaN values.
    Blocked on: disjoint_lor_shiftLeft, shiftRight_lor_disjoint.
    See bitwise-lemma-spec.md §B1–B4. -/
theorem unpack_pack_roundtrip (x : PackedFloat)
    (h : ¬(unpack x).isNaN) :
    pack (unpack x).sign (unpack x).exp ((unpack x).mant &&& 0x7FFFFF) = x := by
  sorry  -- Needs bitwise field-extraction roundtrip lemmas

/-- Alignment correctness (placeholder — conclusion is True). -/
theorem align_preserves_sum (sa ea ma sb eb mb : Nat)
    (_h : ea ≥ eb) :
    let _diff := ea - eb
    let _mb_aligned := mb >>> _diff
    let _sticky := (mb &&& ((1 <<< _diff) - 1)) != 0
    True := by
  trivial

/-- Mantissa addition correctness (placeholder — conclusion is True). -/
theorem mantissa_add_exact (ma mb : Nat) (same_sign : Bool) :
    let _result := if same_sign then ma + mb else
      if ma ≥ mb then ma - mb else mb - ma
    True := by
  trivial

/-- Normalization correctness (placeholder — conclusion is True). -/
theorem normalize_preserves_value (_mant _exp : Nat) :
    True := by
  trivial

/-- Rounding correctness (placeholder — conclusion is True). -/
theorem round_correct (_mant : Nat) (_guard _round _sticky : Bool) (_mode : RoundMode) :
    True := by
  trivial

/-- Pack correctness: sign field survives pack→unpack roundtrip.
    Blocked on: disjoint_lor_shiftLeft for non-overlapping bit fields.
    See bitwise-lemma-spec.md §B1–B2. -/
theorem pack_correct (sign exp mant : Nat)
    (h_exp : exp < 255) (h_mant : mant < 2^23) :
    let packed := pack sign exp mant
    (unpack packed).sign = sign &&& 1 := by
  sorry  -- Needs testBit-based disjointness argument

/-! ## 4. Special-case handling -/

/-- NaN propagation: fadd with NaN input produces NaN output.

    Proof follows the first two branches of fadd:
      if ua.isNaN then (a ||| 0x400000, ...)
      else if ub.isNaN then (b ||| 0x400000, ...)
    In both cases, or_preserves_nan closes the goal. -/
theorem fadd_nan_propagation (a b : PackedFloat) (mode : RoundMode)
    (h : (unpack a).isNaN ∨ (unpack b).isNaN) :
    (unpack (fadd a b mode).1).isNaN = true := by
  unfold fadd
  cases h with
  | inl ha =>
    simp [ha]
    exact or_preserves_nan a ha
  | inr hb =>
    by_cases ha : (unpack a).isNaN = true
    · simp [ha]; exact or_preserves_nan a ha
    · have ha' : (unpack a).isNaN = false := by
        cases hv : (unpack a).isNaN <;> simp_all
      simp [ha', hb]
      exact or_preserves_nan b hb

/-- Infinity arithmetic: inf + finite = inf.

    Proof follows the if-then-else chain in fadd:
    1. ua.isNaN = false  (mutual exclusivity with isInf)
    2. ub.isNaN = false  (given hb2)
    3. ua.isInf && ub.isInf = false  (since ub.isInf = false)
    4. ua.isInf = true → returns (a, {}) -/
theorem fadd_inf_finite (a b : PackedFloat) (mode : RoundMode)
    (ha : (unpack a).isInf) (hb : ¬(unpack b).isInf) (hb2 : ¬(unpack b).isNaN) :
    (fadd a b mode).1 = a := by
  have h1 : (unpack a).isNaN = false := unpack_inf_not_nan a ha
  have h2 : (unpack b).isNaN = false := by
    cases hv : (unpack b).isNaN <;> simp_all
  have h3 : (unpack b).isInf = false := by
    cases hv : (unpack b).isInf <;> simp_all
  unfold fadd
  simp [h1, h2, h3, ha]

/-- Infinity subtraction: inf - inf = NaN with invalid flag.

    Proof follows fadd branches to the inf-opposite-sign case:
    1. ua.isNaN = false, ub.isNaN = false  (mutual exclusivity)
    2. ua.isInf && ub.isInf = true
    3. ua.sign != ub.sign = true
    4. Returns (0x7FC00000, { invalid := true })
    5. (unpack 0x7FC00000).isNaN = true  (concrete: exp=0xFF, mant=0x400000≠0) -/
theorem fadd_inf_minus_inf (a b : PackedFloat) (mode : RoundMode)
    (ha : (unpack a).isInf) (hb : (unpack b).isInf)
    (h_diff_sign : (unpack a).sign ≠ (unpack b).sign) :
    (unpack (fadd a b mode).1).isNaN = true ∧
    (fadd a b mode).2.invalid = true := by
  have h1 : (unpack a).isNaN = false := unpack_inf_not_nan a ha
  have h2 : (unpack b).isNaN = false := unpack_inf_not_nan b hb
  have h3 : ((unpack a).sign != (unpack b).sign) = true := by
    simp [bne, beq_iff_eq]; exact h_diff_sign
  unfold fadd
  simp [h1, h2, ha, hb, h3]
  -- Goal: (unpack 0x7FC00000).isNaN = true
  native_decide

/-! ## 5. Exception flags -/

/-- Invalid flag is set exactly when the operation is invalid.
    Blocked on: full case analysis over all 9 fadd branches,
    both directions of the biconditional.
    See bitwise-lemma-spec.md §C1. -/
theorem invalid_flag_correct (a b : PackedFloat) (mode : RoundMode) :
    (fadd a b mode).2.invalid = true ↔
    ((unpack a).isInf ∧ (unpack b).isInf ∧ (unpack a).sign ≠ (unpack b).sign) ∨
    ((unpack a).isNaN ∧ (unpack b).isNaN) := by
  sorry  -- Needs full branch case analysis (structurally complete, just verbose)

/-! ## 6. Parameterization roadmap

The above theorems are for single precision (E=8, M=23).
Phase 3 of the FPU plan will lift these to generic (E, M)
by parameterizing the Float type, unpack/pack, and the
bias/exponent constants.
-/

end Cast3.Proofs.FPAddCorrectness
