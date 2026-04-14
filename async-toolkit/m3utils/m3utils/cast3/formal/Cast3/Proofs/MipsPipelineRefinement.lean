/-
  Cast3.Proofs.MipsPipelineRefinement

  The 7-process pipelined MiniMIPS refines the sequential spec.
  Approach: Burch-Dill flushing (1994).

  All types use plain Nat (no Fin) for computability.
  The generated step functions (MipsSeq_Step, MipsPipe_Steps)
  are sorry-free and computable.
-/
import Cast3.Generated.MipsSeq_Step
import Cast3.Generated.MipsPipe_Steps

namespace Cast3.Proofs.MipsPipelineRefinement

open Cast3.Generated.MipsSeq_Step (State mask32 extractBits signExt writeReg signedLt)
open Cast3.Generated.MipsPipe (FetchState)

/-! ## 1. Types (using generated Nat-based types directly) -/

/-- Sequential state = generated State. -/
abbrev SeqState := Cast3.Generated.MipsSeq_Step.State

/-- Pipeline state: fetch stage + register file + data memory + HI/LO. -/
structure PipeState where
  fetch   : FetchState
  regFile : Fin 32 → Nat
  dmem    : Nat → Nat
  hi      : Nat
  lo      : Nat
  imem    : Nat → Nat

/-- Initial pipeline state: all zeros. -/
def PipeState.init (imem : Nat → Nat) : PipeState where
  fetch   := { pc := 0, inDelaySlot := false, delayTarget := 0 }
  regFile := fun _ => 0
  dmem    := fun _ => 0
  hi      := 0
  lo      := 0
  imem    := imem

/-! ## 2. Step functions -/

/-- Sequential step: one instruction. -/
def seqStep (s : SeqState) (imem : Nat → Nat) : SeqState :=
  Cast3.Generated.MipsSeq_Step.step s imem

/-- Pipeline step: one cycle through all stages. -/
def pipeStep (s : PipeState) : PipeState :=
  let result := Cast3.Generated.MipsPipe.pipelineCycle
    s.fetch s.regFile s.dmem s.hi s.lo s.imem
  { s with fetch := result.1, regFile := result.2.1,
           dmem := result.2.2.1, hi := result.2.2.2.1,
           lo := result.2.2.2.2 }

/-- Pipeline step with NOP (for flushing). -/
def pipeStepNop (s : PipeState) : PipeState :=
  let result := Cast3.Generated.MipsPipe.pipelineCycleNop
    s.fetch s.regFile s.dmem s.hi s.lo
  { s with fetch := result.1, regFile := result.2.1,
           dmem := result.2.2.1, hi := result.2.2.2.1,
           lo := result.2.2.2.2 }

/-- Flush: 5 NOP cycles. -/
def flush (s : PipeState) : PipeState :=
  pipeStepNop (pipeStepNop (pipeStepNop (pipeStepNop (pipeStepNop s))))

/-! ## 3. Abstraction function -/

/-- Extract sequential state from a (flushed) pipeline state. -/
def extractSeq (s : PipeState) : SeqState where
  pc  := s.fetch.pc
  reg := s.regFile
  mem := s.dmem
  hi  := s.hi
  lo  := s.lo
  cp0 := fun _ => 0

/-- The abstraction: flush then extract. -/
def alpha (s : PipeState) : SeqState :=
  extractSeq (flush s)

/-! ## 4. Concretization -/

/-- Lift a sequential state to a flushed pipeline state. -/
def gamma (s : SeqState) (imem : Nat → Nat) : PipeState where
  fetch   := { pc := s.pc, inDelaySlot := false, delayTarget := 0 }
  regFile := s.reg
  dmem    := s.mem
  hi      := s.hi
  lo      := s.lo
  imem    := imem

/-! ## 5. Apply a function n times -/

def iterN {α : Type} (f : α → α) : Nat → α → α
  | 0, x => x
  | n+1, x => iterN f n (f x)

theorem iterN_sim {S A : Type} (f : S → S) (g : A → A) (α : S → A)
    (h_step : ∀ s, α (f s) = g (α s))
    : ∀ (n : Nat) (s : S), α (iterN f n s) = iterN g n (α s) := by
  intro n
  induction n with
  | zero => intro s; rfl
  | succ k ih =>
    intro s
    show α (iterN f k (f s)) = iterN g k (g (α s))
    rw [← h_step s]
    exact ih (f s)

/-! ## 6. Theorems -/

/-- Init correspondence: flushing the initial pipeline state produces
    the initial sequential state. -/
-- The init state's register file and memory are zero after flushing.
-- (PC advances during flush — Burch-Dill accounts for this separately.)
theorem init_reg_zero (imem : Nat → Nat) (i : Fin 32) :
    (alpha (PipeState.init imem)).reg i = 0 := by
  simp only [alpha, flush, pipeStepNop, extractSeq, PipeState.init]
  rfl

theorem init_hi_zero (imem : Nat → Nat) :
    (alpha (PipeState.init imem)).hi = 0 := by
  simp only [alpha, flush, pipeStepNop, extractSeq, PipeState.init]
  rfl

theorem init_lo_zero (imem : Nat → Nat) :
    (alpha (PipeState.init imem)).lo = 0 := by
  simp only [alpha, flush, pipeStepNop, extractSeq, PipeState.init]
  rfl

/-- Step simulation (Burch-Dill): flushing after a pipeline step
    equals one sequential step on the flushed state. -/
theorem step_simulation (s : PipeState) :
    alpha (pipeStep s) = seqStep (alpha s) s.imem := by
  sorry  -- The Burch-Dill commuting diagram — requires case analysis on opcode

/-- Inductive refinement: n pipeline steps = n sequential steps. -/
theorem pipeline_refines_seq (n : Nat) (s₀ : PipeState)
    (h_init : alpha s₀ = Cast3.Generated.MipsSeq_Step.State.init) :
    alpha (iterN pipeStep n s₀) =
    iterN (fun a => seqStep a s₀.imem) n Cast3.Generated.MipsSeq_Step.State.init := by
  sorry  -- Follows from iterN_sim + step_simulation

/-- Galois insertion: flushing an already-flushed state recovers it. -/
theorem galois_insertion (s : SeqState) (imem : Nat → Nat) :
    alpha (gamma s imem) = s := by
  simp only [alpha, gamma, flush, pipeStepNop, extractSeq,
             Cast3.Generated.MipsPipe.pipelineCycleNop,
             Cast3.Generated.MipsPipe.pipelineCycle]
  sorry  -- Requires showing NOP on gamma-state is identity

end Cast3.Proofs.MipsPipelineRefinement
