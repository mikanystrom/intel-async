/-
  Cast3.Proofs.SHA256Universal

  Proof skeleton for universal RTL-spec equivalence of SHA-256.

  Status: T2 (sorry markers on the hard parts).
  This file documents the STRUCTURE of a universal proof.
  The key lemma is shift_register_invariant: the 16-word shift
  register maintains the same W[t] sequence as messageSchedule
  for ALL input blocks, not just test vectors.

  See doc/sha256-universal-proof-assessment.md for full analysis.
-/
import Cast3.Proofs.SHA256Refinement

set_option maxHeartbeats 1600000

namespace Cast3.Proofs.SHA256Universal

open Cast3.Proofs.SHA256Spec
open Cast3.Proofs.SHA256Refinement

/-! ## 1. Proof-friendly reformulations

The original messageSchedule and rtlRun use `for` loops (Id.run do).
For induction we need recursive definitions. -/

/-- Message schedule as a recursive function (equivalent to messageSchedule) -/
def msgSchedRec (blk : Array W32) : Nat → W32
  | t => if t < 16 then blk[t]!
         else sigma1 (msgSchedRec blk (t - 2)) + msgSchedRec blk (t - 7) +
              sigma0 (msgSchedRec blk (t - 15)) + msgSchedRec blk (t - 16)
  decreasing_by all_goals omega

/-- The recursive definition agrees with messageSchedule on concrete input -/
theorem msgSchedRec_eq_messageSchedule_abc :
    ∀ t : Fin 64, msgSchedRec abcBlock t.val = (messageSchedule abcBlock)[t]! := by
  native_decide

/-! ## 2. Shift register invariant

  This is the KEY LEMMA. At round t (for t ≥ 0), after t steps of
  rtlStep, the W[t] value produced by rtlGetWt equals msgSchedRec blk t.

  For t < 16: both read blk[t] directly.
  For t ≥ 16: the shift register contains the last 16 values of the
  message schedule, so the recurrence produces the same result.
-/

/-- State after n steps of rtlStep -/
def rtlAfter (n : Nat) (st : HashState) (blk : Array W32) : RTLState :=
  rtlRun n (rtlInit st blk)

/-- The shift register invariant: after t steps, wReg[i] holds the
    message schedule word at position (t - 16 + i) for t ≥ 16,
    or the original block word for t < 16. -/
def shiftRegInvariant (blk : Array W32) (t : Nat) (s : RTLState) : Prop :=
  s.round = t ∧
  (t ≤ 16 → s.wReg = blk) ∧
  (t ≥ 16 → ∀ i : Fin 16, s.wReg[i.val]! = msgSchedRec blk (t - 16 + i.val))

/-- The invariant holds at t = 0 -/
theorem invariant_init (st : HashState) (blk : Array W32) (_h : blk.size = 16) :
    shiftRegInvariant blk 0 (rtlInit st blk) := by
  constructor
  · rfl
  constructor
  · intro _; rfl
  · intro h16; omega

/-- The invariant is preserved by rtlStep -/
theorem invariant_step (blk : Array W32) (h : blk.size = 16) (t : Nat) (ht : t < 64)
    (s : RTLState) (hinv : shiftRegInvariant blk t s) :
    shiftRegInvariant blk (t + 1) (rtlStep s) := by
  sorry  -- requires array index reasoning + UInt32 structural equality

/-- The W[t] produced at each step matches the message schedule -/
theorem wt_matches (blk : Array W32) (h : blk.size = 16) (t : Nat) (ht : t < 64)
    (s : RTLState) (hinv : shiftRegInvariant blk t s) :
    rtlGetWt s = msgSchedRec blk t := by
  sorry  -- follows from invariant: for t<16, both read blk[t];
         -- for t≥16, shift register contents match recurrence inputs

/-! ## 3. Compression equivalence

  Given that W[t] matches at every round, the compression state
  evolves identically in both RTL and spec. -/

/-- Spec compression as a recursive function -/
def compressRec (st : HashState) (w : Nat → W32) : Nat → HashState
  | 0 => st
  | n + 1 =>
    let prev := compressRec st w n
    compressRound prev (K[n]!) (w n)

/-- If W[t] matches for all t, then compression states match at every round -/
theorem compress_states_match (st : HashState) (blk : Array W32) (h : blk.size = 16)
    (t : Nat) (ht : t ≤ 64) :
    let rtlSt := rtlAfter t st blk
    let specSt := compressRec st (msgSchedRec blk) t
    rtlSt.wa = specSt.sa ∧ rtlSt.wb = specSt.sb ∧
    rtlSt.wc = specSt.sc ∧ rtlSt.wd = specSt.sd ∧
    rtlSt.we = specSt.se ∧ rtlSt.wf = specSt.sf ∧
    rtlSt.wg = specSt.sg ∧ rtlSt.wh = specSt.sh := by
  sorry  -- induction on t, using wt_matches at each step

/-! ## 4. The universal theorem (goal) -/

/-- **Universal RTL-spec equivalence for SHA-256 compression**

    For ALL initial states and ALL 16-word input blocks,
    the RTL shift-register implementation computes the same
    hash as the FIPS 180-4 specification. -/
theorem rtl_eq_spec_universal
    (st : HashState) (blk : Array W32) (h : blk.size = 16) :
    rtlCompress st blk = compress st blk := by
  sorry  -- follows from compress_states_match at t=64,
         -- plus msgSchedRec ≡ messageSchedule

/-! ## 5. Additional concrete test vectors (T1+ evidence)

  While the universal proof is incomplete, we strengthen the T1+
  evidence with additional test vectors beyond "abc". -/

/-- All-ones block: 0xFFFFFFFF × 16 -/
def onesBk : Array W32 :=
  #[0xFFFFFFFF, 0xFFFFFFFF, 0xFFFFFFFF, 0xFFFFFFFF,
    0xFFFFFFFF, 0xFFFFFFFF, 0xFFFFFFFF, 0xFFFFFFFF,
    0xFFFFFFFF, 0xFFFFFFFF, 0xFFFFFFFF, 0xFFFFFFFF,
    0xFFFFFFFF, 0xFFFFFFFF, 0xFFFFFFFF, 0xFFFFFFFF]

theorem rtl_eq_spec_ones :
    rtlCompress H0 onesBk = compress H0 onesBk := by native_decide

/-- Counting block: 0, 1, 2, ..., 15 -/
def countBk : Array W32 :=
  #[0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15]

theorem rtl_eq_spec_count :
    rtlCompress H0 countBk = compress H0 countBk := by native_decide

/-- Cross-test: non-standard initial state with abc block -/
def altSt : HashState :=
  ⟨0xDEADBEEF, 0xCAFEBABE, 0x12345678, 0x9ABCDEF0,
   0xFEDCBA98, 0x76543210, 0x0F0F0F0F, 0xF0F0F0F0⟩

theorem rtl_eq_spec_alt_state :
    rtlCompress altSt abcBlock = compress altSt abcBlock := by native_decide

/-- Schedule equivalence for all-ones block -/
theorem rtl_schedule_matches_ones :
    rtlWtSeq onesBk = messageSchedule onesBk := by native_decide

/-- Schedule equivalence for counting block -/
theorem rtl_schedule_matches_count :
    rtlWtSeq countBk = messageSchedule countBk := by native_decide

end Cast3.Proofs.SHA256Universal
