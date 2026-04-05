/-
Copyright (c) 2026 Intel Corporation. All rights reserved.
SPDX-License-Identifier: Apache-2.0

# Traces and Observations

Execution traces, channel value-sequence observations, and observational
equivalence.  Formalizes the semantic domain from Papadantonakis's
value sequence systems (decomposition plan, Section 3).

Layer 2: given an LTS and an execution trace, the **observation** on
channel C is the subsequence of values from `send C v` or `recv C v`
actions in the trace.  This is a pure projection.
-/

import FulcrumCSP.LTS

namespace FulcrumCSP

/-! ## Execution traces -/

/-- A valid execution trace of an LTS from state `s` to state `s'`:
    a sequence of actions witnessing a path in the transition graph. -/
inductive ValidTrace {S V : Type} (lts : LTS S V) :
    S → List (Action V) → S → Prop where
  /-- Empty trace: start and end state are the same. -/
  | nil {s : S} : ValidTrace lts s [] s
  /-- Extend a trace by one step. -/
  | cons {s s' s'' : S} {a : Action V} {as : List (Action V)} :
      lts.step s a s' → ValidTrace lts s' as s'' →
      ValidTrace lts s (a :: as) s''

/-- The set of all finite action traces of an LTS from its initial state. -/
def LTS.traces {S V : Type} (lts : LTS S V) : List (Action V) → Prop :=
  fun t => ∃ s', ValidTrace lts lts.init t s'

/-- A state `s'` is reachable from `s` in an LTS. -/
def LTS.reachable {S V : Type} (lts : LTS S V) (s s' : S) : Prop :=
  ∃ t, ValidTrace lts s t s'

/-- A state is reachable from the initial state. -/
def LTS.reachableFromInit {S V : Type} (lts : LTS S V) (s : S) : Prop :=
  lts.reachable lts.init s

/-! ## Observations (value sequences on channels) -/

/-- Extract the sequence of values communicated on channel `c` from a trace.
    Both sends and receives on `c` contribute to the observation.
    This is the observation function `obs` from the decomposition plan. -/
def observeChan {V : Type} (c : ChanId) : List (Action V) → List V
  | [] => []
  | .tau :: rest => observeChan c rest
  | .send c' v :: rest =>
      if c' = c then v :: observeChan c rest else observeChan c rest
  | .recv c' v :: rest =>
      if c' = c then v :: observeChan c rest else observeChan c rest

/-- The full observation of a trace: value sequences on all channels. -/
def observe {V : Type} (t : List (Action V)) : ChanId → List V :=
  fun c => observeChan c t

/-- `observeChan` distributes over trace concatenation. -/
theorem observeChan_append {V : Type} (c : ChanId)
    (t₁ t₂ : List (Action V)) :
    observeChan c (t₁ ++ t₂) = observeChan c t₁ ++ observeChan c t₂ := by
  induction t₁ with
  | nil => simp [observeChan]
  | cons a rest ih =>
    cases a with
    | tau => simp [observeChan, ih]
    | send c' v =>
      simp [observeChan]
      split <;> simp [ih]
    | recv c' v =>
      simp [observeChan]
      split <;> simp [ih]

/-- τ actions do not affect observations. -/
theorem observeChan_tau {V : Type} (c : ChanId) (rest : List (Action V)) :
    observeChan c (Action.tau :: rest) = observeChan c rest := by
  simp [observeChan]

/-! ## Observational equivalence -/

/-- Two traces are observationally equivalent on a set of external channels:
    they produce identical value sequences on every external channel. -/
def ObsEquiv {V : Type} (ext : ChanId → Prop) (t₁ t₂ : List (Action V)) : Prop :=
  ∀ (c : ChanId), ext c → observeChan c t₁ = observeChan c t₂

/-- Observational equivalence is reflexive. -/
theorem ObsEquiv.refl {V : Type} (ext : ChanId → Prop) (t : List (Action V)) :
    ObsEquiv ext t t :=
  fun _ _ => rfl

/-- Observational equivalence is symmetric. -/
theorem ObsEquiv.symm {V : Type} {ext : ChanId → Prop} {t₁ t₂ : List (Action V)}
    (h : ObsEquiv ext t₁ t₂) : ObsEquiv ext t₂ t₁ :=
  fun c hc => (h c hc).symm

/-- Observational equivalence is transitive. -/
theorem ObsEquiv.trans {V : Type} {ext : ChanId → Prop}
    {t₁ t₂ t₃ : List (Action V)}
    (h₁ : ObsEquiv ext t₁ t₂) (h₂ : ObsEquiv ext t₂ t₃) :
    ObsEquiv ext t₁ t₃ :=
  fun c hc => (h₁ c hc).trans (h₂ c hc)

/-! ## Deadlock freedom -/

/-- An LTS is deadlock-free if every reachable state has at least
    one successor. -/
def LTS.deadlockFree {S V : Type} (lts : LTS S V) : Prop :=
  ∀ s, lts.reachableFromInit s → ¬lts.isDeadlock s

end FulcrumCSP
