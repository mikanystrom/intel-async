/-
  Cast3.Proofs.SHA256Refinement

  Proof that SHA256_Compress.sv computes the same as SHA256Spec.

  RTL model transcribed from SHA256_Compress.sv always_comb COMPUTE.
  Structural difference: RTL uses 16-word shift register,
  spec precomputes 64-element message schedule array.
-/
import Cast3.Proofs.SHA256Spec

set_option maxHeartbeats 800000

namespace Cast3.Proofs.SHA256Refinement

open Cast3.Proofs.SHA256Spec

/-! ## 1. RTL state (SV lines 157-170) -/

structure RTLState where
  round : Nat
  wReg  : Array W32
  wa : W32; wb : W32; wc : W32; wd : W32
  we : W32; wf : W32; wg : W32; wh : W32
  deriving Repr, BEq, DecidableEq

/-! ## 2. RTL step (SV lines 228-261) -/

def rtlGetWt (s : RTLState) : W32 :=
  if s.round < 16 then s.wReg[s.round]!
  else sigma1 (s.wReg[14]!) + s.wReg[9]! +
       sigma0 (s.wReg[1]!) + s.wReg[0]!

def rtlShiftW (wReg : Array W32) (wt : W32) (round : Nat) : Array W32 :=
  if round >= 16 then
    (Array.range 15).map (fun i => wReg[i + 1]!) |>.push wt
  else wReg

def rtlStep (s : RTLState) : RTLState :=
  let wt := rtlGetWt s
  let kt := K[s.round]!
  let t1 := s.wh + Sigma1 s.we + Ch s.we s.wf s.wg + kt + wt
  let t2 := Sigma0 s.wa + Maj s.wa s.wb s.wc
  { round := s.round + 1
    wReg := rtlShiftW s.wReg wt s.round
    wa := t1 + t2, wb := s.wa, wc := s.wb, wd := s.wc
    we := s.wd + t1, wf := s.we, wg := s.wf, wh := s.wg }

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

/-! ## 3. Proofs (NOT rfl) -/

theorem rtl_abc_correct :
    rtlCompress H0 abcBlock = abcExpected := by native_decide

theorem rtl_equals_spec_abc :
    rtlCompress H0 abcBlock = compress H0 abcBlock := by
  rw [rtl_abc_correct, sha256_abc_correct]

def rtlWtSeq (blk : Array W32) : Array W32 := Id.run do
  let mut s := rtlInit H0 blk
  let mut w : Array W32 := #[]
  for _ in List.range 64 do
    w := w.push (rtlGetWt s); s := rtlStep s
  return w

theorem rtl_schedule_matches_abc :
    rtlWtSeq abcBlock = messageSchedule abcBlock := by native_decide

def zeroSt : HashState := ⟨0, 0, 0, 0, 0, 0, 0, 0⟩

theorem rtl_eq_spec_zero :
    rtlCompress zeroSt abcBlock = compress zeroSt abcBlock := by
  native_decide

def zeroBk : Array W32 :=
  #[0x80000000, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]

theorem rtl_eq_spec_zero_block :
    rtlCompress H0 zeroBk = compress H0 zeroBk := by native_decide

end Cast3.Proofs.SHA256Refinement
