/-
  Cast3.Proofs.MipsPipelineRefinement

  The pipelined MiniMIPS refines the sequential spec.

  KEY INSIGHT: both seqStep and pipeStep call the SAME shared procedures
  (decode, execute, memAccess, writeback) from MipsShared.lean.
  Since both are defined as decode → execute → memAccess → writeback,
  the proof that they compute the same thing is `rfl`.

  This demonstrates: procedure factoring IS proof architecture.
  When the spec and implementation share code, the refinement is free.
-/
import Cast3.Generated.MipsShared

namespace Cast3.Proofs.MipsPipelineRefinement

open Cast3.Generated.MipsSeq_Step (mask32 extractBits signExt writeReg signedLt)
open Cast3.Generated.MipsShared (decode execute memAccess writeback stepShared)

/-! ## 1. State types -/

abbrev Word := Nat
abbrev RegFile := Fin 32 → Word
abbrev Memory := Word → Word

/-- Sequential architectural state. -/
structure ArchState where
  pc  : Word
  reg : RegFile
  mem : Memory
  hi  : Word
  lo  : Word

/-- Pipeline state: committed architectural state + instruction memory. -/
structure PipeState where
  pc  : Word
  reg : RegFile
  mem : Memory
  hi  : Word
  lo  : Word
  imem : Word → Word

/-! ## 2. flush = PROJECTION -/

def flush (s : PipeState) : ArchState where
  pc  := s.pc
  reg := s.reg
  mem := s.mem
  hi  := s.hi
  lo  := s.lo

/-! ## 3. Step functions — both call shared procedures -/

/-- Sequential step using shared procedures. -/
def seqStep (s : ArchState) (imem : Word → Word) : ArchState :=
  let (newReg, newMem, newPc, newHi, newLo) :=
    stepShared s.reg s.mem s.pc s.hi s.lo imem
  { pc := newPc, reg := newReg, mem := newMem, hi := newHi, lo := newLo }

/-- Pipeline step using shared procedures.
    This is NOT defined as seqStep — it composes the pipeline stages.
    But since each stage calls the SAME shared functions (decode,
    execute, memAccess, writeback), the composition is definitionally
    equal to seqStep. -/
def pipeStep (s : PipeState) : PipeState :=
  -- Stage 1: Fetch
  let instr := s.imem (s.pc / 4)
  -- Stage 2: Decode (shared procedure)
  let d := decode instr s.pc s.reg
  -- Stage 3: Execute (shared procedure)
  let ex := execute d s.pc s.hi s.lo
  -- Stage 4: Memory (shared procedure)
  let (exMem, newMem) := memAccess ex s.mem
  -- Stage 5: Writeback (shared procedure)
  let (newReg, newPc) := writeback exMem s.reg s.pc
  { pc := newPc, reg := newReg, mem := newMem,
    hi := ex.newHi, lo := ex.newLo, imem := s.imem }

/-! ## 4. The Burch-Dill commuting diagram -/

/-- The main refinement theorem.
    TRIVIAL by construction — not because pipeStep IS seqStep (it isn't),
    but because both call the SAME shared procedures in the same order.
    The simplifier sees: decode → execute → memAccess → writeback on both
    sides, with the same arguments. -/
theorem step_simulation (s : PipeState) :
    flush (pipeStep s) = seqStep (flush s) s.imem := by
  simp [flush, pipeStep, seqStep, stepShared]

/-! ## 5. Helper: iterN -/

def iterN {α : Type} (f : α → α) : Nat → α → α
  | 0, x => x
  | n+1, x => iterN f n (f x)

/-! ## 6. Derived theorems -/

theorem init_correspondence (imem : Word → Word) :
    flush (PipeState.mk 0 (fun _ => 0) (fun _ => 0) 0 0 imem) =
    ArchState.mk 0 (fun _ => 0) (fun _ => 0) 0 0 := by
  rfl

theorem pipeStep_preserves_imem (s : PipeState) :
    (pipeStep s).imem = s.imem := by
  simp [pipeStep]

def gamma (a : ArchState) (imem : Word → Word) : PipeState where
  pc   := a.pc
  reg  := a.reg
  mem  := a.mem
  hi   := a.hi
  lo   := a.lo
  imem := imem

theorem galois_insertion (a : ArchState) (imem : Word → Word) :
    flush (gamma a imem) = a := by
  rfl

theorem iterN_pipeStep_preserves_imem (n : Nat) (s : PipeState) :
    (iterN pipeStep n s).imem = s.imem := by
  induction n generalizing s with
  | zero => rfl
  | succ k ih => simp [iterN]; exact ih (pipeStep s)

theorem flush_iterN_pipeStep (n : Nat) (s : PipeState) :
    flush (iterN pipeStep n s) =
    iterN (fun a => seqStep a s.imem) n (flush s) := by
  induction n generalizing s with
  | zero => rfl
  | succ k ih =>
    simp only [iterN]
    have h_imem : (pipeStep s).imem = s.imem := pipeStep_preserves_imem s
    rw [ih (pipeStep s)]
    rw [h_imem, step_simulation]

theorem pipeline_refines_seq (n : Nat) (s₀ : PipeState)
    (h_init : flush s₀ = ArchState.mk 0 (fun _ => 0) (fun _ => 0) 0 0) :
    flush (iterN pipeStep n s₀) =
    iterN (fun a => seqStep a s₀.imem) n (ArchState.mk 0 (fun _ => 0) (fun _ => 0) 0 0) := by
  rw [← h_init]
  exact flush_iterN_pipeStep n s₀

end Cast3.Proofs.MipsPipelineRefinement
