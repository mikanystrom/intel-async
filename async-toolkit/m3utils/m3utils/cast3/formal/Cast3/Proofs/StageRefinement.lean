/-
  Cast3.Proofs.StageRefinement

  Proof that the synthesized RTL pipeline stage refines the CHP
  specification `*[ L?x; R!(x + K) ]` for all widths W and
  constants K.

  The Stage is structurally identical to the Buffer FSM except
  that the send data is `x + K` instead of `x`.  We model this
  as a parametric FSM and prove the refinement for all K.
-/
import Cast3.Syntax
import Cast3.RTL
import Cast3.Proofs.Refinement

namespace Cast3.Proofs.StageRefinement

open Cast3
open Cast3.Proofs.Refinement

/-! ## 1. FSM model for Stage(K)

Same two-state FSM as Buffer:
- S0 (Empty): assert L_ready, wait for L_valid, latch data
- S1 (Full): assert R_valid with data = x + K, wait for R_ready

The only difference from ElasticBuffer: R_data = buf + K, not buf.
-/

inductive StageFSM where
  | Empty
  | Full
  deriving Repr, BEq, DecidableEq, Inhabited

structure StageState where
  fsm : StageFSM
  buf : Nat
  deriving Repr, BEq, DecidableEq

structure StageInput where
  L_valid : Bool
  L_data  : Nat
  R_ready : Bool
  deriving Repr, BEq, DecidableEq

structure StageOutput where
  L_ready : Bool
  R_valid : Bool
  R_data  : Nat
  deriving Repr, BEq, DecidableEq

def stageOutput (K : Nat) (s : StageState) : StageOutput :=
  match s.fsm with
  | .Empty => { L_ready := true,  R_valid := false, R_data := 0 }
  | .Full  => { L_ready := false, R_valid := true,  R_data := s.buf + K }

def stageLTransfer (inp : StageInput) (out : StageOutput) : Bool :=
  inp.L_valid && out.L_ready

def stageRTransfer (inp : StageInput) (out : StageOutput) : Bool :=
  out.R_valid && inp.R_ready

def stageNext (K : Nat) (s : StageState) (inp : StageInput) : StageState :=
  let out := stageOutput K s
  match s.fsm with
  | .Empty =>
      if stageLTransfer inp out then
        { fsm := .Full, buf := inp.L_data }
      else s
  | .Full =>
      if stageRTransfer inp out then
        { fsm := .Empty, buf := s.buf }
      else s

def stageInit : StageState := { fsm := .Empty, buf := 0 }

/-! ## 2. CHP program points for Stage(K)

The CHP is: `*[ L?x; R!(x + K) ]`
- WaitRecv: about to execute L?x
- WaitSend d: about to execute R!(d + K), holding value d
-/

inductive StagePP where
  | WaitRecv
  | WaitSend (d : Nat)
  deriving Repr, BEq, DecidableEq

/-! ## 3. Simulation relation -/

def stageSimRel : SimRelation StageState StagePP where
  rel s p :=
    match s.fsm, p with
    | .Empty, .WaitRecv      => True
    | .Full,  .WaitSend d    => s.buf = d
    | _, _                   => False

/-! ## 4. RTL and CHP models -/

def stageRTLCycleEvent (K : Nat) (s : StageState) (inp : StageInput) : Option CEvent :=
  let out := stageOutput K s
  if stageLTransfer inp out then some (.Recv "L" inp.L_data)
  else if stageRTransfer inp out then some (.Send "R" out.R_data)
  else none

def stageRTLModel (K : Nat) : RTLModel StageState StageInput where
  init := stageInit
  step s i := {
    nextState := stageNext K s i,
    event := stageRTLCycleEvent K s i
  }

def stageCHPStep (K : Nat) (p : StagePP) (inp : StageInput) : CycleResult StagePP :=
  match p with
  | .WaitRecv =>
      if inp.L_valid then
        { nextState := .WaitSend inp.L_data,
          event := some (.Recv "L" inp.L_data) }
      else
        { nextState := .WaitRecv, event := none }
  | .WaitSend d =>
      if inp.R_ready then
        { nextState := .WaitRecv,
          event := some (.Send "R" (d + K)) }
      else
        { nextState := .WaitSend d, event := none }

def stageCHPModel (K : Nat) : CHPModel StagePP StageInput where
  init := .WaitRecv
  step := stageCHPStep K

/-! ## 5. Forward simulation proof -/

theorem stage_forward_simulation (K : Nat) (s : StageState) (p : StagePP)
    (inp : StageInput) (hR : stageSimRel.rel s p) :
    let sr := (stageRTLModel K).step s inp
    let sc := (stageCHPModel K).step p inp
    stageSimRel.rel sr.nextState sc.nextState ∧
    sr.event == sc.event := by
  match s, p with
  | ⟨.Empty, b⟩, .WaitRecv =>
    simp [stageSimRel] at hR
    cases hv : inp.L_valid with
    | false =>
      simp [stageRTLModel, stageCHPModel, stageNext, stageOutput, stageCHPStep,
            stageLTransfer, stageRTransfer, stageRTLCycleEvent, stageSimRel, hv]
    | true =>
      simp [stageRTLModel, stageCHPModel, stageNext, stageOutput, stageCHPStep,
            stageLTransfer, stageRTransfer, stageRTLCycleEvent, stageSimRel, hv]
  | ⟨.Full, b⟩, .WaitSend d =>
    simp [stageSimRel] at hR
    subst hR
    cases hr : inp.R_ready with
    | false =>
      simp [stageRTLModel, stageCHPModel, stageNext, stageOutput, stageCHPStep,
            stageLTransfer, stageRTransfer, stageRTLCycleEvent, stageSimRel, hr]
    | true =>
      simp [stageRTLModel, stageCHPModel, stageNext, stageOutput, stageCHPStep,
            stageLTransfer, stageRTransfer, stageRTLCycleEvent, stageSimRel, hr]
  | ⟨.Empty, _⟩, .WaitSend _ => simp [stageSimRel] at hR
  | ⟨.Full, _⟩, .WaitRecv => simp [stageSimRel] at hR

/-! ## 6. Main theorem: Stage RTL refines Stage CHP for all K -/

/-- For any constant K, the synthesized pipeline stage RTL refines
    the CHP spec `*[ L?x; R!(x + K) ]`. -/
theorem stage_rtl_refines_chp (K : Nat) :
    refines StageState StagePP StageInput
      (stageRTLModel K) (stageCHPModel K) stageSimRel := by
  constructor
  · -- Initial states are related
    simp [stageSimRel, stageRTLModel, stageCHPModel, stageInit]
  · -- Forward simulation
    intro s p i hR
    exact stage_forward_simulation K s p i hR

end Cast3.Proofs.StageRefinement
