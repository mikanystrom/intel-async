/-
  FPMul_Step.lean — IEEE 754 single-precision multiplication step function

  Hand-written (auto-extraction blocked by multi-file import issue).
  Implements the sequential fmul algorithm from fp_mul.cast3.

  fmul is simpler than fadd: no alignment step, sign is XOR, exponents add.
  Mantissa multiply: 24×24 → 48-bit exact integer multiply.
-/
import Cast3.Generated.FPAdd_Step  -- for unpack, pack, ExcFlags, RoundMode

namespace Cast3.Generated.FPMul_Step

open Cast3.Generated.FPAdd_Step (RoundMode ExcFlags UnpackedFloat unpack pack sp_bias)

/-- Normalize the product of two 24-bit mantissas.
    Returns (mantissa_24bit, guard, round_bit, sticky, exp_increment). -/
private def normalizeProduct (product : Nat) :
    Nat × Nat × Nat × Bool × Nat :=
  if product &&& (1 <<< 47) != 0 then
    -- Product ≥ 2^47: implicit 1 at bit 47
    ( product >>> 24,
      (product >>> 23) &&& 1,
      (product >>> 22) &&& 1,
      (product &&& ((1 <<< 22) - 1)) != 0,
      1 )
  else
    -- Product in [2^46, 2^47): implicit 1 at bit 46
    ( product >>> 23,
      (product >>> 22) &&& 1,
      (product >>> 21) &&& 1,
      (product &&& ((1 <<< 21) - 1)) != 0,
      0 )

/-- Apply IEEE 754 rounding to a mantissa with guard/round/sticky bits. -/
private def applyRound (r_mant : Nat) (guard round_bit : Nat)
    (sticky : Bool) (r_sign : Nat) (mode : RoundMode) : Nat :=
  let round_up := match mode with
    | .RNE => guard != 0 && (round_bit != 0 || sticky || r_mant &&& 1 != 0)
    | .RTZ => false
    | .RDN => r_sign != 0 && (guard != 0 || round_bit != 0 || sticky)
    | .RUP => r_sign == 0 && (guard != 0 || round_bit != 0 || sticky)
  if round_up then r_mant + 1 else r_mant

/-- The fmul step function (single precision).
    Takes two packed floats and a rounding mode,
    returns packed result + exception flags. -/
def fmul (a b : Nat) (mode : RoundMode) : Nat × ExcFlags :=
  let ua := unpack a
  let ub := unpack b
  let r_sign := ua.sign ^^^ ub.sign

  -- Special cases
  if ua.isNaN then (a ||| 0x00400000, {})
  else if ub.isNaN then (b ||| 0x00400000, {})
  else if ua.isInf && ub.isZero then (0x7FC00000, { invalid := true })
  else if ub.isInf && ua.isZero then (0x7FC00000, { invalid := true })
  else if ua.isInf then (pack r_sign 0xFF 0, {})
  else if ub.isInf then (pack r_sign 0xFF 0, {})
  else if ua.isZero || ub.isZero then (pack r_sign 0 0, {})
  else
    -- Normal multiplication: 24×24 → 48 bit
    let product := ua.mant * ub.mant
    let r_exp_raw : Int := (ua.exp : Int) + (ub.exp : Int) - sp_bias

    -- Normalize product
    let norm := normalizeProduct product
    let r_mant_n := norm.1
    let guard := norm.2.1
    let round_bit := norm.2.2.1
    let sticky := norm.2.2.2.1
    let exp_inc := norm.2.2.2.2
    let r_exp_adj := r_exp_raw + exp_inc

    -- Handle exponent underflow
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

    -- Handle rounding overflow (carry into exponent)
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

end Cast3.Generated.FPMul_Step
