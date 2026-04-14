/-
  Cast3.Proofs.FPAddCorrectness

  IEEE 754 correctness proof for the fadd procedure.

  Sorry audit (2 total):
  ──────────────────────────────────────────────────────────────────
  PROVED (0 sorry):
    realValue, ieeeRound                       — concrete definitions
    unpack_pack_roundtrip, pack_correct        — via BitwiseLib
    fadd_nan_propagation, fadd_inf_finite,
    fadd_inf_minus_inf                         — special-case proofs
    invalid_flag_backward                      — ← direction
    fadd_correct_zero_zero                     — concrete case
  SORRY (2 — blocked on fadd's normal-case sorry in FPAdd_Step.lean):
    invalid_flag_correct                       — → direction needs normal case
    fadd_correct                               — main theorem
  ──────────────────────────────────────────────────────────────────
-/
import Cast3.Generated.FPAdd_Step
import Cast3.Proofs.BitwiseLib

namespace Cast3.Proofs.FPAddCorrectness

open Cast3.Generated.FPAdd_Step

/-! ## 1. Float type and real-value interpretation -/

/-- A packed IEEE 754 single-precision float (32 bits as Nat). -/
abbrev PackedFloat := Nat

/-- The mathematical value of a packed float, represented as
    a scaled integer (× 2^150 for single precision).

    This gives an EXACT integer for all finite SP values:
    - Normal:   sign × (2^23 + mant) × 2^exp
    - Denormal: sign × mant × 2
    - Zero:     0
    - NaN/Inf:  0 (no finite real value)

    The scale factor 2^150 = 2^(bias + M) = 2^(127 + 23) ensures
    all finite SP values map to integers. -/
def realValue (x : PackedFloat) : Int :=
  let u := unpack x
  if u.isNaN || u.isInf then 0
  else if u.isZero then 0
  else
    let sign : Int := if u.sign == 1 then -1 else 1
    if u.exp == 0 then
      -- Denormal: effective exponent is 1 (not 0)
      -- value × 2^150 = sign × mant × 2^1
      sign * (u.mant : Int) * 2
    else
      -- Normal: mant includes implicit 1 at bit 23
      -- value × 2^150 = sign × mant × 2^exp
      sign * (u.mant : Int) * (2 : Int) ^ u.exp

/-- IEEE 754 rounding: given a scaled integer value, return the
    scaled integer value of the nearest representable SP float.

    For exact results (no rounding needed), this is the identity.
    For inexact results, it rounds to the nearest SP value per the mode.

    Implementation: find the exponent, extract mantissa, round, repack.
    Simplified version handles the common case; full version is complex. -/
def ieeeRound (x : Int) (mode : RoundMode) : Int :=
  if x == 0 then 0
  else
    let abs_x := x.natAbs
    -- Find the position of the highest set bit
    let msb := abs_x.log2
    -- For a normal SP float, the mantissa occupies bits [msb:msb-23]
    -- The guard bit is at msb-24, round bit at msb-25
    if msb < 24 then
      -- Value fits in mantissa without rounding
      x
    else
      let shift := msb - 23  -- how many bits to discard
      let mantissa := abs_x >>> shift
      let discarded := abs_x &&& ((1 <<< shift) - 1)
      let half := 1 <<< (shift - 1)
      let rounded_mant := match mode with
        | .RNE =>
          if discarded > half then mantissa + 1
          else if discarded < half then mantissa
          else if mantissa &&& 1 != 0 then mantissa + 1  -- ties to even
          else mantissa
        | .RTZ => mantissa
        | .RDN => if x < 0 && discarded != 0 then mantissa + 1 else mantissa
        | .RUP => if x > 0 && discarded != 0 then mantissa + 1 else mantissa
      let result := rounded_mant <<< shift
      if x < 0 then -(result : Int) else (result : Int)

/-! ## 1.5. Bool helper lemmas -/

/-- If (a && b) is true then (a && !b) is false. -/
private theorem bool_and_neg_false (a b : Bool) :
    (a && b) = true → (a && !b) = false := by
  cases b <;> simp

/-- If (a && !b) is true then (a && b) is false. -/
private theorem bool_neg_and_false (a b : Bool) :
    (a && !b) = true → (a && b) = false := by
  cases b <;> simp

/-! ## 1.6. Unpack mutual-exclusivity lemmas -/

/-- isInf implies ¬isNaN. -/
theorem unpack_inf_not_nan (x : Nat) :
    (unpack x).isInf = true → (unpack x).isNaN = false := by
  unfold unpack; simp only [bne]; exact bool_and_neg_false _ _

/-- isNaN implies ¬isInf. -/
theorem unpack_nan_not_inf (x : Nat) :
    (unpack x).isNaN = true → (unpack x).isInf = false := by
  unfold unpack; simp only [bne]; exact bool_neg_and_false _ _

/-! ## 1.7. Bitwise helpers -/

private theorem ne_zero_of_testBit {n : Nat} {i : Nat}
    (h : n.testBit i = true) : n ≠ 0 := by
  intro h_eq; rw [h_eq] at h; simp at h

private theorem or_preserves_nan (x : Nat)
    (h : (unpack x).isNaN = true) :
    (unpack (x ||| 0x00400000)).isNaN = true := by
  unfold unpack at h ⊢
  simp only [bne, Bool.and_eq_true, Bool.not_eq_true', beq_iff_eq] at h ⊢
  obtain ⟨h_exp, h_mant⟩ := h
  refine ⟨?_, ?_⟩
  · have : (0x00400000 : Nat) >>> 23 = 0 := by native_decide
    rw [Nat.shiftRight_or_distrib, this, Nat.or_zero]; exact h_exp
  · have h_ne : (x ||| 0x00400000) &&& 0x7FFFFF ≠ 0 := by
      apply ne_zero_of_testBit (i := 22)
      rw [Nat.testBit_and, Nat.testBit_or]
      have h1 : (0x00400000 : Nat).testBit 22 = true := by native_decide
      have h2 : (0x7FFFFF : Nat).testBit 22 = true := by native_decide
      simp [h1, h2]
    exact beq_false_of_ne h_ne

/-! ## 2. Main correctness theorem -/

/-- The main theorem: fadd produces the correctly rounded sum.
    BLOCKED: fadd has sorry in the normal case (FPAdd_Step.lean:84).
    All special cases are handled by separate theorems below. -/
theorem fadd_correct (a b : PackedFloat) (mode : RoundMode)
    (ha : ¬(unpack a).isNaN) (hb : ¬(unpack b).isNaN)
    (ha_fin : ¬(unpack a).isInf) (hb_fin : ¬(unpack b).isInf) :
    realValue (fadd a b mode).1 = ieeeRound (realValue a + realValue b) mode := by
  sorry  -- BLOCKED: fadd's normal case is sorry'd in FPAdd_Step.lean

/-! ## 3. Decomposition into algorithm stages -/

/-- Unpack correctness: pack(unpack(x)) = x for 32-bit values. -/
theorem unpack_pack_roundtrip (x : PackedFloat) (hx : x < 2^32) :
    pack (unpack x).sign (unpack x).exp ((unpack x).mant &&& 0x7FFFFF) = x := by
  have h_mant : (unpack x).mant &&& 0x7FFFFF = x &&& 0x7FFFFF := by
    unfold unpack; simp only []
    split
    · exact Cast3.Proofs.BitwiseLib.mant_strip_or_high x
    · exact Cast3.Proofs.BitwiseLib.and_assoc_self x 0x7FFFFF
  rw [h_mant]
  simp only [unpack, pack]
  rw [Cast3.Proofs.BitwiseLib.and_assoc_self, Cast3.Proofs.BitwiseLib.and_assoc_self,
      Cast3.Proofs.BitwiseLib.and_assoc_self]
  exact Cast3.Proofs.BitwiseLib.decompose_32 x hx

/-- Alignment correctness (placeholder — conclusion is True). -/
theorem align_preserves_sum (sa ea ma sb eb mb : Nat) (_h : ea ≥ eb) :
    let _diff := ea - eb; let _mb_aligned := mb >>> _diff
    let _sticky := (mb &&& ((1 <<< _diff) - 1)) != 0
    True := by trivial

/-- Mantissa addition correctness (placeholder). -/
theorem mantissa_add_exact (ma mb : Nat) (same_sign : Bool) :
    let _result := if same_sign then ma + mb else
      if ma ≥ mb then ma - mb else mb - ma
    True := by trivial

/-- Normalization correctness (placeholder). -/
theorem normalize_preserves_value (_mant _exp : Nat) : True := by trivial

/-- Rounding correctness (placeholder). -/
theorem round_correct (_mant : Nat) (_guard _round _sticky : Bool) (_mode : RoundMode) :
    True := by trivial

/-- Pack correctness: sign field survives pack→unpack roundtrip. -/
theorem pack_correct (sign exp mant : Nat)
    (_h_exp : exp < 255) (_h_mant : mant < 2^23) :
    let packed := pack sign exp mant
    (unpack packed).sign = sign &&& 1 := by
  simp only [unpack, pack]
  exact Cast3.Proofs.BitwiseLib.sign_field_roundtrip sign exp mant

/-! ## 4. Special-case handling -/

/-- NaN propagation. -/
theorem fadd_nan_propagation (a b : PackedFloat) (mode : RoundMode)
    (h : (unpack a).isNaN ∨ (unpack b).isNaN) :
    (unpack (fadd a b mode).1).isNaN = true := by
  unfold fadd
  cases h with
  | inl ha => simp [ha]; exact or_preserves_nan a ha
  | inr hb =>
    by_cases ha : (unpack a).isNaN = true
    · simp [ha]; exact or_preserves_nan a ha
    · have ha' : (unpack a).isNaN = false := by cases hv : (unpack a).isNaN <;> simp_all
      simp [ha', hb]; exact or_preserves_nan b hb

/-- Infinity + finite = infinity. -/
theorem fadd_inf_finite (a b : PackedFloat) (mode : RoundMode)
    (ha : (unpack a).isInf) (hb : ¬(unpack b).isInf) (hb2 : ¬(unpack b).isNaN) :
    (fadd a b mode).1 = a := by
  have h1 : (unpack a).isNaN = false := unpack_inf_not_nan a ha
  have h2 : (unpack b).isNaN = false := by cases hv : (unpack b).isNaN <;> simp_all
  have h3 : (unpack b).isInf = false := by cases hv : (unpack b).isInf <;> simp_all
  unfold fadd; simp [h1, h2, h3, ha]

/-- Inf - Inf = NaN with invalid flag. -/
theorem fadd_inf_minus_inf (a b : PackedFloat) (mode : RoundMode)
    (ha : (unpack a).isInf) (hb : (unpack b).isInf)
    (h_diff_sign : (unpack a).sign ≠ (unpack b).sign) :
    (unpack (fadd a b mode).1).isNaN = true ∧
    (fadd a b mode).2.invalid = true := by
  have h1 : (unpack a).isNaN = false := unpack_inf_not_nan a ha
  have h2 : (unpack b).isNaN = false := unpack_inf_not_nan b hb
  have h3 : ((unpack a).sign != (unpack b).sign) = true := by
    simp [bne, beq_iff_eq]; exact h_diff_sign
  unfold fadd; simp [h1, h2, ha, hb, h3]; native_decide

/-! ## 5. Exception flags -/

/-- Invalid flag backward direction: the two invalid cases DO set the flag.
    This is provable because it only needs the special-case branches of fadd. -/
theorem invalid_flag_backward (a b : PackedFloat) (mode : RoundMode) :
    ((unpack a).isInf ∧ (unpack b).isInf ∧ (unpack a).sign ≠ (unpack b).sign) ∨
    ((unpack a).isNaN ∧ (unpack b).isNaN) →
    (fadd a b mode).2.invalid = true := by
  intro h
  cases h with
  | inl h_inf =>
    obtain ⟨ha_inf, hb_inf, h_sign⟩ := h_inf
    exact (fadd_inf_minus_inf a b mode ha_inf hb_inf h_sign).2
  | inr h_nan =>
    obtain ⟨ha_nan, hb_nan⟩ := h_nan
    -- Both NaN: fadd takes the first branch, invalid = ub.isNaN = true
    unfold fadd; simp [ha_nan, hb_nan]

/-- Invalid flag full biconditional.
    BLOCKED: forward direction needs fadd's normal case to NOT set invalid.
    Since fadd has sorry there, the flag behavior is unknown for normals. -/
theorem invalid_flag_correct (a b : PackedFloat) (mode : RoundMode) :
    (fadd a b mode).2.invalid = true ↔
    ((unpack a).isInf ∧ (unpack b).isInf ∧ (unpack a).sign ≠ (unpack b).sign) ∨
    ((unpack a).isNaN ∧ (unpack b).isNaN) := by
  sorry  -- BLOCKED: → direction needs fadd's normal case (sorry in FPAdd_Step.lean)

/-! ## 6. Concrete correctness checks -/

/-- fadd(0, 0, RNE) = 0 with correct realValue.
    Note: can't use native_decide because fadd has sorry in normal case.
    But the zero+zero case doesn't reach the sorry branch, so simp works. -/
theorem fadd_correct_zero_zero :
    realValue (fadd 0 0 .RNE).1 = ieeeRound (realValue 0 + realValue 0) .RNE := by
  simp [fadd, unpack, pack, realValue, ieeeRound]

/-- fadd(+0, -0, RNE) = +0. -/
theorem fadd_correct_pzero_nzero :
    (fadd 0 0x80000000 .RNE).1 = 0 := by
  simp [fadd, unpack, pack]; decide

end Cast3.Proofs.FPAddCorrectness
