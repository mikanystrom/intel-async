/-
  Cast3.Proofs.SHA256Refinement

  RTL-level model of SHA-256 with a 16-entry shift register for the
  message schedule, matching the SystemVerilog implementation emitted
  by CAST-3 synthesis (see tests/synth/SHA256_Block.sv).

  ## RTL architecture (maps to SV lines)

  The shift register `wReg[0..15]` holds W_{t-15} .. W_{t} during round t.
  Each round:
    1. Read W_t from wReg[0]                     (SV lines 230-235)
    2. Compute T1, T2, rotate state registers     (SV lines 238-248)
    3. Shift wReg left, insert new W_{t+1}        (SV lines 251-255)

  ## Trust level: T1 (tested), not T3 (universal)

  The theorems below use `native_decide` -- they verify specific test
  vectors (the "abc" block) by exhaustive computation. This establishes:

    T1 -- The RTL model produces correct output for known inputs, and
          its output matches the spec model on those inputs.

  To reach T3 (universally quantified correctness for all inputs), we
  would need to prove a **shift-register invariant**: that after round t,
  `wReg[i] = W[t + 1 + i]` for all 0 <= i < 16, where W is the spec's
  messageSchedule output. This invariant would let us prove by induction
  on t that `rtlStep` and `compressRound` produce identical state for
  every round, for every valid 512-bit input block. That proof requires
  a loop invariant over 64 rounds -- feasible but substantial Lean work
  that goes beyond the current scope.
-/

import Cast3.Proofs.SHA256Spec

set_option maxHeartbeats 800000

namespace Cast3.Proofs.SHA256Refinement

open Cast3.Proofs.SHA256Spec

/-! ## RTL state: shift register + working variables (SV lines 157-170) -/

/-- RTL state mirrors the hardware registers.
    `wReg` is the 16-entry shift register for the message schedule.
    `wa`..`wh` are the eight working variables (a-h in FIPS 180-4). -/
structure RTLState where
  round : Nat
  wReg : Array W32
  wa : W32
  wb : W32
  wc : W32
  wd : W32
  we : W32
  wf : W32
  wg : W32
  wh : W32
  deriving Repr, DecidableEq

/-! ## Shift register operations (SV lines 230-255) -/

/-- Read W_t from the shift register (SV lines 230-235).
    For rounds 0-15, read directly from wReg at the round index.
    For rounds 16-63, compute from the shift register contents. -/
def rtlGetWt (s : RTLState) : W32 :=
  if s.round < 16 then s.wReg[s.round]!
  else sigma1 s.wReg[14]! + s.wReg[9]! +
       sigma0 s.wReg[1]! + s.wReg[0]!

/-- Shift the register left by one and insert wt at position 15
    (SV lines 251-255). Only active for rounds >= 16; for rounds
    0-15 the original block words are still being consumed. -/
def rtlShiftW (wReg : Array W32) (wt : W32) (round : Nat) : Array W32 :=
  if round >= 16 then
    (Array.range 15).map (fun i => wReg[i + 1]!) |>.push wt
  else wReg

/-! ## Single RTL round (SV lines 238-248) -/

/-- Execute one RTL round: compute T1/T2, rotate registers, advance
    the shift register. Mirrors the SV always_ff block. -/
def rtlStep (s : RTLState) : RTLState :=
  let wt := rtlGetWt s
  let kt := K[s.round]!
  let t1 := s.wh + Sigma1 s.we + Ch s.we s.wf s.wg + kt + wt
  let t2 := Sigma0 s.wa + Maj s.wa s.wb s.wc
  { round := s.round + 1
    wReg := rtlShiftW s.wReg wt s.round
    wa := t1 + t2
    wb := s.wa
    wc := s.wb
    wd := s.wc
    we := s.wd + t1
    wf := s.we
    wg := s.wf
    wh := s.wg }

/-! ## Multi-round execution -/

/-- Run the RTL model for n rounds. -/
def rtlRun : Nat → RTLState → RTLState
  | 0, s => s
  | n + 1, s => rtlRun n (rtlStep s)

/-! ## Initialization and result extraction -/

/-- Initialize RTL state from an initial hash and a 16-word message block. -/
def rtlInit (iv : HashState) (block : Array W32) : RTLState :=
  { round := 0
    wReg := block
    wa := iv.sa
    wb := iv.sb
    wc := iv.sc
    wd := iv.sd
    we := iv.se
    wf := iv.sf
    wg := iv.sg
    wh := iv.sh }

/-- Extract the final hash by adding the IV to the RTL working variables. -/
def rtlResult (iv : HashState) (st : RTLState) : HashState :=
  { sa := iv.sa + st.wa
    sb := iv.sb + st.wb
    sc := iv.sc + st.wc
    sd := iv.sd + st.wd
    se := iv.se + st.we
    sf := iv.sf + st.wf
    sg := iv.sg + st.wg
    sh := iv.sh + st.wh }

/-- Full RTL compression: init, run 64 rounds, extract result. -/
def rtlCompress (iv : HashState) (block : Array W32) : HashState :=
  rtlResult iv (rtlRun 64 (rtlInit iv block))

/-! ## Correctness theorems -/

/-- RTL model produces the correct SHA-256("abc") digest. -/
theorem rtl_abc_correct :
    rtlCompress H0 abcBlock = abcExpected := by
  native_decide

/-- RTL model matches the spec model on the ABC test vector. -/
theorem rtl_equals_spec_abc :
    rtlCompress H0 abcBlock = compress H0 abcBlock := by
  rw [rtl_abc_correct, sha256_abc_correct]

/-! ## Message schedule cross-check -/

/-- Collect the sequence of W_t values the RTL reads across 64 rounds. -/
def rtlWtSeq (blk : Array W32) : Array W32 := Id.run do
  let mut s := rtlInit H0 blk
  let mut w : Array W32 := #[]
  for _ in List.range 64 do
    w := w.push (rtlGetWt s)
    s := rtlStep s
  return w

/-- The RTL shift register produces the same message schedule as the
    spec's messageSchedule, verified on the ABC block. -/
theorem rtl_schedule_matches_abc :
    rtlWtSeq abcBlock = messageSchedule abcBlock := by
  native_decide

/-! ## Additional test vectors -/

/-- RTL matches spec with a zero IV on the ABC block. -/
theorem rtl_eq_spec_zero :
    let zeroIV : HashState := { sa := 0, sb := 0, sc := 0, sd := 0,
                                se := 0, sf := 0, sg := 0, sh := 0 }
    rtlCompress zeroIV abcBlock = compress zeroIV abcBlock := by
  native_decide

/-- RTL matches spec on a padded empty message (all-zeros block). -/
theorem rtl_eq_spec_zero_block :
    let zeroBk : Array W32 :=
      #[0x80000000, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    rtlCompress H0 zeroBk = compress H0 zeroBk := by
  native_decide

/-- Cross-check: RTL and spec agree on a block with non-trivial data
    (the first 16 words of K used as a message block). -/
theorem rtl_eq_spec_cross :
    let kBlock : Array W32 := #[
      0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5,
      0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
      0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
      0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174
    ]
    rtlCompress H0 kBlock = compress H0 kBlock := by
  native_decide

/-!
## Trust-level assessment

**Current level: T1 (tested)**

The theorems in this file verify correctness on specific test vectors
via `native_decide`. This establishes that:

  - The RTL model implements SHA-256 correctly (matches FIPS 180-4
    expected digests) for the tested inputs.
  - The RTL shift-register architecture produces identical results to
    the pure-functional spec for the tested inputs.

**What T3 (universal) would require:**

To prove `forall (iv : HashState) (block : Array W32), block.size = 16 ->
rtlCompress iv block = compress iv block`, we would need:

  1. A **shift-register invariant**: after round t (0 <= t < 64),
     `(rtlRun t (rtlInit iv block)).wReg[i] = (messageSchedule block)[t + i]`
     for 0 <= i < 16 (when t >= 16, the register has shifted to hold
     the window W[t..t+15]).

  2. An **inductive step** showing that `rtlStep` applied to a state
     satisfying the invariant produces a state whose working variables
     match `compressRound` applied to the spec state, and whose shift
     register satisfies the invariant at t+1.

  3. A **base case** showing `rtlInit` establishes the invariant at t=0
     (trivial: wReg = block = W[0..15]).

  4. A **final extraction lemma** showing `rtlResult` applied after 64
     rounds equals the spec's addition of IV to the final round state.

This is feasible but requires approximately 200-300 lines of
invariant-based proof with careful index arithmetic over the
16-element window.
-/

end Cast3.Proofs.SHA256Refinement
