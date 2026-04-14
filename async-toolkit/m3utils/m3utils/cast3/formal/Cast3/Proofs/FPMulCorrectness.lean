/-
  Cast3.Proofs.FPMulCorrectness

  IEEE 754 correctness proof scaffolding for the fmul procedure.

  Main theorem: for all inputs a, b and rounding mode m,
    fmul(a, b, m) = round_m(real(a) × real(b))

  Proof structure mirrors FPAddCorrectness:
  - Special-case lemmas proved by symbolic branch-following
  - Normal-case theorem sorry'd (depends on realValue + full algorithm proof)

  Sorry audit:
    0 sorry in special-case proofs (7 cases)
    2 sorry in main theorem + sign correctness
-/
import Cast3.Generated.FPMul_Step
import Cast3.Proofs.FPAddCorrectness  -- for realValue, ieeeRound, PackedFloat

namespace Cast3.Proofs.FPMulCorrectness

open Cast3.Generated.FPAdd_Step (RoundMode ExcFlags unpack pack)
open Cast3.Generated.FPMul_Step (fmul)
open Cast3.Proofs.FPAddCorrectness (PackedFloat)

/-! ## 1. Reuse mutual-exclusivity lemmas from FPAddCorrectness -/

-- unpack_inf_not_nan and unpack_nan_not_inf are available via FPAddCorrectness

/-! ## 1.5. Mutual exclusivity helpers -/

/-- isInf implies ¬isZero (exp == 0xFF vs exp == 0). -/
private theorem unpack_inf_not_zero (x : Nat) :
    (unpack x).isInf = true → (unpack x).isZero = false := by
  unfold unpack; simp only []
  intro h_inf
  simp only [Bool.and_eq_true, beq_iff_eq] at h_inf
  -- h_inf.1 : (x >>> 23) &&& 0xFF = 0xFF
  cases hv : ((x >>> 23) &&& 0xFF == 0) <;> simp [hv]
  rw [beq_iff_eq] at hv; omega

/-- isZero implies ¬isInf. -/
private theorem unpack_zero_not_inf (x : Nat) :
    (unpack x).isZero = true → (unpack x).isInf = false := by
  unfold unpack; simp only []
  intro h_zero
  simp only [Bool.and_eq_true, beq_iff_eq] at h_zero
  -- h_zero.1 : (x >>> 23) &&& 0xFF = 0
  cases hv : ((x >>> 23) &&& 0xFF == 0xFF) <;> simp [hv]
  rw [beq_iff_eq] at hv; omega

/-! ## 2. Special-case theorems -/

/-- NaN(a) × anything = NaN. -/
theorem fmul_nan_a (a b : PackedFloat) (mode : RoundMode)
    (h : (unpack a).isNaN = true) :
    (fmul a b mode).1 = a ||| 0x00400000 := by
  simp [fmul, h]

/-- anything × NaN(b) = NaN. -/
theorem fmul_nan_b (a b : PackedFloat) (mode : RoundMode)
    (ha : (unpack a).isNaN = false) (hb : (unpack b).isNaN = true) :
    (fmul a b mode).1 = b ||| 0x00400000 := by
  simp [fmul, ha, hb]

/-- Inf × 0 = NaN with invalid flag. -/
theorem fmul_inf_zero (a b : PackedFloat) (mode : RoundMode)
    (ha_nan : (unpack a).isNaN = false) (hb_nan : (unpack b).isNaN = false)
    (ha_inf : (unpack a).isInf = true) (hb_zero : (unpack b).isZero = true) :
    (fmul a b mode).1 = 0x7FC00000 ∧
    (fmul a b mode).2.invalid = true := by
  simp [fmul, ha_nan, hb_nan, ha_inf, hb_zero]

/-- 0 × Inf = NaN with invalid flag. -/
theorem fmul_zero_inf (a b : PackedFloat) (mode : RoundMode)
    (ha_nan : (unpack a).isNaN = false) (hb_nan : (unpack b).isNaN = false)
    (ha_inf : (unpack a).isInf = false)
    (hb_inf : (unpack b).isInf = true) (ha_zero : (unpack a).isZero = true) :
    (fmul a b mode).1 = 0x7FC00000 ∧
    (fmul a b mode).2.invalid = true := by
  simp [fmul, ha_nan, hb_nan, ha_inf, hb_inf, ha_zero]

/-- Inf × finite = Inf with correct sign. -/
theorem fmul_inf_finite (a b : PackedFloat) (mode : RoundMode)
    (ha_nan : (unpack a).isNaN = false) (hb_nan : (unpack b).isNaN = false)
    (ha_inf : (unpack a).isInf = true) (hb_zero : (unpack b).isZero = false) :
    (fmul a b mode).1 = pack ((unpack a).sign ^^^ (unpack b).sign) 0xFF 0 := by
  have ha_nz : (unpack a).isZero = false := unpack_inf_not_zero a ha_inf
  simp [fmul, ha_nan, hb_nan, ha_inf, hb_zero, ha_nz]

/-- finite × Inf = Inf with correct sign. -/
theorem fmul_finite_inf (a b : PackedFloat) (mode : RoundMode)
    (ha_nan : (unpack a).isNaN = false) (hb_nan : (unpack b).isNaN = false)
    (ha_inf : (unpack a).isInf = false)
    (hb_inf : (unpack b).isInf = true) (ha_zero : (unpack a).isZero = false) :
    (fmul a b mode).1 = pack ((unpack a).sign ^^^ (unpack b).sign) 0xFF 0 := by
  have hb_nz : (unpack b).isZero = false := unpack_inf_not_zero b hb_inf
  simp [fmul, ha_nan, hb_nan, ha_inf, hb_inf, ha_zero, hb_nz]

/-- Zero × anything = Zero with correct sign. -/
theorem fmul_zero (a b : PackedFloat) (mode : RoundMode)
    (ha_nan : (unpack a).isNaN = false) (hb_nan : (unpack b).isNaN = false)
    (ha_inf : (unpack a).isInf = false) (hb_inf : (unpack b).isInf = false)
    (h_zero : (unpack a).isZero = true ∨ (unpack b).isZero = true) :
    (fmul a b mode).1 = pack ((unpack a).sign ^^^ (unpack b).sign) 0 0 := by
  cases h_zero with
  | inl ha_zero => simp [fmul, ha_nan, hb_nan, ha_inf, hb_inf, ha_zero]
  | inr hb_zero => simp [fmul, ha_nan, hb_nan, ha_inf, hb_inf, hb_zero]

/-! ## 3. Sign correctness -/

/-- The sign of fmul is always the XOR of input signs (for non-NaN results). -/
theorem fmul_sign_xor (a b : PackedFloat) (mode : RoundMode)
    (ha : ¬(unpack a).isNaN) (hb : ¬(unpack b).isNaN) :
    (unpack (fmul a b mode).1).sign = (unpack a).sign ^^^ (unpack b).sign := by
  sorry  -- Requires pack_correct generalized to all fields

/-! ## 4. Main correctness theorem -/

/-- The main theorem: fmul produces the correctly rounded product.
    For normal (non-special) inputs, the result equals the IEEE 754
    rounding of the mathematical product. -/
theorem fmul_correct (a b : PackedFloat) (mode : RoundMode)
    (ha : ¬(unpack a).isNaN) (hb : ¬(unpack b).isNaN)
    (ha_fin : ¬(unpack a).isInf) (hb_fin : ¬(unpack b).isInf) :
    Cast3.Proofs.FPAddCorrectness.realValue (fmul a b mode).1 =
    Cast3.Proofs.FPAddCorrectness.ieeeRound
      (Cast3.Proofs.FPAddCorrectness.realValue a *
       Cast3.Proofs.FPAddCorrectness.realValue b) mode := by
  sorry  -- Depends on realValue/ieeeRound definitions + full algorithm proof

/-! ## 5. Concrete test vector verification -/

/-- 1.0 × 1.0 = 1.0 (concrete computation check). -/
theorem test_one_times_one :
    (fmul 0x3F800000 0x3F800000 .RNE).1 = 0x3F800000 := by native_decide

/-- 2.0 × 3.0 = 6.0. -/
theorem test_two_times_three :
    (fmul 0x40000000 0x40400000 .RNE).1 = 0x40C00000 := by native_decide

/-- -1.0 × 1.0 = -1.0. -/
theorem test_neg_one_times_one :
    (fmul 0xBF800000 0x3F800000 .RNE).1 = 0xBF800000 := by native_decide

/-- -1.0 × -1.0 = +1.0. -/
theorem test_neg_times_neg :
    (fmul 0xBF800000 0xBF800000 .RNE).1 = 0x3F800000 := by native_decide

/-- 2.0 × 0.5 = 1.0. -/
theorem test_two_times_half :
    (fmul 0x40000000 0x3F000000 .RNE).1 = 0x3F800000 := by native_decide

/-- 0.0 × 3.0 = +0.0. -/
theorem test_zero_times_three :
    (fmul 0x00000000 0x40400000 .RNE).1 = 0x00000000 := by native_decide

/-- Inf × 0 = NaN (invalid). -/
theorem test_inf_times_zero :
    (fmul 0x7F800000 0x00000000 .RNE).1 = 0x7FC00000 := by native_decide

/-- Inf × 2.0 = Inf. -/
theorem test_inf_times_two :
    (fmul 0x7F800000 0x40000000 .RNE).1 = 0x7F800000 := by native_decide

end Cast3.Proofs.FPMulCorrectness
