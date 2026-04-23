/-
  Cast3.Proofs.BitwiseLib

  Bitwise lemma library for IEEE 754 proofs.
  All lemmas proved using Lean 4 Init — no Mathlib needed.

  Key results:
  - decompose_32: a 32-bit Nat decomposes into sign|exp|mant fields
  - mant_strip_implicit: AND with 0x7FFFFF strips the implicit 1
  - sign_shiftLeft_shiftRight: (b <<< n) >>> n = b for small b
  - shiftRight_of_lt: x >>> n = 0 when x < 2^n
  - and_assoc_self: (x &&& m) &&& m = x &&& m
-/

namespace Cast3.Proofs.BitwiseLib

/-! ## Core bitwise helpers -/

/-- Right-shifting a value smaller than 2^n by n gives 0. -/
theorem shiftRight_of_lt {x n : Nat} (h : x < 2^n) : x >>> n = 0 := by
  rw [Nat.shiftRight_eq_div_pow]; exact Nat.div_eq_of_lt h

/-- Shift-left then shift-right cancel for any value. -/
theorem shiftLeft_shiftRight_cancel (b n : Nat) :
    (b <<< n) >>> n = b := by
  rw [Nat.shiftLeft_eq, Nat.shiftRight_eq_div_pow, Nat.mul_comm]
  exact Nat.mul_div_cancel_left b (Nat.two_pow_pos n)

/-- AND is idempotent: (x &&& m) &&& m = x &&& m. -/
theorem and_assoc_self (x m : Nat) : (x &&& m) &&& m = x &&& m := by
  rw [Nat.and_assoc, Nat.and_self]

/-- OR-ing with a high bit then AND-ing with a low mask strips the high bit. -/
theorem or_high_and_low_mask (a : Nat) (n : Nat) :
    (a ||| (1 <<< n)) &&& (2^n - 1) = a &&& (2^n - 1) := by
  rw [Nat.and_comm (a ||| (1 <<< n)), Nat.and_or_distrib_left]
  have h : (2^n - 1) &&& (1 <<< n) = 0 := by
    rw [Nat.shiftLeft_eq]
    apply Nat.eq_of_testBit_eq; intro i
    simp [Nat.testBit_and, Nat.testBit_two_pow_sub_one, Nat.testBit_two_pow]
    intro h1 h2; omega
  rw [h, Nat.or_zero, Nat.and_comm]

/-- AND upper bound: x &&& m ≤ m. -/
theorem and_le_right (x m : Nat) : x &&& m ≤ m := @Nat.and_le_right x m

/-- OR preserves upper bound: a < 2^n ∧ b < 2^n → a ||| b < 2^n. -/
theorem or_lt_two_pow {a b n : Nat} (ha : a < 2^n) (hb : b < 2^n) :
    a ||| b < 2^n := @Nat.or_lt_two_pow a b n ha hb

/-! ## IEEE 754 field decomposition -/

/-- A 32-bit natural number decomposes into three non-overlapping fields:
    sign (bit 31), exponent (bits 30:23), mantissa (bits 22:0).
    Proved bit-by-bit using testBit. -/
theorem decompose_32 (x : Nat) (hx : x < 2^32) :
    ((x >>> 31) &&& 1) <<< 31 ||| ((x >>> 23) &&& 0xFF) <<< 23 |||
    (x &&& 0x7FFFFF) = x := by
  apply Nat.eq_of_testBit_eq; intro i
  change (((x >>> 31) &&& (2^1 - 1)) <<< 31 ||| ((x >>> 23) &&& (2^8 - 1)) <<< 23 |||
    (x &&& (2^23 - 1))).testBit i = x.testBit i
  simp only [Nat.testBit_or, Nat.testBit_and, Nat.testBit_shiftLeft,
             Nat.testBit_shiftRight, Nat.testBit_two_pow_sub_one]
  by_cases h1 : i ≥ 31
  · by_cases h2 : i - 31 < 1
    · have hi : i = 31 := by omega
      subst hi; simp
    · have hlt : x < 2^i := calc x < 2^32 := hx
        _ ≤ 2^i := Nat.pow_le_pow_right (by omega) (by omega)
      have : x.testBit i = false := Nat.testBit_lt_two_pow hlt
      simp [this, show ¬(i - 23 < 8) from by omega, show ¬(i < 23) from by omega, h2]
  · by_cases h3 : i ≥ 23
    · simp [h1, h3, show i - 23 < 8 from by omega, show ¬(i < 23) from by omega]
    · simp [h1, show ¬(i ≥ 23) from h3, show i < 23 from by omega]

/-- The mant field in unpack, after AND with 0x7FFFFF, equals the raw mantissa.
    This strips the implicit 1 that unpack prepends for normals. -/
theorem mant_strip_or_high (x : Nat) :
    (x &&& 0x7FFFFF ||| 1 <<< 23) &&& 0x7FFFFF = x &&& 0x7FFFFF := by
  -- Prove bit-by-bit: bit 23 from the OR is masked out by 0x7FFFFF
  apply Nat.eq_of_testBit_eq; intro i
  simp only [Nat.testBit_and, Nat.testBit_or, Nat.testBit_shiftLeft]
  by_cases hi : i ≥ 23
  · have : Nat.testBit 0x7FFFFF i = false := by
      change Nat.testBit (2^23 - 1) i = false
      rw [Nat.testBit_two_pow_sub_one]; simp [show ¬(i < 23) from by omega]
    simp [this]
  · have : ¬(i ≥ 23) := hi
    simp [this]

/-! ## Pack/unpack field recovery -/

/-- The sign field survives pack→unpack roundtrip. -/
theorem sign_field_roundtrip (sign exp mant : Nat) :
    (((sign &&& 1) <<< 31 ||| (exp &&& 0xFF) <<< 23 ||| mant &&& 0x7FFFFF) >>> 31) &&& 1 =
    sign &&& 1 := by
  -- Split using shiftRight_or_distrib
  rw [Nat.shiftRight_or_distrib, Nat.shiftRight_or_distrib]
  -- Low fields shift to 0
  have h_exp : (exp &&& 0xFF) <<< 23 >>> 31 = 0 := by
    apply shiftRight_of_lt
    rw [Nat.shiftLeft_eq]; have := and_le_right exp 0xFF; omega
  have h_mant : (mant &&& 0x7FFFFF) >>> 31 = 0 := by
    apply shiftRight_of_lt; have := and_le_right mant 0x7FFFFF; omega
  rw [h_exp, h_mant, Nat.or_zero, Nat.or_zero]
  -- Sign field roundtrip
  rw [shiftLeft_shiftRight_cancel]
  -- AND idempotent
  exact and_assoc_self sign 1

/-- The exp field survives pack→unpack roundtrip. -/
theorem exp_field_roundtrip (sign exp mant : Nat) :
    (((sign &&& 1) <<< 31 ||| (exp &&& 0xFF) <<< 23 ||| mant &&& 0x7FFFFF) >>> 23) &&& 0xFF =
    exp &&& 0xFF := by
  rw [Nat.shiftRight_or_distrib, Nat.shiftRight_or_distrib]
  -- Mant field: mant &&& 0x7FFFFF < 2^23, so >>> 23 = 0
  have h_mant : (mant &&& 0x7FFFFF) >>> 23 = 0 := by
    apply shiftRight_of_lt; have := and_le_right mant 0x7FFFFF; omega
  rw [h_mant, Nat.or_zero]
  -- Sign field: (sign &&& 1) <<< 31 >>> 23 = (sign &&& 1) * 2^8
  have h_sign_sr : ((sign &&& 1) <<< 31) >>> 23 = (sign &&& 1) <<< 8 := by
    rw [Nat.shiftLeft_eq, Nat.shiftRight_eq_div_pow, Nat.shiftLeft_eq]
    omega
  rw [h_sign_sr]
  -- Now: ((sign &&& 1) <<< 8 ||| (exp &&& 0xFF)) &&& 0xFF = exp &&& 0xFF
  -- (sign &&& 1) <<< 8 has bit ≥ 8 only; 0xFF masks bits 0-7, so sign part vanishes
  apply Nat.eq_of_testBit_eq; intro i
  simp only [Nat.testBit_and, Nat.testBit_or, Nat.testBit_shiftLeft]
  by_cases hi : i < 8
  · -- i < 8: sign <<< 8 contributes nothing, 0xFF bit is 1
    have h1 : ¬(i ≥ 8) := by omega
    have h2 : Nat.testBit 0xFF i = true := by
      change Nat.testBit (2^8 - 1) i = true
      rw [Nat.testBit_two_pow_sub_one]; simp [hi]
    simp [h1, h2]
  · -- i ≥ 8: 0xFF has bit 0
    have h2 : Nat.testBit 0xFF i = false := by
      change Nat.testBit (2^8 - 1) i = false
      rw [Nat.testBit_two_pow_sub_one]; simp [hi]
    simp [h2]

/-! ## Pack/unpack sign roundtrip (generalized) -/

/-- Unpacking a packed value recovers the sign field: (unpack (pack s e m)).sign = s &&& 1.
    No preconditions on e or m needed — the bit fields don't overlap. -/
theorem unpack_pack_sign (s e m : Nat) :
    (((s &&& 1) <<< 31 ||| (e &&& 0xFF) <<< 23 ||| m &&& 0x7FFFFF) >>> 31) &&& 1 = s &&& 1 :=
  sign_field_roundtrip s e m

/-! ## XOR properties for sign bits -/

/-- AND with 1 is ≤ 1. -/
theorem and_one_le_one (n : Nat) : n &&& 1 ≤ 1 := by
  have := @Nat.and_le_right n 1; omega

/-- XOR of two bits (each ≤ 1) is ≤ 1. -/
theorem xor_le_one {a b : Nat} (ha : a ≤ 1) (hb : b ≤ 1) :
    a ^^^ b ≤ 1 := by
  have ha' : a = 0 ∨ a = 1 := by omega
  have hb' : b = 0 ∨ b = 1 := by omega
  rcases ha' with rfl | rfl <;> rcases hb' with rfl | rfl <;> native_decide

/-- For values ≤ 1, AND with 1 is the identity. -/
theorem and_one_of_le_one {n : Nat} (h : n ≤ 1) : n &&& 1 = n := by
  have : n = 0 ∨ n = 1 := by omega
  rcases this with rfl | rfl <;> native_decide

/-- XOR of two AND-1 values, AND-1 again, equals the XOR. -/
theorem xor_and_one_self (a b : Nat) :
    ((a &&& 1) ^^^ (b &&& 1)) &&& 1 = (a &&& 1) ^^^ (b &&& 1) :=
  and_one_of_le_one (xor_le_one (and_one_le_one a) (and_one_le_one b))

/-! ## Multiplication by power of 2 -/

/-- 2^(n.log2) ≤ n for n > 0 -/
theorem pow_log2_le (n : Nat) (hn : n ≠ 0) : 2 ^ n.log2 ≤ n :=
  Nat.le_of_not_lt fun h => absurd ((Nat.log2_lt hn).mpr h) (Nat.lt_irrefl _)

/-- n < 2^(n.log2 + 1) for n > 0 -/
theorem lt_pow_succ_log2 (n : Nat) (hn : n ≠ 0) : n < 2 ^ (n.log2 + 1) :=
  (Nat.log2_lt hn).mp (Nat.lt.base _)

/-- (n * 2^k) >>> k = n -/
theorem shiftRight_mul_pow2 (n k : Nat) : (n * 2 ^ k) >>> k = n := by
  rw [Nat.shiftRight_eq_div_pow]
  exact Nat.mul_div_cancel n (Nat.two_pow_pos k)

/-- (n * 2^k) &&& (2^k - 1) = 0 : the lower k bits of n * 2^k are all zero -/
theorem and_mul_pow2_mask_zero (n k : Nat) : (n * 2 ^ k) &&& (2 ^ k - 1) = 0 := by
  rw [show n * 2 ^ k = n <<< k from (Nat.shiftLeft_eq n k).symm]
  apply Nat.eq_of_testBit_eq; intro i
  simp only [Nat.testBit_and, Nat.testBit_shiftLeft, Nat.testBit_two_pow_sub_one,
             Nat.zero_testBit]
  by_cases hi : i < k
  · simp [hi, show ¬(i ≥ k) from by omega]
  · simp [show ¬(i < k) from hi]

/-- log2(n * 2^k) = log2(n) + k for n > 0 -/
theorem log2_mul_pow2 (n j : Nat) (hn : n ≠ 0) : (n * 2 ^ j).log2 = n.log2 + j := by
  have hn2 : n * 2 ^ j ≠ 0 := Nat.ne_of_gt
    (Nat.mul_pos (Nat.pos_of_ne_zero hn) (Nat.two_pow_pos j))
  apply Nat.le_antisymm
  · rw [← Nat.lt_succ_iff, Nat.log2_lt hn2]
    have h1 := lt_pow_succ_log2 n hn
    have h2 : 2 ^ (n.log2 + j + 1) = 2 ^ (n.log2 + 1) * 2 ^ j := by
      rw [show n.log2 + j + 1 = (n.log2 + 1) + j from by omega, Nat.pow_add]
    rw [h2]; exact Nat.mul_lt_mul_of_pos_right h1 (Nat.two_pow_pos j)
  · exact Nat.le_of_not_lt fun h => by
      rw [Nat.log2_lt hn2] at h
      rw [show n.log2 + j = n.log2 + j from rfl, Nat.pow_add] at h
      have : 2 ^ j * n < 2 ^ j * 2 ^ n.log2 := by
        rw [Nat.mul_comm (2^j) n, Nat.mul_comm (2^j) (2^n.log2)]; exact h
      exact absurd (Nat.lt_of_mul_lt_mul_left this)
        (Nat.not_lt.mpr (pow_log2_le n hn))

end Cast3.Proofs.BitwiseLib
