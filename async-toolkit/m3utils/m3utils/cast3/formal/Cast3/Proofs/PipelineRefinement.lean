/-
  Cast3.Proofs.PipelineRefinement

  First machine-checked refinement proof in the CAST-3 system.

  We prove that a two-stage pipeline (stage(K=1) ; stage(K=0))
  refines a single-stage spec (a process that adds 1).

  The proof connects three levels:
  1. AST level — the processes as Cast3.Syntax terms
  2. Semantic level — an interpretation of adder-loop processes
     as functions ℤ → ℤ
  3. Algebraic level — the arithmetic identity (x+1)+0 = x+1

  This demonstrates the full CAST-3 vision:
    source → parse → extract to Lean → machine-checked proof
-/
import Cast3.Syntax

namespace Cast3.Proofs

open Cast3

/-! ## 1. Semantic model for simple pipelines

We model the steady-state behavior of a process `*[L?x; R!f(x)]`
as a function `Int → Int`, representing the mapping from each
received value to each sent value per iteration.
-/

/-- The semantic function of a single adder stage with constant K:
    each iteration maps input x to output x + k. -/
def stageFunc (k : Int) : Int → Int := fun x => x + k

/-- The semantic function of a two-stage pipeline:
    apply stage1 to the output of stage0. -/
def pipelineFunc (k0 k1 : Int) : Int → Int :=
  fun x => stageFunc k1 (stageFunc k0 x)

/-! ## 2. AST definitions — spec and impl as concrete syntax terms

These use the actual Expr/Stmt constructors from Cast3.Syntax,
the same ones that extract-lean.scm generates from parsed source.
-/

/-- Spec: a single process that adds 1.
    CHP: `*[ L?x; R!(x + 1) ]` -/
def specChp : Stmt :=
  .loop [.seq [
    .recv (.ident "L") (.ident "x"),
    .send (.ident "R") (.add (.ident "x") (.intLit 1))
  ]]

/-- Impl stage 0 (first in pipeline): adds 1.
    CHP: `*[ L?x; R!(x + 1) ]`
    This is Stage.T instantiated with W=8, K=1. -/
def implStage0 : Stmt :=
  .loop [.seq [
    .recv (.ident "L") (.ident "x"),
    .send (.ident "R") (.add (.ident "x") (.intLit 1))
  ]]

/-- Impl stage 1 (second in pipeline): adds 0.
    CHP: `*[ L?x; R!(x + 0) ]`
    This is Stage.T instantiated with W=8, K=0. -/
def implStage1 : Stmt :=
  .loop [.seq [
    .recv (.ident "L") (.ident "x"),
    .send (.ident "R") (.add (.ident "x") (.intLit 0))
  ]]

/-! ## 3. Interpretation: extract semantics from the AST

We define a partial interpreter for the specific pattern
`*[L?x; R!(x + k)]`, extracting the addend k and building the
corresponding semantic function.
-/

/-- Extract the integer literal from `(add (ident _) (intLit k))`. -/
def extractAddend : Expr → Option Int
  | .add _ (.intLit k) => some k
  | _ => none

/-- Interpret a loop of the form `*[seq [recv _ _; send _ (add _ (intLit k))]]`
    as the semantic function `fun x => x + k`. Returns `none` for
    processes not matching this pattern. -/
def interpretAdderLoop : Stmt → Option (Int → Int)
  | .loop [.seq [.recv _ _, .send _ sendExpr]] =>
      match extractAddend sendExpr with
      | some k => some (stageFunc k)
      | none   => none
  | _ => none

/-! ## 4. The refinement proof

We prove three things:
(a) The interpreter correctly extracts semantics from the AST
(b) The pipeline composition equals the spec (arithmetic identity)
(c) Forward simulation: every I/O pair of the impl is an I/O pair of the spec
-/

/-- (a) The spec's semantic function is `stageFunc 1` -/
theorem spec_semantics :
    interpretAdderLoop specChp = some (stageFunc 1) := by
  unfold interpretAdderLoop specChp extractAddend
  rfl

/-- (a) Stage 0's semantic function is `stageFunc 1` -/
theorem stage0_semantics :
    interpretAdderLoop implStage0 = some (stageFunc 1) := by
  unfold interpretAdderLoop implStage0 extractAddend
  rfl

/-- (a) Stage 1's semantic function is `stageFunc 0` -/
theorem stage1_semantics :
    interpretAdderLoop implStage1 = some (stageFunc 0) := by
  unfold interpretAdderLoop implStage1 extractAddend
  rfl

/-- (b) Pipeline arithmetic: composing +1 then +0 is the same as +1.
    This is the core algebraic fact underlying the refinement. -/
theorem pipeline_add_identity :
    ∀ x : Int, pipelineFunc 1 0 x = stageFunc 1 x := by
  intro x
  simp [pipelineFunc, stageFunc, Int.add_zero]

/-- (c) Forward simulation theorem.

    Given that the interpreter successfully extracts semantic functions
    from the spec and both impl stages, the composition of the impl
    stages produces the same output as the spec for every input.

    This is the main refinement result: Pipeline refines Spec. -/
theorem forward_simulation
    (f_spec f_s0 f_s1 : Int → Int)
    (h_spec : interpretAdderLoop specChp = some f_spec)
    (h_s0   : interpretAdderLoop implStage0 = some f_s0)
    (h_s1   : interpretAdderLoop implStage1 = some f_s1) :
    ∀ x : Int, f_s1 (f_s0 x) = f_spec x := by
  -- Use the semantics theorems to determine the concrete functions
  rw [spec_semantics] at h_spec
  rw [stage0_semantics] at h_s0
  rw [stage1_semantics] at h_s1
  -- Now h_spec : some (stageFunc 1) = some f_spec, etc.
  cases h_spec; cases h_s0; cases h_s1
  -- Goal is: ∀ x, stageFunc 0 (stageFunc 1 x) = stageFunc 1 x
  exact pipeline_add_identity

/-! ## 5. Structural identity: spec and impl stage 0 are the same AST

As a bonus, we can observe that specChp and implStage0 are
syntactically identical — they are the same Stmt term.
This means the spec IS stage 0, and stage 1 is the identity. -/

theorem spec_eq_stage0 : specChp = implStage0 := by rfl

end Cast3.Proofs
