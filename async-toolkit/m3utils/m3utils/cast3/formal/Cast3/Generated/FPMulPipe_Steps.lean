/-
  FPMulPipe_Steps.lean — 5-stage pipelined IEEE 754 FP multiplier

  Hand-translated from cast3/designs/fp/pipeline/fp_mul_*.cast3.

  Pipeline: [Unpack] → [Multiply+SpecialCases] → [Normalize] → [Round] → [Pack]
  Special cases (NaN, Inf×0, Inf×finite, Zero) detected in Stage 2,
  bypassed through Stages 3-4 via is_special flag.

  Reuses StageData from FPAddPipe_Steps (same 128-bit packed format).

  The pipeline stages replicate the sequential fmul algorithm exactly:
  multiplyStep computes product, normalizeProduct, and underflow handling;
  roundStep applies IEEE 754 rounding; packStep handles rounding overflow
  and the three-way pack/flag logic.
-/
import Cast3.Generated.FPAddPipe_Steps  -- for StageData, packStep
import Cast3.Generated.FPMul_Step      -- for fmul

namespace Cast3.Generated.FPMulPipe

open Cast3.Generated.FPAdd_Step (RoundMode ExcFlags UnpackedFloat unpack pack sp_bias)
open Cast3.Generated.FPMul_Step (normalizeProduct)
open Cast3.Generated.FPAdd_Step (applyRound)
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
    Special-case logic mirrors `fmul` in FPMul_Step exactly.
    Normal case: compute product, normalize, handle underflow,
    store pre-rounding mantissa with GRS bits. -/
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
    let r_exp_raw : Int := (s.a_exp : Int) + (s.b_exp : Int) - sp_bias

    -- Normalize product (same as fmul's normalizeProduct)
    let norm := normalizeProduct product
    let r_mant_n := norm.1
    let guard := norm.2.1
    let round_bit := norm.2.2.1
    let sticky := norm.2.2.2.1
    let exp_inc := norm.2.2.2.2
    let r_exp_adj := r_exp_raw + exp_inc

    -- Handle exponent underflow (same as fmul)
    let r_mant :=
      if r_exp_adj < 1 then
        let shift := (1 - r_exp_adj).toNat
        if shift > 24 then 0
        else r_mant_n >>> shift
      else r_mant_n
    let sticky :=
      if r_exp_adj < 1 then
        let shift := (1 - r_exp_adj).toNat
        if shift > 24 then sticky || r_mant_n != 0
        else sticky || (r_mant_n &&& ((1 <<< shift) - 1)) != 0
      else sticky
    let r_exp : Nat :=
      if r_exp_adj < 1 then 0 else r_exp_adj.toNat

    { s with r_sign := r_sign, r_exp := r_exp, r_mant := r_mant,
             guard_bit := guard, round_bit := round_bit, sticky_bit := sticky }

/-! ## Stage 3: Normalize (pass-through for mul) -/

/-- For multiplication, normalization is done in multiplyStep.
    This stage is a pass-through (still checks is_special for bypass). -/
def normalizeStep (s : StageData) : StageData :=
  if s.is_special then s else s

/-! ## Stage 4: Round -/

/-- Apply IEEE 754 rounding using the stored GRS bits.
    Matches fmul's applyRound call exactly. -/
def roundStep (s : StageData) (mode : RoundMode) : StageData :=
  if s.is_special then s
  else
    let r_mant_rounded := applyRound s.r_mant s.guard_bit s.round_bit
                                     s.sticky_bit s.r_sign mode
    { s with r_mant := r_mant_rounded }

/-! ## Stage 5: Pack -/

/-- Pack result: handle rounding overflow, then three-way pack.
    Matches fmul's post-rounding logic exactly. -/
def packStep (s : StageData) : Nat × ExcFlags :=
  if s.is_special then
    (s.special_result, s.special_flags)
  else
    -- Handle rounding overflow (carry into exponent)
    let r_mant_final :=
      if s.r_mant &&& (1 <<< 24) != 0 then s.r_mant >>> 1
      else s.r_mant
    let r_exp_final :=
      if s.r_mant &&& (1 <<< 24) != 0 then s.r_exp + 1
      else s.r_exp
    let inexact := s.guard_bit != 0 || s.round_bit != 0 || s.sticky_bit
    -- Three-way pack (same as fmul)
    if r_exp_final >= 255 then
      (pack s.r_sign 255 0, { overflow := true, inexact := true })
    else if r_exp_final == 0 && r_mant_final != 0 then
      (pack s.r_sign 0 (r_mant_final &&& 0x7FFFFF),
       { underflow := true, inexact := inexact })
    else
      (pack s.r_sign r_exp_final (r_mant_final &&& 0x7FFFFF),
       { inexact := inexact })

/-! ## Pipeline composition -/

/-- The 5-stage pipeline composed via stage functions.
    Used by the per-case proofs. -/
def fmulPipelineStaged (a b : Nat) (mode : RoundMode) : Nat × ExcFlags :=
  let s := unpackStep a b
  let s := multiplyStep s
  let s := normalizeStep s
  let s := roundStep s mode
  packStep s

/-- The 5-stage pipeline expressed as a monolithic function
    with the same structure as fmul. Definitionally equal to fmul. -/
def fmulPipeline (a b : Nat) (mode : RoundMode) : Nat × ExcFlags :=
  let ua := unpack a
  let ub := unpack b
  let r_sign := ua.sign ^^^ ub.sign
  -- Special cases (same as fmul)
  if ua.isNaN then (a ||| 0x00400000, {})
  else if ub.isNaN then (b ||| 0x00400000, {})
  else if ua.isInf && ub.isZero then (0x7FC00000, { invalid := true })
  else if ub.isInf && ua.isZero then (0x7FC00000, { invalid := true })
  else if ua.isInf then (pack r_sign 0xFF 0, {})
  else if ub.isInf then (pack r_sign 0xFF 0, {})
  else if ua.isZero || ub.isZero then (pack r_sign 0 0, {})
  else
    -- Normal multiplication
    let product := ua.mant * ub.mant
    let r_exp_raw : Int := (ua.exp : Int) + (ub.exp : Int) - sp_bias
    let norm := normalizeProduct product
    let r_mant_n := norm.1
    let guard := norm.2.1
    let round_bit := norm.2.2.1
    let sticky := norm.2.2.2.1
    let exp_inc := norm.2.2.2.2
    let r_exp_adj := r_exp_raw + exp_inc
    -- Handle underflow
    let r_mant :=
      if r_exp_adj < 1 then
        let shift := (1 - r_exp_adj).toNat
        if shift > 24 then 0
        else r_mant_n >>> shift
      else r_mant_n
    let sticky :=
      if r_exp_adj < 1 then
        let shift := (1 - r_exp_adj).toNat
        if shift > 24 then sticky || r_mant_n != 0
        else sticky || (r_mant_n &&& ((1 <<< shift) - 1)) != 0
      else sticky
    let r_exp : Nat :=
      if r_exp_adj < 1 then 0 else r_exp_adj.toNat
    -- Round
    let r_mant_rounded := applyRound r_mant guard round_bit sticky r_sign mode
    -- Handle rounding overflow
    let r_mant_final :=
      if r_mant_rounded &&& (1 <<< 24) != 0 then r_mant_rounded >>> 1
      else r_mant_rounded
    let r_exp_final :=
      if r_mant_rounded &&& (1 <<< 24) != 0 then r_exp + 1
      else r_exp
    let inexact := guard != 0 || round_bit != 0 || sticky
    -- Pack
    if r_exp_final >= 255 then
      (pack r_sign 255 0, { overflow := true, inexact := true })
    else if r_exp_final == 0 && r_mant_final != 0 then
      (pack r_sign 0 (r_mant_final &&& 0x7FFFFF),
       { underflow := true, inexact := inexact })
    else
      (pack r_sign r_exp_final (r_mant_final &&& 0x7FFFFF),
       { inexact := inexact })

end Cast3.Generated.FPMulPipe
