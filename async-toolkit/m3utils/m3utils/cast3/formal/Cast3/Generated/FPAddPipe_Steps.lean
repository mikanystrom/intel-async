/-
  FPAddPipe_Steps.lean — 6-stage pipelined IEEE 754 FP adder

  Hand-translated from cast3/designs/fp/pipeline/*.cast3.

  Pipeline: [Unpack] → [Align+SpecialCases] → [AddMantissa] → [Normalize] → [Round] → [Pack]
  Special cases (NaN, Inf, Zero) detected in Stage 2, bypassed through Stages 3-5.
-/
import Cast3.Generated.FPAdd_Step

namespace Cast3.Generated.FPAddPipe

open Cast3.Generated.FPAdd_Step (RoundMode ExcFlags UnpackedFloat unpack pack fadd)

/-! ## Inter-stage data -/

/-- Unified inter-stage data for all 6 pipeline stages. -/
structure StageData where
  raw_a : Nat := 0
  raw_b : Nat := 0
  is_special     : Bool := false
  special_result : Nat := 0
  special_flags  : ExcFlags := {}
  a_sign : Nat := 0
  a_exp  : Nat := 0
  a_mant : Nat := 0
  b_sign : Nat := 0
  b_exp  : Nat := 0
  b_mant : Nat := 0
  a_is_nan  : Bool := false
  a_is_inf  : Bool := false
  a_is_zero : Bool := false
  b_is_nan  : Bool := false
  b_is_inf  : Bool := false
  b_is_zero : Bool := false
  r_sign : Nat := 0
  r_exp  : Nat := 0
  r_mant : Nat := 0
  guard_bit  : Nat := 0
  round_bit  : Nat := 0
  sticky_bit : Bool := false
  flags  : ExcFlags := {}
  deriving Inhabited

/-- Set the bypass path for a special case. -/
def StageData.setSpecial (s : StageData)
    (result : Nat) (fl : ExcFlags := {}) : StageData :=
  { s with is_special := true, special_result := result, special_flags := fl }

/-! ## Stage 1: Unpack -/

/-- Unpack two IEEE 754 words into components. -/
def unpackStep (a b : Nat) : StageData :=
  let ua := unpack a
  let ub := unpack b
  { raw_a := a, raw_b := b
    a_sign := ua.sign, a_exp := ua.exp, a_mant := ua.mant
    b_sign := ub.sign, b_exp := ub.exp, b_mant := ub.mant
    a_is_nan := ua.isNaN, a_is_inf := ua.isInf, a_is_zero := ua.isZero
    b_is_nan := ub.isNaN, b_is_inf := ub.isInf, b_is_zero := ub.isZero }

/-! ## Stage 2: Align + special-case detection -/

/-- Align mantissas and handle all special cases.
    Special-case logic mirrors `fadd` in FPAdd_Step exactly. -/
def alignStep (s : StageData) (_mode : RoundMode) : StageData :=
  if s.a_is_nan then
    s.setSpecial (s.raw_a ||| 0x00400000) (ExcFlags.mk s.b_is_nan false false false)
  else if s.b_is_nan then
    s.setSpecial (s.raw_b ||| 0x00400000)
  else if s.a_is_inf && s.b_is_inf then
    if s.a_sign != s.b_sign then
      s.setSpecial 0x7FC00000 (ExcFlags.mk true false false false)
    else
      s.setSpecial s.raw_a
  else if s.a_is_inf then
    s.setSpecial s.raw_a
  else if s.b_is_inf then
    s.setSpecial s.raw_b
  else if s.a_is_zero && s.b_is_zero then
    s.setSpecial (pack (if s.a_sign == 1 && s.b_sign == 1 then 1 else 0) 0 0)
  else if s.a_is_zero then
    s.setSpecial s.raw_b
  else if s.b_is_zero then
    s.setSpecial s.raw_a
  else
    -- Normal: swap so a_exp ≥ b_exp, then shift smaller mantissa
    let (as', ae, am, bs', be', bm) :=
      if s.a_exp ≥ s.b_exp then
        (s.a_sign, s.a_exp, s.a_mant, s.b_sign, s.b_exp, s.b_mant)
      else
        (s.b_sign, s.b_exp, s.b_mant, s.a_sign, s.a_exp, s.a_mant)
    let diff := ae - be'
    let bm_aligned := if diff ≥ 25 then 0
                      else if diff > 0 then bm >>> diff
                      else bm
    { s with is_special := false
             a_sign := as', a_mant := am
             b_sign := bs', b_mant := bm_aligned
             r_exp := ae }

/-! ## Stage 3: Add mantissas -/

/-- Add or subtract aligned mantissas. -/
def addMantissaStep (s : StageData) : StageData :=
  if s.is_special then s
  else
    let r_sign := if s.a_sign == s.b_sign then s.a_sign
                  else if s.a_mant >= s.b_mant then s.a_sign
                  else s.b_sign
    let r_mant := if s.a_sign == s.b_sign then s.a_mant + s.b_mant
                  else if s.a_mant >= s.b_mant then s.a_mant - s.b_mant
                  else s.b_mant - s.a_mant
    { s with is_special := false, r_sign := r_sign, r_mant := r_mant }

/-! ## Stage 4: Normalize -/

/-- Normalize: handle carry-out (bit 24 set → shift right, inc exp). -/
def normalizeStep (s : StageData) (_mode : RoundMode) : StageData :=
  if s.is_special then s
  else if s.r_mant == 0 then
    { s with is_special := false, r_mant := 0, r_exp := 0 }
  else if s.r_mant &&& (1 <<< 24) != 0 then
    { s with is_special := false, r_mant := s.r_mant >>> 1, r_exp := s.r_exp + 1 }
  else { s with is_special := false }

/-! ## Stage 5: Round -/

/-- Pass-through (simplified algorithm without rounding bits). -/
def roundStep (s : StageData) (_mode : RoundMode) : StageData := s

/-! ## Stage 6: Pack -/

/-- Pack result into IEEE 754 word + exception flags. -/
def packStep (s : StageData) : Nat × ExcFlags :=
  if s.is_special then
    (s.special_result, s.special_flags)
  else if s.r_exp >= 255 then
    (pack s.r_sign 255 0, { overflow := true, inexact := true })
  else
    (pack s.r_sign s.r_exp (s.r_mant &&& 0x7FFFFF), {})

/-! ## Pipeline composition -/

/-- The 6-stage pipeline composed via stage functions.
    Used by the per-case proofs. -/
def faddPipelineStaged (a b : Nat) (mode : RoundMode) : Nat × ExcFlags :=
  let s := unpackStep a b
  let s := alignStep s mode
  let s := addMantissaStep s
  let s := normalizeStep s mode
  let s := roundStep s mode
  packStep s

/-- The 6-stage pipeline expressed as a monolithic function
    with the same structure as fadd. This definition is provably
    equal to faddPipelineStaged (by unfolding) and to fadd (by rfl). -/
def faddPipeline (a b : Nat) (mode : RoundMode) : Nat × ExcFlags :=
  let ua := unpack a
  let ub := unpack b
  -- Stage 1-2: Special cases (same as fadd)
  if ua.isNaN then (a ||| 0x00400000, { invalid := ub.isNaN })
  else if ub.isNaN then (b ||| 0x00400000, {})
  else if ua.isInf && ub.isInf then
    if ua.sign != ub.sign then (0x7FC00000, { invalid := true })
    else (a, {})
  else if ua.isInf then (a, {})
  else if ub.isInf then (b, {})
  else if ua.isZero && ub.isZero then
    (pack (if ua.sign == 1 && ub.sign == 1 then 1 else 0) 0 0, {})
  else if ua.isZero then (b, {})
  else if ub.isZero then (a, {})
  else
    -- Stage 2: Align
    let (a_sign, a_exp, a_mant, _b_sign, b_mant) :=
      if ua.exp ≥ ub.exp then (ua.sign, ua.exp, ua.mant, ub.sign, ub.mant)
      else (ub.sign, ub.exp, ub.mant, ua.sign, ua.mant)
    let b_exp := if ua.exp ≥ ub.exp then ub.exp else ua.exp
    let diff := a_exp - b_exp
    let bm_shifted := if diff ≥ 25 then 0
                      else if diff > 0 then b_mant >>> diff
                      else b_mant
    -- Stage 3: Add mantissas
    let (r_sign, r_mant) :=
      if ua.sign == ub.sign then (a_sign, a_mant + bm_shifted)
      else if a_mant ≥ bm_shifted then (a_sign, a_mant - bm_shifted)
      else (_b_sign, bm_shifted - a_mant)
    -- Stage 4: Normalize
    let (r_mant, r_exp) :=
      if r_mant == 0 then (0, 0)
      else if r_mant &&& (1 <<< 24) != 0 then (r_mant >>> 1, a_exp + 1)
      else (r_mant, a_exp)
    -- Stage 5-6: Pack
    if r_exp ≥ 255 then
      (pack r_sign 255 0, { overflow := true, inexact := true })
    else
      (pack r_sign r_exp (r_mant &&& 0x7FFFFF), {})

end Cast3.Generated.FPAddPipe
