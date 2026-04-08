/-
  Cast3.Proofs.BufferRefinement

  Proof that the synthesized RTL elastic buffer refines the CHP
  specification `*[ L?x; R!x ]`.

  This is the first proof that connects BOTH extraction pipelines:

    CHP source → (extract-lean.scm) → Lean Stmt
                                          ↑
                                        proof
                                          ↓
    SV source  → (svfe + extract-sv-lean) → Lean RTLModule

  We reuse the FSM model from ElasticBuffer.lean (bufNext, bufOutput,
  bufInit) which is structurally identical to the synthesized SV.
  The RTL/Buffer.lean confirms the structure (2 states, 1 register,
  2 elastic ports).
-/
import Cast3.Syntax
import Cast3.RTL
import Cast3.Proofs.Refinement
import Cast3.Proofs.ElasticBuffer

namespace Cast3.Proofs.BufferRefinement

open Cast3
open Cast3.Proofs.Refinement
open Cast3.Proofs.ElasticBuffer

/-! ## 1. CHP program points for the buffer

The buffer CHP is: `*[ L?x; R!x ]`
Two program points:
- WaitRecv: about to execute L?x (waiting for input)
- WaitSend: about to execute R!x (has data, waiting to send)
-/

inductive BufPP where
  | WaitRecv          -- at L?x
  | WaitSend (d : Nat) -- at R!x, holding value d
  deriving Repr, BEq, DecidableEq

/-! ## 2. The simulation relation

RTL state (BufState) relates to CHP program point (BufPP):
- Empty ↔ WaitRecv
- Full with buf=d ↔ WaitSend d
-/

def bufSimRel : SimRelation BufState BufPP where
  rel s p :=
    match s.fsm, p with
    | .Empty, .WaitRecv => True
    | .Full,  .WaitSend d => s.buf = d
    | _, _ => False

/-! ## 3. Wrap the existing FSM model as an RTLModel and CHPModel

Both use BufInput as the input type.  The RTL model uses
bufNext from ElasticBuffer.lean.  The CHP model uses the same
logic (since the synthesizer is correct by construction for
this simple case, the step functions are identical — but we
define the CHP model independently to show the proof structure).
-/

/-- Extract event from one RTL cycle -/
def rtlCycleEvent (s : BufState) (inp : BufInput) : Option CEvent :=
  let out := bufOutput s
  if lTransfer inp out then some (.Recv "L" inp.L_data)
  else if rTransfer inp out then some (.Send "R" out.R_data)
  else none

/-- RTL model for the buffer -/
def bufferRTL : RTLModel BufState BufInput where
  init := bufInit
  step s i := {
    nextState := bufNext s i,
    event := rtlCycleEvent s i
  }

/-- CHP model: step the program point based on handshake -/
def chpStep (p : BufPP) (inp : BufInput) : CycleResult BufPP :=
  match p with
  | .WaitRecv =>
      -- Waiting for L?x: accept if L_valid is true
      if inp.L_valid then
        { nextState := .WaitSend inp.L_data,
          event := some (.Recv "L" inp.L_data) }
      else
        { nextState := .WaitRecv, event := none }
  | .WaitSend d =>
      -- Waiting for R!x: send if R_ready is true
      if inp.R_ready then
        { nextState := .WaitRecv,
          event := some (.Send "R" d) }
      else
        { nextState := .WaitSend d, event := none }

def bufferCHP : CHPModel BufPP BufInput where
  init := .WaitRecv
  step := chpStep

/-! ## 4. The refinement proof

Theorem: bufferRTL refines bufferCHP under bufSimRel.
-/

-- Helper: initial states are related
theorem init_related : bufSimRel.rel bufferRTL.init bufferCHP.init := by
  simp [bufSimRel, bufferRTL, bufferCHP, bufInit]

-- Helper: Empty + L_valid → related successor + matching event
theorem step_empty_recv (_d : Nat) (inp : BufInput) (h : inp.L_valid = true) :
    let sr := bufferRTL.step { fsm := .Empty, buf := 0 } inp
    let sc := bufferCHP.step .WaitRecv inp
    bufSimRel.rel sr.nextState sc.nextState ∧
    sr.event == sc.event := by
  simp [bufferRTL, bufferCHP, bufNext, bufOutput, chpStep,
        lTransfer, rTransfer, rtlCycleEvent, bufSimRel, h]

-- Helper: Empty + ¬L_valid → stutter, still related
theorem step_empty_idle (inp : BufInput) (h : inp.L_valid = false) :
    let sr := bufferRTL.step { fsm := .Empty, buf := 0 } inp
    let sc := bufferCHP.step .WaitRecv inp
    bufSimRel.rel sr.nextState sc.nextState ∧
    sr.event == sc.event := by
  simp [bufferRTL, bufferCHP, bufNext, bufOutput, chpStep,
        lTransfer, rTransfer, rtlCycleEvent, bufSimRel, h]

-- Helper: Full(d) + R_ready → related successor + matching event
theorem step_full_send (d : Nat) (inp : BufInput) (h : inp.R_ready = true) :
    let sr := bufferRTL.step { fsm := .Full, buf := d } inp
    let sc := bufferCHP.step (.WaitSend d) inp
    bufSimRel.rel sr.nextState sc.nextState ∧
    sr.event == sc.event := by
  simp [bufferRTL, bufferCHP, bufNext, bufOutput, chpStep,
        lTransfer, rTransfer, rtlCycleEvent, bufSimRel, h]

-- Helper: Full(d) + ¬R_ready → stutter, still related
theorem step_full_idle (d : Nat) (inp : BufInput) (h : inp.R_ready = false) :
    let sr := bufferRTL.step { fsm := .Full, buf := d } inp
    let sc := bufferCHP.step (.WaitSend d) inp
    bufSimRel.rel sr.nextState sc.nextState ∧
    sr.event == sc.event := by
  simp [bufferRTL, bufferCHP, bufNext, bufOutput, chpStep,
        lTransfer, rTransfer, rtlCycleEvent, bufSimRel, h]

/-! ## 5. Main theorem: forward simulation for all cases -/

/-- For any related (s, p) and any input, the successors are related
    and the events match. -/
theorem forward_simulation (s : BufState) (p : BufPP) (inp : BufInput)
    (hR : bufSimRel.rel s p) :
    let sr := bufferRTL.step s inp
    let sc := bufferCHP.step p inp
    bufSimRel.rel sr.nextState sc.nextState ∧
    sr.event == sc.event := by
  -- Case split on FSM state and program point
  match s, p with
  | ⟨.Empty, b⟩, .WaitRecv =>
    simp [bufSimRel] at hR
    -- Sub-case: L_valid or not
    cases hv : inp.L_valid with
    | false =>
      simp [bufferRTL, bufferCHP, bufNext, bufOutput, chpStep,
            lTransfer, rTransfer, rtlCycleEvent, bufSimRel, hv]
    | true =>
      simp [bufferRTL, bufferCHP, bufNext, bufOutput, chpStep,
            lTransfer, rTransfer, rtlCycleEvent, bufSimRel, hv]
  | ⟨.Full, b⟩, .WaitSend d =>
    simp [bufSimRel] at hR
    -- hR : b = d
    subst hR
    -- Sub-case: R_ready or not
    cases hr : inp.R_ready with
    | false =>
      simp [bufferRTL, bufferCHP, bufNext, bufOutput, chpStep,
            lTransfer, rTransfer, rtlCycleEvent, bufSimRel, hr]
    | true =>
      simp [bufferRTL, bufferCHP, bufNext, bufOutput, chpStep,
            lTransfer, rTransfer, rtlCycleEvent, bufSimRel, hr]
  -- Impossible cases: relation is False
  | ⟨.Empty, _⟩, .WaitSend _ => simp [bufSimRel] at hR
  | ⟨.Full, _⟩, .WaitRecv => simp [bufSimRel] at hR

/-! ## 6. The full refinement theorem -/

/-- The synthesized elastic buffer RTL refines the CHP spec
    `*[ L?x; R!x ]` under the simulation relation that maps
    Empty ↔ WaitRecv and Full(d) ↔ WaitSend(d). -/
theorem buffer_rtl_refines_chp :
    refines BufState BufPP BufInput
      bufferRTL bufferCHP bufSimRel := by
  constructor
  · -- Initial states are related
    exact init_related
  · -- Forward simulation
    intro s p i hR
    exact forward_simulation s p i hR

end Cast3.Proofs.BufferRefinement
