/-
  FPMulPipe_Steps.lean — 5-stage pipelined IEEE 754 FP multiplier

  Hand-translated from cast3/designs/fp/pipeline/fp_mul_*.cast3.

  Pipeline: [Unpack] → [Multiply+SpecialCases] → [Normalize] → [Round] → [Pack]
  Special cases (NaN, Inf×0, Inf×finite, Zero) detected in Stage 2,
  bypassed through Stages 3-4 via is_special flag.

  Reuses StageData from FPAddPipe_Steps (same 128-bit packed format).
-/
import Cast3.Generated.FPAddPipe_Steps  -- for StageData, packStep
import Cast3.Generated.FPMul_Step      -- for fmul

namespace Cast3.Generated.FPMulPipe

open Cast3.Generated.FPAdd_Step (RoundMode ExcFlags UnpackedFloat unpack pack)
open Cast3.Generated.FPAddPipe (StageData)

/-! ## Stage 1: Unpack (same as fadd) -/

/-- Unpack two IEEE 754 words into components. -/
def unpackStep (a b : Nat) : StageData :=
  let ua := unpack a
  let ub := unpack b
  { raw_a := a, raw_b := b
    a_sign := ua.sign, a_exp := ua.exp, a_mant := ua.mant
    b_sign := ub.sign, b_exp := ub.exp, b_mant := ub.mant
    a_is_nan := ua.isNaN, a_is_inf := ua.isInf, a_is_zero := ua.isZero
    b_is_nan := ub.isNaN, b_is_inf := ub.isInf, b_is_zero := ub.isZero }

/-! ## Stage 2: Multiply + special cases -/

/-- Multiply mantissas, handle special cases.
    Special-case logic mirrors `fmul` in FPMul_Step exactly. -/
def multiplyStep (s : StageData) : StageData :=
  let r_sign := s.a_sign ^^^ s.b_sign
  -- Special cases (same branch structure as fmul)
  if s.a_is_nan then
    s.setSpecial (s.raw_a ||| 0x00400000)
  else if s.b_is_nan then
    s.setSpecial (s.raw_b ||| 0x00400000)
  else if s.a_is_inf && s.b_is_zero then
    s.setSpecial 0x7FC00000 (ExcFlags.mk true false false false)
  else if s.b_is_inf && s.a_is_zero then
    s.setSpecial 0x7FC00000 (ExcFlags.mk true false false false)
  else if s.a_is_inf then
    s.setSpecial (pack r_sign 0xFF 0)
  else if s.b_is_inf then
    s.setSpecial (pack r_sign 0xFF 0)
  else if s.a_is_zero || s.b_is_zero then
    s.setSpecial (pack r_sign 0 0)
  else
    -- Normal: multiply mantissas (24×24 → 48-bit)
    let product := s.a_mant * s.b_mant
    let r_exp_raw := s.a_exp + s.b_exp - 127  -- subtract bias
    -- Normalize product: extract 24-bit mantissa with implicit 1 at bit 23
    if product &&& (1 <<< 47) != 0 then
      -- Product ≥ 2^47: take bits 47:24, exp += 1
      { s with r_sign := r_sign, r_exp := r_exp_raw + 1,
               r_mant := product >>> 24 }
    else
      -- Product < 2^47: take bits 46:23
      { s with r_sign := r_sign, r_exp := r_exp_raw,
               r_mant := product >>> 23 }

/-! ## Stage 3: Normalize -/

/-- Normalize: handle carry (bit 24 set → shift right 1, inc exp). -/
def normalizeStep (s : StageData) : StageData :=
  if s.is_special then s
  else if s.r_mant == 0 then
    { s with r_exp := 0 }
  else if s.r_mant &&& (1 <<< 24) != 0 then
    { s with r_mant := s.r_mant >>> 1, r_exp := s.r_exp + 1 }
  else s

/-! ## Stage 4: Round (pass-through) -/

def roundStep (s : StageData) (_mode : RoundMode) : StageData := s

/-! ## Stage 5: Pack -/

/-- Pack result. Same logic as fadd's packStep. -/
def packStep (s : StageData) : Nat × ExcFlags :=
  if s.is_special then
    (s.special_result, s.special_flags)
  else if s.r_exp >= 255 then
    (pack s.r_sign 255 0, ExcFlags.mk false true false true)
  else if s.r_exp == 0 && s.r_mant != 0 then
    (pack s.r_sign 0 (s.r_mant &&& 0x7FFFFF), ExcFlags.mk false false true false)
  else
    (pack s.r_sign s.r_exp (s.r_mant &&& 0x7FFFFF), s.flags)

/-! ## Pipeline composition -/

/-- The 5-stage pipeline composed into a single function. -/
def fmulPipeline (a b : Nat) (mode : RoundMode) : Nat × ExcFlags :=
  let s := unpackStep a b
  let s := multiplyStep s
  let s := normalizeStep s
  let s := roundStep s mode
  packStep s

end Cast3.Generated.FPMulPipe
