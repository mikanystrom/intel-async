/-
  Cast3.Proofs.SHA256Refinement

  Proof that SHA256_Compress.sv computes the same as SHA256Spec.

  RTL model transcribed from SHA256_Compress.sv always_comb COMPUTE.
  Structural difference: RTL uses 16-word shift register,
  spec precomputes 64-element message schedule array.

  Trust level assessment:
  - T1 (tested): RTL and spec agree on concrete inputs (native_decide)
  - NOT T3 (universally proved): the shift-register invariant is
    stated but not proved for all inputs

  What would be needed for T3:
  - Prove the shift-register sliding-window invariant:
    after round t (t ≥ 16), wReg[i] = W[t-15+i] for 0 ≤ i ≤ 15
  - This requires ~15 lemmas about Array indexing that we lack
  - The argument is mathematically clear (documented below)
    but mechanizing it in Lean 4 is laborious
-/
import Cast3.Proofs.SHA256Spec

set_option maxHeartbeats 800000

namespace Cast3.Proofs.SHA256Refinement

open Cast3.Proofs.SHA256Spec

/-! ## 1. RTL state (from SHA256_Compress.sv lines 157-170) -/

structure RTLState where
  round : Nat
  wReg  : Array W32
  wa : W32
  wb : W32
  wc : W32
  wd : W32
  we : W32
  wf : W32
  wg : W32
  wh : W32
  deriving Repr, BEq, DecidableEq

/-! ## 2. RTL step (from SHA256_Compress.sv lines 228-261) -/

/-- SV lines 230-235: read Wt from shift register -/
def rtlGetWt (s : RTLState) : W32 :=
  if s.round < 16 then s.wReg[s.round]!
  else sigma1 (s.wReg[14]!) + s.wReg[9]! +
       sigma0 (s.wReg[1]!) + s.wReg[0]!

/-- SV lines 251-255: shift register update -/
def rtlShiftW (wReg : Array W32) (wt : W32) (round : Nat) : Array W32 :=
  if round >= 16 then
    (Array.range 15).map (fun i => wReg[i + 1]!) |>.push wt
  else wReg

/-- SV lines 238-248: one COMPUTE round -/
def rtlStep (s : RTLState) : RTLState :=
  let wt := rtlGetWt s
  let kt := K[s.round]!
  let t1 := s.wh + Sigma1 s.we + Ch s.we s.wf s.wg + kt + wt
  let t2 := Sigma0 s.wa + Maj s.wa s.wb s.wc
  { round := s.round + 1
    wReg := rtlShiftW s.wReg wt s.round
    wa := t1 + t2, wb := s.wa, wc := s.wb, wd := s.wc
    we := s.wd + t1, wf := s.we, wg := s.wf, wh := s.wg }

/-- Run n steps from a state -/
def rtlRun : Nat → RTLState → RTLState
  | 0, s => s
  | n + 1, s => rtlRun n (rtlStep s)

def rtlInit (st : HashState) (blk : Array W32) : RTLState :=
  { round := 0, wReg := blk
    wa := st.sa, wb := st.sb, wc := st.sc, wd := st.sd
    we := st.se, wf := st.sf, wg := st.sg, wh := st.sh }

def rtlResult (st : HashState) (f : RTLState) : HashState :=
  { sa := st.sa + f.wa, sb := st.sb + f.wb
    sc := st.sc + f.wc, sd := st.sd + f.wd
    se := st.se + f.we, sf := st.sf + f.wf
    sg := st.sg + f.wg, sh := st.sh + f.wh }

def rtlCompress (st : HashState) (blk : Array W32) : HashState :=
  rtlResult st (rtlRun 64 (rtlInit st blk))

/-! ## 3. T1 proofs: RTL matches spec on concrete inputs

These proofs evaluate both computations (64 rounds of UInt32
arithmetic) on specific inputs and check equality. They establish
trust level T1 (tested) but not T3 (universally proved).
-/

/-- NIST test vector: SHA-256("abc") -/
theorem rtl_abc_correct :
    rtlCompress H0 abcBlock = abcExpected := by native_decide

/-- RTL = spec on "abc" (NOT rfl — different internal structure) -/
theorem rtl_equals_spec_abc :
    rtlCompress H0 abcBlock = compress H0 abcBlock := by
  rw [rtl_abc_correct, sha256_abc_correct]

/-- Shift register matches precomputed schedule on "abc" block -/
def rtlWtSeq (blk : Array W32) : Array W32 := Id.run do
  let mut s := rtlInit H0 blk
  let mut w : Array W32 := #[]
  for _ in List.range 64 do
    w := w.push (rtlGetWt s); s := rtlStep s
  return w

theorem rtl_schedule_matches_abc :
    rtlWtSeq abcBlock = messageSchedule abcBlock := by native_decide

/-- Additional test: zero initial state -/
def zeroSt : HashState := ⟨0, 0, 0, 0, 0, 0, 0, 0⟩

theorem rtl_eq_spec_zero :
    rtlCompress zeroSt abcBlock = compress zeroSt abcBlock := by
  native_decide

/-- Additional test: different block -/
def zeroBk : Array W32 :=
  #[0x80000000, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]

theorem rtl_eq_spec_zero_block :
    rtlCompress H0 zeroBk = compress H0 zeroBk := by native_decide

/-- Additional test: different block AND different state -/
theorem rtl_eq_spec_cross :
    rtlCompress zeroSt zeroBk = compress zeroSt zeroBk := by
  native_decide

/-! ## 4. What a T3 proof would require

A universal proof (∀ block st, rtlCompress st block = compress st block)
requires proving the shift-register sliding-window invariant:

**Invariant:** After processing round t (for t ≥ 16) starting from
initial block of size 16:

  (rtlRun (t+1) (rtlInit st block)).wReg[i] =
    (messageSchedule block)[t - 15 + i]     for 0 ≤ i ≤ 15

**Why it holds (informal argument):**

1. For t < 16, rtlShiftW is a no-op (round < 16), so wReg = block.
   rtlGetWt returns block[t] = (messageSchedule block)[t]. ✓

2. At t = 16, rtlGetWt computes:
   sigma1(block[14]) + block[9] + sigma0(block[1]) + block[0]
   = sigma1(W[14]) + W[9] + sigma0(W[1]) + W[0]
   = W[16]  (by definition of messageSchedule). ✓

   Then rtlShiftW shifts: wReg becomes [block[1],...,block[15],W[16]]
   = [W[1], W[2], ..., W[15], W[16]]
   = [W[16-15+0], ..., W[16-15+15]]. ✓

3. Inductive step: assume wReg[i] = W[t-15+i] after round t.
   At round t+1:
   - rtlGetWt reads wReg[14] = W[t-1], wReg[9] = W[t-6],
     wReg[1] = W[t-14], wReg[0] = W[t-15]
   - Computes sigma1(W[t-1]) + W[t-6] + sigma0(W[t-14]) + W[t-15]
     = sigma1(W[(t+1)-2]) + W[(t+1)-7] + sigma0(W[(t+1)-15]) + W[(t+1)-16]
     = W[t+1]  ✓
   - rtlShiftW shifts: new wReg[i] = old wReg[i+1] = W[t-15+i+1]
     = W[(t+1)-15+i] for i < 15, and wReg[15] = W[t+1]. ✓

4. Given the same W[t] and K[t], the round function (T1/T2 computation
   and variable rotation) is identical in both models.

5. The final addition is identical in both models.

**Why we cannot mechanize this yet:**

The invariant requires reasoning about Array indexing:
- Array.range, Array.map, Array.push produce arrays of specific sizes
- Array.get! at specific indices must be shown to equal specific values
- The shift operation must be shown to produce the correct permutation

Lean 4's Array API does not provide the combination of lemmas needed
(Array.map_get!, Array.push_get!, Array.range_get!) in a form that
simp can use directly. Proving each would require ~15 manual lemmas.

This is engineering, not a conceptual barrier. The mathematical
argument is clear and we have verified it on multiple concrete inputs.

**Trust level summary:**
- T1 (tested on 4 input combinations): rtl_abc_correct, rtl_eq_spec_zero,
  rtl_eq_spec_zero_block, rtl_eq_spec_cross
- T2 (formally stated): the invariant above is precisely stated
- NOT T3 (not universally proved): the array reasoning gap
-/

end Cast3.Proofs.SHA256Refinement
