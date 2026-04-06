/-
Copyright (c) 2026 Intel Corporation. All rights reserved.
SPDX-License-Identifier: Apache-2.0

# Worked Example: Reordering Two Independent Sends

The simplest concrete instance of the Martin reordering rule:
two consecutive sends on distinct channels commute.

    p :=  A ! 1 ; B ! 2
    q :=  B ! 2 ; A ! 1

With A = 0, B = 1, and values in `Nat`, this file does *not* invoke
the general `seq_comm_obs` theorem (still `sorry`).  Instead it
exhibits concrete `Steps` derivations for both programs and proves
that their observations on every channel agree by direct
computation.  This exercises the full stack:
`Stmt → Step → Steps → processLTS → ValidTrace → observeChan → ObsEquiv`.
-/

import FulcrumCSP.Trace

namespace FulcrumCSP
namespace Examples
namespace ReorderSends

/-! ## Value interpretation for `Nat` -/

instance : CspVal Nat where
  binOp
    | .add, a, b => a + b
    | .sub, a, b => a - b
    | .mul, a, b => a * b
    | .div, a, b => a / b
    | .rem, a, b => a % b
    | .eq,  a, b => if a = b then 1 else 0
    | .ne,  a, b => if a ≠ b then 1 else 0
    | .lt,  a, b => if a < b then 1 else 0
    | .le,  a, b => if a ≤ b then 1 else 0
    | .gt,  a, b => if a > b then 1 else 0
    | .ge,  a, b => if a ≥ b then 1 else 0
    | .and, a, b => a &&& b
    | .or,  a, b => a ||| b
    | .xor, a, b => a ^^^ b
    | .shl, a, b => a <<< b
    | .shr, a, b => a >>> b
  unOp
    | .neg, a => 0 - a
    | .not, a => if a = 0 then 1 else 0
  isTrue v := decide (v ≠ 0)
  fromBool b := if b then 1 else 0

/-! ## The two programs -/

/-- Channel `A`. -/
def A : ChanId := 0
/-- Channel `B`. -/
def B : ChanId := 1

/-- Program `p := A!1 ; B!2`. -/
def p : Stmt Nat :=
  .seq (.send A (.lit 1)) (.send B (.lit 2))

/-- Program `q := B!2 ; A!1`. -/
def q : Stmt Nat :=
  .seq (.send B (.lit 2)) (.send A (.lit 1))

/-- Trivial probe environment (unused by pure sends). -/
def pe : ProbeEnv := fun _ => false

/-- Initial store (all variables zero). -/
def σ₀ : Store Nat := fun _ => 0

/-! ## Concrete traces

The trace of `p` is `[send A 1, τ, send B 2]`:
  1. `seqStep` of `send A 1` — emits `send A 1`, drops to `seq skip (send B 2)`.
  2. `seqDone` — consumes the skip with a τ.
  3. `send B 2` — emits `send B 2`, drops to `skip`.

The trace of `q` is symmetric: `[send B 2, τ, send A 1]`. -/

/-- Canonical trace of `p`. -/
def tp : List (Action Nat) :=
  [.send A 1, .tau, .send B 2]

/-- Canonical trace of `q`. -/
def tq : List (Action Nat) :=
  [.send B 2, .tau, .send A 1]

/-- `p` takes `tp` from its initial configuration to `(skip, σ₀)`. -/
theorem p_steps :
    Steps pe (p, σ₀) tp (.skip, σ₀) := by
  unfold p tp
  refine .cons (.seqStep (.send A (.lit 1) σ₀)) ?_
  refine .cons (.seqDone (.send B (.lit 2)) σ₀) ?_
  refine .cons (.send B (.lit 2) σ₀) ?_
  exact .nil

/-- `q` takes `tq` from its initial configuration to `(skip, σ₀)`. -/
theorem q_steps :
    Steps pe (q, σ₀) tq (.skip, σ₀) := by
  unfold q tq
  refine .cons (.seqStep (.send B (.lit 2) σ₀)) ?_
  refine .cons (.seqDone (.send A (.lit 1)) σ₀) ?_
  refine .cons (.send A (.lit 1) σ₀) ?_
  exact .nil

/-! ## Lifting to the LTS and `ValidTrace`

`processLTS` wraps `Step` as an LTS.  `ValidTrace` is the list-indexed
path predicate on `LTS.step`.  They match up step-for-step. -/

/-- Any `Steps` derivation lifts to a `ValidTrace` of the induced `processLTS`. -/
theorem steps_to_validTrace {prog : Stmt Nat}
    {c c' : Config Nat} {t : List (Action Nat)}
    (h : Steps pe c t c') :
    ValidTrace (processLTS prog pe) c t c' := by
  induction h with
  | nil => exact .nil
  | cons hstep _ ih => exact .cons hstep ih

/-- `tp` is a trace of the process LTS of `p`. -/
theorem tp_is_trace : (processLTS p pe).traces tp := by
  refine ⟨(.skip, σ₀), ?_⟩
  -- The LTS's init is `(p, σ₀)` by construction of `processLTS`.
  have h : Steps pe ((processLTS p pe).init) tp (.skip, σ₀) := p_steps
  exact steps_to_validTrace h

/-- `tq` is a trace of the process LTS of `q`. -/
theorem tq_is_trace : (processLTS q pe).traces tq := by
  refine ⟨(.skip, σ₀), ?_⟩
  have h : Steps pe ((processLTS q pe).init) tq (.skip, σ₀) := q_steps
  exact steps_to_validTrace h

/-! ## Observation equivalence of `tp` and `tq`

The order of send actions in the trace does not matter: `observeChan`
projects each trace to a single channel, and on channel `A` both
traces yield `[1]`, on channel `B` both yield `[2]`, and on any
other channel both yield `[]`. -/

/-- On channel `A`, both traces yield the same value sequence `[1]`. -/
theorem obs_A : observeChan A tp = observeChan A tq := by
  decide

/-- On channel `B`, both traces yield the same value sequence `[2]`. -/
theorem obs_B : observeChan B tp = observeChan B tq := by
  decide

/-- On any other channel, both traces yield `[]`. -/
theorem obs_other (c : ChanId) (hA : c ≠ A) (hB : c ≠ B) :
    observeChan c tp = observeChan c tq := by
  have hA' : (A : ChanId) ≠ c := fun h => hA h.symm
  have hB' : (B : ChanId) ≠ c := fun h => hB h.symm
  simp [tp, tq, observeChan, hA', hB']

/-- The two traces are observationally equivalent on **every** channel. -/
theorem tp_tq_obsEquiv : ObsEquiv (fun _ => True) tp tq := by
  intro c _
  by_cases hA : c = A
  · subst hA; exact obs_A
  · by_cases hB : c = B
    · subst hB; exact obs_B
    · exact obs_other c hA hB

/-! ## End-to-end: a concrete instance of the reorder rule

This is the statement the general `seq_comm_obs` theorem would give
us, specialized to `p` and `q`: for the canonical trace `tp` of `p`,
there is a trace `tq` of `q` that agrees with it on every channel. -/

theorem reorder_p_q :
    ∃ t' : List (Action Nat),
      (processLTS q pe).traces t' ∧ ObsEquiv (fun _ => True) tp t' :=
  ⟨tq, tq_is_trace, tp_tq_obsEquiv⟩

end ReorderSends
end Examples
end FulcrumCSP
