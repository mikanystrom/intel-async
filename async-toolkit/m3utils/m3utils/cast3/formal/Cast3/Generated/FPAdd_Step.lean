/-
  FPAdd_Step.lean — IEEE 754 single-precision addition step function

  Hand-written (auto-extraction blocked by multi-file import issue).
  Implements the sequential fadd algorithm from fp_add_sp.cast3.
-/
import Cast3.Generated.MipsSeq_Step  -- for mask32

namespace Cast3.Generated.FPAdd_Step

open Cast3.Generated.MipsSeq_Step (mask32)

/-- IEEE 754 rounding modes. -/
inductive RoundMode where
  | RNE  -- round to nearest, ties to even
  | RTZ  -- round toward zero
  | RUP  -- round toward +∞
  | RDN  -- round toward -∞
  deriving Repr, DecidableEq, Inhabited

/-- Unpacked float representation. -/
structure UnpackedFloat where
  sign : Nat       -- 0 or 1
  exp  : Nat       -- biased exponent
  mant : Nat       -- significand (with implicit 1 for normals)
  isZero   : Bool
  isInf    : Bool
  isNaN    : Bool
  isDenorm : Bool
  deriving Repr, Inhabited

/-- IEEE 754 exception flags. -/
structure ExcFlags where
  invalid  : Bool := false
  overflow : Bool := false
  underflow: Bool := false
  inexact  : Bool := false
  deriving Repr, Inhabited

/-- Single-precision constants. -/
def sp_E := 8       -- exponent bits
def sp_M := 23      -- mantissa bits
def sp_bias := 127   -- exponent bias
def sp_emax := 254   -- max normal exponent (biased)

/-- Apply IEEE 754 rounding to a mantissa with guard/round/sticky bits. -/
def applyRound (r_mant : Nat) (guard round_bit : Nat)
    (sticky : Bool) (r_sign : Nat) (mode : RoundMode) : Nat :=
  let round_up := match mode with
    | .RNE => guard != 0 && (round_bit != 0 || sticky || r_mant &&& 1 != 0)
    | .RTZ => false
    | .RDN => r_sign != 0 && (guard != 0 || round_bit != 0 || sticky)
    | .RUP => r_sign == 0 && (guard != 0 || round_bit != 0 || sticky)
  if round_up then r_mant + 1 else r_mant

/-- Unpack a 32-bit float into components. -/
def unpack (packed : Nat) : UnpackedFloat :=
  let sign := (packed >>> 31) &&& 1
  let exp  := (packed >>> 23) &&& 0xFF
  let mant := packed &&& 0x7FFFFF
  let isZero := exp == 0 && mant == 0
  let isInf  := exp == 0xFF && mant == 0
  let isNaN  := exp == 0xFF && mant != 0
  let isDenorm := exp == 0 && mant != 0
  -- Prepend implicit 1 for normals
  let fullMant := if exp != 0 && exp != 0xFF then mant ||| (1 <<< 23) else mant
  { sign, exp, mant := fullMant, isZero, isInf, isNaN, isDenorm }

/-- Pack components into a 32-bit float. -/
def pack (sign exp mant : Nat) : Nat :=
  ((sign &&& 1) <<< 31) ||| ((exp &&& 0xFF) <<< 23) ||| (mant &&& 0x7FFFFF)

/-- The fadd step function (single precision).
    Takes two packed floats and a rounding mode,
    returns packed result + exception flags. -/
def fadd (a b : Nat) (mode : RoundMode) : Nat × ExcFlags :=
  let ua := unpack a
  let ub := unpack b

  -- Handle special cases
  if ua.isNaN then (a ||| 0x00400000, { invalid := ub.isNaN })  -- quiet NaN
  else if ub.isNaN then (b ||| 0x00400000, {})
  else if ua.isInf && ub.isInf then
    if ua.sign != ub.sign then (0x7FC00000, { invalid := true })  -- inf - inf = NaN
    else (a, {})
  else if ua.isInf then (a, {})
  else if ub.isInf then (b, {})
  else if ua.isZero && ub.isZero then
    (pack (if ua.sign == 1 && ub.sign == 1 then 1 else 0) 0 0, {})
  else if ua.isZero then (b, {})
  else if ub.isZero then (a, {})
  else
    -- Normal addition: align, add mantissas, normalize, round, pack
    -- Step 1: Align mantissas (swap so a has larger exponent)
    let (a_sign, a_exp, a_mant, b_sign, b_mant) :=
      if ua.exp ≥ ub.exp then (ua.sign, ua.exp, ua.mant, ub.sign, ub.mant)
      else (ub.sign, ub.exp, ub.mant, ua.sign, ua.mant)
    let b_exp := if ua.exp ≥ ub.exp then ub.exp else ua.exp
    let diff := a_exp - b_exp

    -- Compute GRS bits from alignment shift
    let (bm_shifted, guard, round_bit, sticky) :=
      if diff == 0 then (b_mant, 0, 0, false)
      else if diff == 1 then
        (b_mant >>> 1, b_mant &&& 1, 0, false)
      else if diff == 2 then
        (b_mant >>> 2, (b_mant >>> 1) &&& 1, b_mant &&& 1, false)
      else if diff ≥ 25 then
        (0, 0, 0, b_mant != 0)
      else  -- diff ∈ [3, 24]
        (b_mant >>> diff,
         (b_mant >>> (diff - 1)) &&& 1,
         (b_mant >>> (diff - 2)) &&& 1,
         (b_mant &&& ((1 <<< (diff - 2)) - 1)) != 0)

    -- Step 2: Add or subtract mantissas
    let (r_sign, r_mant) :=
      if ua.sign == ub.sign then  -- same sign: add
        (a_sign, a_mant + bm_shifted)
      else  -- different sign: subtract
        if a_mant ≥ bm_shifted then (a_sign, a_mant - bm_shifted)
        else (b_sign, bm_shifted - a_mant)

    -- Step 3: Normalize
    let (r_mant, r_exp, guard, round_bit, sticky) :=
      if r_mant == 0 then (0, 0, 0, 0, false)
      else if r_mant &&& (1 <<< 24) != 0 then
        -- Carry-out: shift right by 1, capture shifted-out bit into GRS
        let new_sticky := sticky || round_bit != 0
        let new_round := guard
        let new_guard := r_mant &&& 1
        (r_mant >>> 1, a_exp + 1, new_guard, new_round, new_sticky)
      else
        -- Leading-zero normalization for near-cancellation
        let msb := r_mant.log2
        if msb < 23 then
          let lz_shift := 23 - msb
          if lz_shift ≤ a_exp then
            (r_mant <<< lz_shift, a_exp - lz_shift, 0, 0, false)
          else
            -- Exponent underflow: shift as much as possible
            (r_mant <<< a_exp, 0, 0, 0, false)
        else
          (r_mant, a_exp, guard, round_bit, sticky)

    -- Step 4: Round
    let r_mant_rounded := applyRound r_mant guard round_bit sticky r_sign mode

    -- Handle rounding overflow (carry into exponent)
    let (r_mant_final, r_exp_final) :=
      if r_mant_rounded &&& (1 <<< 24) != 0 then
        (r_mant_rounded >>> 1, r_exp + 1)
      else (r_mant_rounded, r_exp)

    let inexact := guard != 0 || round_bit != 0 || sticky

    -- Step 5: Pack result
    if r_exp_final ≥ 255 then
      (pack r_sign 255 0, { overflow := true, inexact := true })
    else
      (pack r_sign r_exp_final (r_mant_final &&& 0x7FFFFF), { inexact := inexact })

/-- Initial state for the fadd process. -/
def State.init : Unit := ()

end Cast3.Generated.FPAdd_Step
