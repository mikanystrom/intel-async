/-
Copyright (c) 2026 Intel Corporation. All rights reserved.
SPDX-License-Identifier: Apache-2.0

# Forward Simulation

Framework for proving observational equivalence via forward simulation
relations.  Each decomposition step in the Martin synthesis flow
produces a **witness**: a forward simulation relation with a proof that
the implementation refines the specification.

This is Layer 3 of the semantic model (decomposition plan, Section 3):
a forward simulation `R : ImplState → SpecState → Prop` satisfying
initial, step, and stuttering conditions.

Forward simulation implies observational equivalence: if `R` is a
simulation, then every implementation trace has the same external
observations as some specification trace.
-/

import FulcrumCSP.Trace

namespace FulcrumCSP

/-! ## Forward simulation -/

/-- Forward simulation from an implementation LTS to a specification LTS.

    The relation `R` links implementation states to specification states.
    For each implementation step, the specification must match with the
    same observable action, or stutter on τ.

    **Stuttering:** τ steps in the implementation may correspond to zero
    spec steps (`R` preserved without a spec transition).  A well-foundedness
    condition on stuttering is needed in the general case to rule out infinite
    stuttering; for concrete CSP programs with bounded loop bodies, this is
    always satisfied. -/
structure ForwardSim {SI SS V : Type}
    (impl : LTS SI V) (spec : LTS SS V) (R : SI → SS → Prop) where
  /-- The initial states are related. -/
  init : R impl.init spec.init
  /-- τ step: either the relation is preserved without a spec step
      (stuttering), or the spec takes a matching τ step. -/
  step_tau : ∀ (si : SI) (ss : SS) (si' : SI),
      R si ss → impl.step si .tau si' →
      R si' ss ∨ ∃ ss' : SS, spec.step ss .tau ss' ∧ R si' ss'
  /-- Send step: the spec must take the same send action. -/
  step_send : ∀ (si : SI) (ss : SS) (si' : SI) (c : ChanId) (v : V),
      R si ss → impl.step si (.send c v) si' →
      ∃ ss' : SS, spec.step ss (.send c v) ss' ∧ R si' ss'
  /-- Receive step: the spec must take the same receive action. -/
  step_recv : ∀ (si : SI) (ss : SS) (si' : SI) (c : ChanId) (v : V),
      R si ss → impl.step si (.recv c v) si' →
      ∃ ss' : SS, spec.step ss (.recv c v) ss' ∧ R si' ss'

/-! ## Composition of simulations -/

/-- Relational composition of two relations. -/
def RelCompose {A B C : Type} (R₁ : A → B → Prop) (R₂ : B → C → Prop) :
    A → C → Prop :=
  fun a c => ∃ b, R₁ a b ∧ R₂ b c

/-- Composition of forward simulations: if `R₁` simulates `lts₁` by `lts₂`,
    and `R₂` simulates `lts₂` by `lts₃`, then the relational composition
    `R₂ ∘ R₁` simulates `lts₁` by `lts₃`.

    This is the key property that makes the transformation DAG work:
    each edge has a simulation, and the composition along any path
    gives an end-to-end simulation. -/
theorem ForwardSim.compose {S₁ S₂ S₃ V : Type}
    {lts₁ : LTS S₁ V} {lts₂ : LTS S₂ V} {lts₃ : LTS S₃ V}
    {R₁ : S₁ → S₂ → Prop} {R₂ : S₂ → S₃ → Prop}
    (fs₁ : ForwardSim lts₁ lts₂ R₁) (fs₂ : ForwardSim lts₂ lts₃ R₂) :
    ForwardSim lts₁ lts₃ (RelCompose R₁ R₂) where
  init := ⟨lts₂.init, fs₁.init, fs₂.init⟩
  step_tau si ss si' hR hstep := by
    obtain ⟨sm, hr1, hr2⟩ := hR
    -- fs₁ matches the impl tau step
    rcases fs₁.step_tau si sm si' hr1 hstep with h_stutter₁ | ⟨sm', hstep_m, hr1'⟩
    · -- fs₁ stutters: R₁ si' sm still holds, R₂ unchanged
      exact Or.inl ⟨sm, h_stutter₁, hr2⟩
    · -- fs₁ produces a tau step in lts₂; ask fs₂ to match it
      rcases fs₂.step_tau sm ss sm' hr2 hstep_m with h_stutter₂ | ⟨ss', hstep_s, hr2'⟩
      · exact Or.inl ⟨sm', hr1', h_stutter₂⟩
      · exact Or.inr ⟨ss', hstep_s, sm', hr1', hr2'⟩
  step_send si ss si' c v hR hstep := by
    obtain ⟨sm, hr1, hr2⟩ := hR
    obtain ⟨sm', hstep_m, hr1'⟩ := fs₁.step_send si sm si' c v hr1 hstep
    obtain ⟨ss', hstep_s, hr2'⟩ := fs₂.step_send sm ss sm' c v hr2 hstep_m
    exact ⟨ss', hstep_s, sm', hr1', hr2'⟩
  step_recv si ss si' c v hR hstep := by
    obtain ⟨sm, hr1, hr2⟩ := hR
    obtain ⟨sm', hstep_m, hr1'⟩ := fs₁.step_recv si sm si' c v hr1 hstep
    obtain ⟨ss', hstep_s, hr2'⟩ := fs₂.step_recv sm ss sm' c v hr2 hstep_m
    exact ⟨ss', hstep_s, sm', hr1', hr2'⟩

/-! ## Soundness: simulation implies observational equivalence -/

/-- Forward simulation preserves observations: for every implementation
    trace, there exists a specification trace with the same observations
    on all external channels.

    This is the main soundness theorem.  The proof is by induction on
    the implementation trace, using the simulation relation to construct
    the corresponding specification trace.

    **Note:** This theorem requires a bounded-stuttering condition to
    handle τ steps that don't advance the spec.  For CSP programs with
    finite loop bodies, this is always satisfied.  The full statement
    with the well-foundedness condition is deferred to Phase 2. -/
theorem ForwardSim.soundness {SI SS V : Type}
    {impl : LTS SI V} {spec : LTS SS V} {R : SI → SS → Prop}
    (_fs : ForwardSim impl spec R)
    {ext : ChanId → Prop}
    (t : List (Action V)) (_ht : impl.traces t) :
    ∃ t' : List (Action V), spec.traces t' ∧ ObsEquiv ext t t' := by
  sorry -- Phase 2: proof by induction on ValidTrace

/-! ## Identity simulation -/

/-- The identity simulation: any LTS simulates itself via `Eq`. -/
def ForwardSim.id {S V : Type} (lts : LTS S V) :
    ForwardSim lts lts (· = ·) where
  init := rfl
  step_tau := by
    intro si ss si' heq hstep
    subst heq
    exact Or.inr ⟨si', hstep, rfl⟩
  step_send := by
    intro si ss si' c v heq hstep
    subst heq
    exact ⟨si', hstep, rfl⟩
  step_recv := by
    intro si ss si' c v heq hstep
    subst heq
    exact ⟨si', hstep, rfl⟩

end FulcrumCSP
