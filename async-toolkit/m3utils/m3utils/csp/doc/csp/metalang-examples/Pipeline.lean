/-
Copyright (c) 2026 Intel Corporation.  All rights reserved.
SPDX-License-Identifier: Apache-2.0

Pipeline.lean --- 2-stage pipeline, Lean-native meta-language version.

This file shows how the running example is expressed as Lean 4
terms, using a deep embedding of Fulcrum CSP.  The actual proof
skeleton lives in `../../../formal/FulcrumCSP/`; this file is a
self-contained illustration for the metalang study.

Two surfaces are shown:
  1. Raw constructor form  (`specRaw`, `stageRaw`)   -- what the AST
     actually looks like after parsing or macro expansion.
  2. DSL form via `⟨chp| ... ⟩`                       -- what a
     designer would write, given the small syntax macro sketched
     in §6.3 of the study.  The DSL lowers to the raw form.
-/

namespace MetalangStudy.Pipeline

/-- Minimal stand-ins for the real Fulcrum CSP AST; the production
    versions live in `FulcrumCSP.Syntax` and are richer. -/
abbrev ChanId := String
abbrev VarId  := String

inductive Expr where
  | var : VarId → Expr
  | lit : Nat → Expr
  | add : Expr → Expr → Expr
  deriving Repr

inductive Stmt where
  | skip   : Stmt
  | assign : VarId → Expr → Stmt
  | send   : ChanId → Expr → Stmt
  | recv   : ChanId → VarId → Stmt
  | seq    : Stmt → Stmt → Stmt
  | par    : Stmt → Stmt → Stmt
  | loop   : Stmt → Stmt   -- *[ S ]
  deriving Repr

structure Proc where
  name : String
  body : Stmt
  deriving Repr

/-- Placeholder relation; `Refines impl spec` means "the implementation
    `impl` refines the specification `spec`" (i.e. every observation
    of `impl` is an observation of `spec`).  The real definition uses
    a forward simulation on labelled transition systems.  See
    `FulcrumCSP.Simulation.ForwardSim`. -/
axiom Refines : Proc → Proc → Prop
axiom refines_refl : ∀ p, Refines p p
axiom refines_trans : ∀ {p q r}, Refines p q → Refines q r → Refines p r

/-! ### Raw AST form -/

def specRaw : Proc where
  name := "spec"
  body :=
    .loop <|
      .seq (.recv "L" "x")
           (.send "R" (.add (.var "x") (.lit 1)))

/-- A parameterised stage: increments by `k`. -/
def stageRaw (k : Nat) : Proc where
  name := s!"stage_{k}"
  body :=
    .loop <|
      .seq (.recv "L" "x")
           (.send "R" (.add (.var "x") (.lit k)))

/-- The implementation composes two stages via an intermediate
    channel `mid`.  A renaming helper (elided) retargets `R` of
    the first stage and `L` of the second to `mid`.  -/
def implRaw : Proc :=
  let s0 := stageRaw 1            -- L?x; mid!(x+1)
  let s1 := stageRaw 0            -- mid?x; R!(x+0)
  { name := "impl", body := .par s0.body s1.body }

/-! ### Proof sketch: the transformation DAG as Lean code -/

/-- A transformation edge: a source (before), a target (after), and
    a proof that the target refines the source (i.e. every
    observation of the new program was already possible for the
    old one). -/
structure XformEdge where
  name    : String
  source  : Proc
  target  : Proc
  witness : Refines target source

/-- Decomposition DAG for this example.  One edge suffices:
    `impl` refines `spec`, justified by the generic projection
    theorem.  In the full framework there is a second edge for
    token insertion, omitted here for brevity.  -/
axiom projection_lemma : Refines implRaw specRaw

/-- A transformation edge bundles the two endpoints with the proof. -/
def projectionEdge : XformEdge :=
  { name    := "projection"
  , source  := specRaw      -- before transformation
  , target  := implRaw      -- after transformation
  , witness := projection_lemma }

def pipelineDag : List XformEdge := [projectionEdge]

/-- End-to-end: the implementation refines the specification. -/
theorem impl_refines_spec : Refines implRaw specRaw :=
  projection_lemma

/-! ### DSL sketch (illustrative)

The goal of the `⟨chp| ... ⟩` syntax category is to let designers
write

  def spec : Proc :=
    ⟨chp| *[ L?x ; R!(x + 1) ] ⟩

which the Lean macro elaborator expands to the raw form above.
The full macro implementation is roughly 200 lines of
metaprogramming (cf. §6.3 of the study).  This file shows only the
raw form so that it typechecks stand-alone.
-/

end MetalangStudy.Pipeline
