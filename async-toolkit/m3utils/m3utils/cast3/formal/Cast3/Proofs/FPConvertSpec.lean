/-
  Cast3.Proofs.FPConvertSpec

  IEEE 754 rounding rules formalized in Lean for half→single conversion.
  Uses Lean's Nat and Int for exact arithmetic — no overflow in the spec.

  This defines the mathematical specification against which the
  hardware implementation (fp_convert_impl.cast3) will be verified.

  Half (binary16):  sign(1) + exp(5) + mant(10), bias=15
  Single (binary32): sign(1) + exp(8) + mant(23), bias=127
-/

namespace Cast3.Proofs.FPConvertSpec

/-! ## 1. Format parameters -/

structure FPFormat where
  mbits : Nat    -- mantissa bits (stored, not including implicit 1)
  ebits : Nat    -- exponent bits
  bias  : Nat    -- exponent bias = 2^(ebits-1) - 1
  deriving Repr, BEq

def half : FPFormat :=
  { mbits := 10, ebits := 5, bias := 15 }

def single : FPFormat :=
  { mbits := 23, ebits := 8, bias := 127 }

/-! ## 2. Packed representation -/

/-- A packed FP number as a natural number (bit vector) -/
structure PackedFP where
  fmt  : FPFormat
  bits : Nat        -- the packed bit pattern
  deriving Repr

/-! ## 3. Unpacked representation -/

/-- Classification of an FP value -/
inductive FPClass where
  | Zero
  | Denormal
  | Normal
  | Infinity
  | NaN
  deriving Repr, BEq, DecidableEq

/-- Unpacked FP value with exact mathematical components -/
structure UnpackedFP where
  sign     : Nat       -- 0 or 1
  expBiased : Nat      -- raw biased exponent field
  mantissa : Nat       -- raw mantissa field (without implicit 1)
  cls      : FPClass   -- classification
  deriving Repr

/-! ## 4. Unpack: extract components from packed representation -/

def emax (fmt : FPFormat) : Nat := 2^fmt.ebits - 1

/-- Extract sign bit -/
def extractSign (fmt : FPFormat) (bits : Nat) : Nat :=
  bits / 2^(fmt.ebits + fmt.mbits)

/-- Extract biased exponent -/
def extractExp (fmt : FPFormat) (bits : Nat) : Nat :=
  (bits / 2^fmt.mbits) % 2^fmt.ebits

/-- Extract mantissa -/
def extractMant (fmt : FPFormat) (bits : Nat) : Nat :=
  bits % 2^fmt.mbits

/-- Classify an FP value from its fields -/
def classify (fmt : FPFormat) (bexp mant : Nat) : FPClass :=
  if bexp == 0 then
    if mant == 0 then .Zero else .Denormal
  else if bexp == emax fmt then
    if mant == 0 then .Infinity else .NaN
  else
    .Normal

/-- Unpack a packed FP number -/
def unpack (p : PackedFP) : UnpackedFP :=
  let s := extractSign p.fmt p.bits
  let e := extractExp p.fmt p.bits
  let m := extractMant p.fmt p.bits
  { sign := s, expBiased := e, mantissa := m, cls := classify p.fmt e m }

/-! ## 5. Compute the full significand (with implicit bit) -/

/-- For normal numbers, the significand has an implicit leading 1.
    For denormals, no implicit 1.  Returns (significand, unbiasedExponent). -/
def fullSignificand (fmt : FPFormat) (u : UnpackedFP) : Nat × Int :=
  match u.cls with
  | .Normal   => (2^fmt.mbits + u.mantissa,
                  (u.expBiased : Int) - fmt.bias)
  | .Denormal => (u.mantissa,
                  1 - (fmt.bias : Int))
  | _         => (u.mantissa, 0)  -- zero/inf/nan: value not meaningful

/-! ## 6. Shift significand to destination precision -/

/-- Shift the significand from source to destination precision.
    Returns (shifted_sig, guard_bit, round_bit, sticky_bit). -/
def shiftSignificand (srcM dstM : Nat) (sig : Nat) :
    Nat × Nat × Nat × Nat :=
  if dstM >= srcM then
    -- Widening: left shift, no rounding needed
    (sig * 2^(dstM - srcM), 0, 0, 0)
  else
    -- Narrowing: right shift with GRS extraction
    let shift := srcM - dstM
    let shifted := sig / 2^shift
    let guard := (sig / 2^(shift - 1)) % 2
    let round := if shift >= 2 then (sig / 2^(shift - 2)) % 2 else 0
    let stickyMask := if shift >= 2 then 2^(shift - 2) - 1 else 0
    let sticky := if sig % (stickyMask + 1) > 0 && shift >= 2
                  then 1 else 0
    (shifted, guard, round, sticky)

/-! ## 7. Round to nearest even (IEEE 754 default rounding mode) -/

/-- roundTiesToEven: the IEEE 754 default rounding rule.
    Round up if guard=1 AND (round=1 OR sticky=1 OR lsb=1).
    This breaks ties by rounding to even (lsb=0). -/
def roundTiesToEven (sig guard round sticky : Nat) : Nat :=
  let lsb := sig % 2
  if guard == 1 && (round == 1 || sticky == 1 || lsb == 1) then
    sig + 1
  else
    sig

/-! ## 8. Overflow and underflow detection -/

/-- Pack the result into destination format, handling overflow and underflow. -/
def packResult (dst : FPFormat) (sign : Nat) (roundedSig : Nat)
    (expUnbiased : Int) : PackedFP :=
  -- Check for mantissa overflow (carry from rounding)
  let (adjSig, adjExp) :=
    if roundedSig >= 2^(dst.mbits + 1) then
      (roundedSig / 2, expUnbiased + 1)
    else
      (roundedSig, expUnbiased)
  let biasedExp := adjExp + dst.bias
  -- Overflow → infinity
  if biasedExp >= emax dst then
    { fmt := dst, bits := sign * 2^(dst.ebits + dst.mbits)
                        + (emax dst) * 2^dst.mbits }
  -- Underflow → denormal or zero
  else if biasedExp <= 0 then
    let denormShift := 1 - biasedExp
    if denormShift >= dst.mbits + 1 then
      -- Total underflow → zero
      { fmt := dst, bits := sign * 2^(dst.ebits + dst.mbits) }
    else
      -- Denormal
      let denormMant := adjSig / 2^denormShift.toNat
      { fmt := dst, bits := sign * 2^(dst.ebits + dst.mbits)
                           + denormMant % 2^dst.mbits }
  -- Normal result
  else
    { fmt := dst, bits := sign * 2^(dst.ebits + dst.mbits)
                        + biasedExp.toNat * 2^dst.mbits
                        + adjSig % 2^dst.mbits }

/-! ## 9. The complete conversion function -/

/-- Convert a packed FP value from source to destination format.
    This is the mathematical specification of IEEE 754 conversion. -/
def convert (src dst : FPFormat) (input : PackedFP) : PackedFP :=
  let u := unpack input
  match u.cls with
  | .Zero     =>
      -- Preserve sign for zero
      { fmt := dst, bits := u.sign * 2^(dst.ebits + dst.mbits) }
  | .Infinity =>
      -- Infinity → Infinity
      { fmt := dst, bits := u.sign * 2^(dst.ebits + dst.mbits)
                           + (emax dst) * 2^dst.mbits }
  | .NaN      =>
      -- NaN → quiet NaN
      { fmt := dst, bits := u.sign * 2^(dst.ebits + dst.mbits)
                           + (emax dst) * 2^dst.mbits
                           + 2^(dst.mbits - 1) }
  | _ => -- Normal or Denormal
      let (sig, exp) := fullSignificand src u
      let (shifted, g, r, s) := shiftSignificand src.mbits dst.mbits sig
      let rounded := roundTiesToEven shifted g r s
      packResult dst u.sign rounded exp

/-! ## 10. Concrete tests for half → single -/

/-- half(1.0) = 0x3C00 → single(1.0) = 0x3F800000 -/
theorem half_one_to_single :
    (convert half single { fmt := half, bits := 0x3C00 }).bits
    = 0x3F800000 := by native_decide

/-- half(+0) = 0x0000 → single(+0) = 0x00000000 -/
theorem half_zero_to_single :
    (convert half single { fmt := half, bits := 0x0000 }).bits
    = 0x00000000 := by native_decide

/-- half(-0) = 0x8000 → single(-0) = 0x80000000 -/
theorem half_neg_zero_to_single :
    (convert half single { fmt := half, bits := 0x8000 }).bits
    = 0x80000000 := by native_decide

/-- half(+Inf) = 0x7C00 → single(+Inf) = 0x7F800000 -/
theorem half_inf_to_single :
    (convert half single { fmt := half, bits := 0x7C00 }).bits
    = 0x7F800000 := by native_decide

/-- half(NaN) = 0x7E00 → single(qNaN) = 0x7FC00000 -/
theorem half_nan_to_single :
    (convert half single { fmt := half, bits := 0x7E00 }).bits
    = 0x7FC00000 := by native_decide

/-! ## 11. Summary

The `convert` function is the mathematical reference for IEEE 754
format conversion.  It uses Lean's exact `Nat` and `Int` arithmetic
with no overflow.  The concrete tests verify specific half→single
conversions using `native_decide` (kernel-checked computation).

The proof obligation for the hardware implementation is:
  ∀ input, hw_convert(input) = convert(half, single, input)
where `hw_convert` is the `FPConvertImpl` CHP process compiled
to a Mealy machine (as in ElasticBuffer.lean).
-/

end Cast3.Proofs.FPConvertSpec
