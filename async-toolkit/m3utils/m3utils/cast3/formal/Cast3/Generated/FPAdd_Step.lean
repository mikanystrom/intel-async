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
    -- Normal addition: align, add mantissas, normalize, round
    sorry  -- ~50 lines of mantissa alignment + rounding logic

/-- Initial state for the fadd process. -/
def State.init : Unit := ()

end Cast3.Generated.FPAdd_Step
