/-
  Cast3.Proofs.SHA256Spec

  SHA-256 specification in Lean 4, following FIPS 180-4.
  Verified against the NIST test vector for SHA-256("abc").
-/

set_option maxHeartbeats 800000

namespace Cast3.Proofs.SHA256Spec

/-! ## 1. Word type: 32-bit unsigned with wrapping arithmetic -/

abbrev W32 := UInt32

def rotr (x : W32) (n : UInt32) : W32 :=
  (x >>> n) ||| (x <<< (32 - n))

def shr (x : W32) (n : UInt32) : W32 := x >>> n

/-! ## 2. SHA-256 logical functions (FIPS 180-4 §4.1.2) -/

def Ch (x y z : W32) : W32 := (x &&& y) ^^^ (~~~x &&& z)
def Maj (x y z : W32) : W32 := (x &&& y) ^^^ (x &&& z) ^^^ (y &&& z)

def Sigma0 (x : W32) : W32 := rotr x 2 ^^^ rotr x 13 ^^^ rotr x 22
def Sigma1 (x : W32) : W32 := rotr x 6 ^^^ rotr x 11 ^^^ rotr x 25

def sigma0 (x : W32) : W32 := rotr x 7 ^^^ rotr x 18 ^^^ shr x 3
def sigma1 (x : W32) : W32 := rotr x 17 ^^^ rotr x 19 ^^^ shr x 10

/-! ## 3. Round constants K[0..63] (FIPS 180-4 §4.2.2) -/

def K : Array W32 := #[
  0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5,
  0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
  0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
  0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
  0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc,
  0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
  0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7,
  0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
  0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13,
  0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
  0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3,
  0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
  0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5,
  0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
  0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
  0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2
]

/-! ## 4. Hash state -/

structure HashState where
  sa : W32
  sb : W32
  sc : W32
  sd : W32
  se : W32
  sf : W32
  sg : W32
  sh : W32
  deriving Repr, BEq, DecidableEq

/-- Initial hash value H(0) (FIPS 180-4 §5.3.3) -/
def H0 : HashState := {
  sa := 0x6a09e667, sb := 0xbb67ae85,
  sc := 0x3c6ef372, sd := 0xa54ff53a,
  se := 0x510e527f, sf := 0x9b05688c,
  sg := 0x1f83d9ab, sh := 0x5be0cd19
}

/-! ## 5. Message schedule -/

/-- Compute W[0..63] from a 16-word message block -/
def messageSchedule (block : Array W32) : Array W32 :=
  Id.run do
    let mut w := block
    for t in List.range 48 do
      let i := t + 16
      let wt := sigma1 (w[i - 2]!) + w[i - 7]! +
                sigma0 (w[i - 15]!) + w[i - 16]!
      w := w.push wt
    return w

/-! ## 6. One round of compression -/

def compressRound (st : HashState) (kt wt : W32) : HashState :=
  let t1 := st.sh + Sigma1 st.se + Ch st.se st.sf st.sg + kt + wt
  let t2 := Sigma0 st.sa + Maj st.sa st.sb st.sc
  { sa := t1 + t2
    sb := st.sa
    sc := st.sb
    sd := st.sc
    se := st.sd + t1
    sf := st.se
    sg := st.sf
    sh := st.sg }

/-! ## 7. Full compression function -/

/-- SHA-256 compression: 64 rounds on a single block -/
def compress (inputState : HashState) (block : Array W32) : HashState :=
  let w := messageSchedule block
  let finalState := Id.run do
    let mut st := inputState
    for t in List.range 64 do
      st := compressRound st (K[t]!) (w[t]!)
    return st
  { sa := inputState.sa + finalState.sa
    sb := inputState.sb + finalState.sb
    sc := inputState.sc + finalState.sc
    sd := inputState.sd + finalState.sd
    se := inputState.se + finalState.se
    sf := inputState.sf + finalState.sf
    sg := inputState.sg + finalState.sg
    sh := inputState.sh + finalState.sh }

/-! ## 8. NIST test vector: SHA-256("abc") -/

def abcBlock : Array W32 := #[
  0x61626380, 0x00000000, 0x00000000, 0x00000000,
  0x00000000, 0x00000000, 0x00000000, 0x00000000,
  0x00000000, 0x00000000, 0x00000000, 0x00000000,
  0x00000000, 0x00000000, 0x00000000, 0x00000018
]

def abcExpected : HashState := {
  sa := 0xba7816bf, sb := 0x8f01cfea,
  sc := 0x414140de, sd := 0x5dae2223,
  se := 0xb00361a3, sf := 0x96177a9c,
  sg := 0xb410ff61, sh := 0xf20015ad
}

/-- **NIST test vector: SHA-256("abc") is correct**

    This verifies our SHA-256 implementation against the
    FIPS 180-4 test vector. The entire 64-round compression
    is computed and checked by native_decide. -/
theorem sha256_abc_correct :
    compress H0 abcBlock = abcExpected := by
  native_decide

/-- Round constants have 64 entries -/
theorem K_length : K.size = 64 := by native_decide

end Cast3.Proofs.SHA256Spec
