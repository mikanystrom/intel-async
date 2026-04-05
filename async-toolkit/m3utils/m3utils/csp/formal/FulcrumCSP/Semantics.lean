/-
Copyright (c) 2026 Intel Corporation. All rights reserved.
SPDX-License-Identifier: Apache-2.0

# Fulcrum CSP Operational Semantics

Small-step operational semantics for Fulcrum CSP processes.
Defines the transition relation on configurations `(Stmt × Store)`,
labeled by actions `(τ | send C v | recv C v)`.

The semantics is parameterized by a `CspVal V` instance that
interprets operators and guards over the value type `V`.
-/

import FulcrumCSP.Syntax

namespace FulcrumCSP

/-! ## Value interpretation -/

/-- Value operations required for expression evaluation and guard testing. -/
class CspVal (V : Type) where
  /-- Interpret a binary operator on two values. -/
  binOp : BinOp → V → V → V
  /-- Interpret a unary operator on a value. -/
  unOp : UnOp → V → V
  /-- Guard truth test: returns `true` iff the value represents a true guard.
      Convention: nonzero is true (following C / Fulcrum CSP). -/
  isTrue : V → Bool
  /-- Convert a boolean to a value (for probe results). -/
  fromBool : Bool → V

/-! ## Store -/

/-- Variable store: total function from variable identifiers to values. -/
def Store (V : Type) := VarId → V

/-- Update a store at a single variable. -/
def Store.update {V : Type} (σ : Store V) (x : VarId) (v : V) : Store V :=
  fun y => if y = x then v else σ y

@[simp]
theorem Store.update_same {V : Type} (σ : Store V) (x : VarId) (v : V) :
    σ.update x v x = v := by
  simp [Store.update]

@[simp]
theorem Store.update_other {V : Type} (σ : Store V) (x y : VarId) (v : V)
    (h : y ≠ x) : σ.update x v y = σ y := by
  simp [Store.update, h]

/-! ## Expression evaluation -/

/-- Probe environment: maps channel IDs to their probe value.
    At the per-process level this is supplied externally; at the
    system level it is derived from channel buffer state.
    (Fulcrum CSP Reference Manual, §2.8.13.) -/
def ProbeEnv := ChanId → Bool

/-- Evaluate a *pure* expression in a store with probe environment.

    `probe c` evaluates to the probe environment value (system-dependent).
    `recvExpr c` and `peek c` are **effectful** (they block and consume/read
    channel data); they cannot be evaluated by this function and are
    handled by dedicated `Step` rules instead.  When encountered here,
    they return `default` — callers must ensure effectful sub-expressions
    have been sequenced out before calling `eval`. -/
def eval {V : Type} [CspVal V] [Inhabited V]
    (σ : Store V) (pe : ProbeEnv) : Expr V → V
  | .lit v => v
  | .var x => σ x
  | .binOp op l r => CspVal.binOp op (eval σ pe l) (eval σ pe r)
  | .unOp op e => CspVal.unOp op (eval σ pe e)
  | .probe c => CspVal.fromBool (pe c)
  | .recvExpr _ => default  -- effectful; handled by Step rules
  | .peek _ => default      -- effectful; handled by Step rules

/-! ## Actions -/

/-- Observable actions on the LTS. -/
inductive Action (V : Type) where
  /-- Internal (silent) action. -/
  | tau
  /-- Send value `v` on channel `c`. -/
  | send (c : ChanId) (v : V)
  /-- Receive value `v` on channel `c`. -/
  | recv (c : ChanId) (v : V)
  deriving Repr

instance {V : Type} : Inhabited (Action V) := ⟨Action.tau⟩

/-- Control-skeleton projection: forget the value, keep only direction
    and channel.  Corresponds to the action labels in `lts.scm`. -/
inductive ControlAction where
  | tau
  | send (c : ChanId)
  | recv (c : ChanId)
  deriving DecidableEq, Repr

/-- Project an action to its control-skeleton form. -/
def Action.control {V : Type} : Action V → ControlAction
  | .tau => .tau
  | .send c _ => .send c
  | .recv c _ => .recv c

/-! ## Process configuration -/

/-- Process configuration: current statement and variable store. -/
abbrev Config (V : Type) := Stmt V × Store V

/-! ## Small-step transition relation -/

/-- Small-step transition relation for a single CSP process.

    Parameterized by a `ProbeEnv` that supplies the current probe values
    for each channel.  At the per-process level the probe environment is
    externally supplied; at the system level it is derived from channel
    buffer state (see `LTS.lean`).

    Intra-process parallel composition (`par`) uses interleaving semantics
    with shared state.  Channel synchronization occurs only at the system
    level via product LTS composition. -/
inductive Step {V : Type} [CspVal V] [Inhabited V]
    (pe : ProbeEnv) : Config V → Action V → Config V → Prop where

  /-- Assignment: `x := e` evaluates `e` and updates the store. -/
  | assign (x : VarId) (e : Expr V) (σ : Store V) :
      Step pe (Stmt.assign x e, σ) .tau (Stmt.skip, σ.update x (eval σ pe e))

  /-- Send: `C ! e` emits a send action with the evaluated value. -/
  | send (c : ChanId) (e : Expr V) (σ : Store V) :
      Step pe (Stmt.send c e, σ) (.send c (eval σ pe e)) (Stmt.skip, σ)

  /-- Receive: `C ? x` accepts any value `v` from the environment. -/
  | recv (c : ChanId) (x : VarId) (v : V) (σ : Store V) :
      Step pe (Stmt.recv c x, σ) (.recv c v) (Stmt.skip, σ.update x v)

  /-- Sequential: propagate a step through the left operand. -/
  | seqStep {s₁ s₂ : Stmt V} {σ : Store V} {a : Action V}
      {s₁' : Stmt V} {σ' : Store V} :
      Step pe (s₁, σ) a (s₁', σ') →
      Step pe (Stmt.seq s₁ s₂, σ) a (Stmt.seq s₁' s₂, σ')

  /-- Sequential: left operand terminated, continue with right. -/
  | seqDone (s₂ : Stmt V) (σ : Store V) :
      Step pe (Stmt.seq .skip s₂, σ) .tau (s₂, σ)

  /-- Parallel: left branch steps. -/
  | parLeft {s₁ s₂ : Stmt V} {σ : Store V} {a : Action V}
      {s₁' : Stmt V} {σ' : Store V} :
      Step pe (s₁, σ) a (s₁', σ') →
      Step pe (Stmt.par s₁ s₂, σ) a (Stmt.par s₁' s₂, σ')

  /-- Parallel: right branch steps. -/
  | parRight {s₁ s₂ : Stmt V} {σ : Store V} {a : Action V}
      {s₂' : Stmt V} {σ' : Store V} :
      Step pe (s₂, σ) a (s₂', σ') →
      Step pe (Stmt.par s₁ s₂, σ) a (Stmt.par s₁ s₂', σ')

  /-- Parallel: both branches terminated. -/
  | parDone (σ : Store V) :
      Step pe (Stmt.par .skip .skip, σ) .tau (Stmt.skip, σ)

  /-- Deterministic selection: choose branch `i` whose guard is true.
      Execution is suspended (no transition) until at least one guard
      is true.  For well-formed programs, at most one guard is true.
      (Fulcrum CSP Reference Manual, §2.6.8: Selection statement.) -/
  | detSel {cmds : List (Expr V × Stmt V)} {σ : Store V}
      (i : Fin cmds.length)
      (hg : CspVal.isTrue (eval σ pe (cmds.get i).1) = true) :
      Step pe (.detSel cmds, σ) .tau ((cmds.get i).2, σ)

  /-- Nondeterministic selection: choose any branch whose guard is true.
      (Fulcrum CSP Reference Manual, §2.6.8: Sep is `:` instead of `[]`.) -/
  | nondetSel {cmds : List (Expr V × Stmt V)} {σ : Store V}
      (i : Fin cmds.length)
      (hg : CspVal.isTrue (eval σ pe (cmds.get i).1) = true) :
      Step pe (.nondetSel cmds, σ) .tau ((cmds.get i).2, σ)

  /-- Loop: unfold one iteration.  Choose branch `i` whose guard is true;
      execute its body, then repeat the loop.
      (Fulcrum CSP Reference Manual, §2.6.9: Repetition statement.) -/
  | loopStep {cmds : List (Expr V × Stmt V)} {σ : Store V}
      (i : Fin cmds.length)
      (hg : CspVal.isTrue (eval σ pe (cmds.get i).1) = true) :
      Step pe (.loop cmds, σ) .tau (.seq (cmds.get i).2 (.loop cmds), σ)

  /-- Loop termination: when no guard is true, the repetition terminates
      normally (becomes `skip`).
      (Fulcrum CSP Reference Manual, §2.6.9: "amounts to the execution
      of `skip` if no `G_i` is true".) -/
  | loopDone {cmds : List (Expr V × Stmt V)} {σ : Store V}
      (hg : ∀ (i : Fin cmds.length), CspVal.isTrue (eval σ pe (cmds.get i).1) = false) :
      Step pe (.loop cmds, σ) .tau (.skip, σ)

/-! ## Multi-step relation -/

/-- Reflexive-transitive closure of the step relation. -/
inductive Steps {V : Type} [CspVal V] [Inhabited V]
    (pe : ProbeEnv) : Config V → List (Action V) → Config V → Prop where
  /-- Zero steps. -/
  | nil {c : Config V} : Steps pe c [] c
  /-- One step followed by more steps. -/
  | cons {c c' c'' : Config V} {a : Action V} {as : List (Action V)} :
      Step pe c a c' → Steps pe c' as c'' → Steps pe c (a :: as) c''

end FulcrumCSP
