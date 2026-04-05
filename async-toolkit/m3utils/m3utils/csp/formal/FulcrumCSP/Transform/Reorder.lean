/-
Copyright (c) 2026 Intel Corporation. All rights reserved.
SPDX-License-Identifier: Apache-2.0

# Statement Reordering Transform

Syntactic variable and channel sets for expressions and statements,
independence predicate, and the commutativity theorem for independent
sequential statements.

The key result (`seq_comm_obs`) states that two independent statements
(disjoint variables and channels) can be swapped in a sequential
composition while preserving observations on all channels.  This is
the foundation for the reordering pass in Martin's decomposition flow.

(Fulcrum CSP Reference Manual, Section 2.6: Composition statements.)
-/

import FulcrumCSP.Simulation
import Mathlib.Data.Finset.Basic

namespace FulcrumCSP

/-! ## Syntactic variable and channel sets for expressions -/

/-- Variables referenced by an expression. -/
def Expr.vars {V : Type} : Expr V → Finset VarId
  | .lit _ => ∅
  | .var x => {x}
  | .binOp _ l r => l.vars ∪ r.vars
  | .unOp _ e => e.vars
  | .probe _ => ∅
  | .recvExpr _ => ∅
  | .peek _ => ∅

/-- Channels referenced by an expression (probe, recvExpr, peek). -/
def Expr.chans {V : Type} : Expr V → Finset ChanId
  | .lit _ => ∅
  | .var _ => ∅
  | .binOp _ l r => l.chans ∪ r.chans
  | .unOp _ e => e.chans
  | .probe c => {c}
  | .recvExpr c => {c}
  | .peek c => {c}

/-! ## Syntactic variable and channel sets for statements -/

/-- Variables referenced or assigned by a statement. -/
def Stmt.vars {V : Type} : Stmt V → Finset VarId
  | .skip => ∅
  | .assign x e => {x} ∪ e.vars
  | .send _ e => e.vars
  | .recv _ x => {x}
  | .seq s₁ s₂ => s₁.vars ∪ s₂.vars
  | .par s₁ s₂ => s₁.vars ∪ s₂.vars
  | .detSel cmds => varsOfCmds cmds
  | .nondetSel cmds => varsOfCmds cmds
  | .loop cmds => varsOfCmds cmds
where
  varsOfCmds {V : Type} : List (Expr V × Stmt V) → Finset VarId
    | [] => ∅
    | (g, b) :: rest => g.vars ∪ b.vars ∪ varsOfCmds rest

/-- Channels referenced by a statement (send, recv, and channels in
    sub-expressions such as probes). -/
def Stmt.chans {V : Type} : Stmt V → Finset ChanId
  | .skip => ∅
  | .assign _ e => e.chans
  | .send c e => {c} ∪ e.chans
  | .recv c _ => {c}
  | .seq s₁ s₂ => s₁.chans ∪ s₂.chans
  | .par s₁ s₂ => s₁.chans ∪ s₂.chans
  | .detSel cmds => chansOfCmds cmds
  | .nondetSel cmds => chansOfCmds cmds
  | .loop cmds => chansOfCmds cmds
where
  chansOfCmds {V : Type} : List (Expr V × Stmt V) → Finset ChanId
    | [] => ∅
    | (g, b) :: rest => g.chans ∪ b.chans ∪ chansOfCmds rest

/-! ## Independence -/

/-- Two statements are independent if they reference disjoint variables
    and disjoint channels.  Independent statements can be freely
    reordered in sequential composition without changing observations.
    (Decomposition plan, Section 4.1.) -/
def Independent {V : Type} (s₁ s₂ : Stmt V) : Prop :=
  Disjoint s₁.vars s₂.vars ∧ Disjoint s₁.chans s₂.chans

/-! ## Helper lemmas -/

/-- If two stores agree on every variable in `Expr.vars e`, then
    `eval` produces the same result.  This justifies reordering
    assignments that do not interfere with expression evaluation. -/
theorem eval_store_agree {V : Type} [CspVal V] [Inhabited V]
    (e : Expr V) (σ₁ σ₂ : Store V) (pe : ProbeEnv)
    (h : ∀ x ∈ e.vars, σ₁ x = σ₂ x) :
    eval σ₁ pe e = eval σ₂ pe e := by
  sorry

/-- If channel `c` is not in `Stmt.chans s`, then no trace of `s`
    produces any observable action on `c`.  This is the channel-level
    analogue of the frame condition: a statement cannot affect channels
    it does not mention. -/
theorem obs_disjoint_chans {V : Type} [CspVal V] [Inhabited V]
    (s : Stmt V) (c : ChanId) (hc : c ∉ s.chans)
    (t : List (Action V)) (σ σ' : Store V) (pe : ProbeEnv)
    (ht : Steps pe (s, σ) t (Stmt.skip, σ')) :
    observeChan c t = [] := by
  sorry

/-! ## Main reordering theorem -/

/-- Independent statements can be swapped in sequential composition
    while preserving observations on all channels.

    More precisely: for every trace of `seq s₁ s₂` there exists a
    trace of `seq s₂ s₁` that is observationally equivalent on all
    channels, and vice versa.

    This is the correctness theorem for the reordering transform
    in the Martin decomposition flow (decomposition plan, Section 4.1). -/
theorem seq_comm_obs {V : Type} [CspVal V] [Inhabited V]
    (s₁ s₂ : Stmt V) (pe : ProbeEnv)
    (hind : Independent s₁ s₂)
    (ext : ChanId → Prop)
    (t : List (Action V))
    (ht : (processLTS (Stmt.seq s₁ s₂) pe).traces t) :
    ∃ t' : List (Action V),
      (processLTS (Stmt.seq s₂ s₁) pe).traces t' ∧ ObsEquiv ext t t' := by
  sorry

end FulcrumCSP
