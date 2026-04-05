/-
Copyright (c) 2026 Intel Corporation. All rights reserved.
SPDX-License-Identifier: Apache-2.0

# Statement Projection Transform

Projection operator: given a set of "interesting" variables, strip out
assignments to variables outside the set while retaining all channel
operations and control structure.  This is the core of the Martin
decomposition: each sub-process sees only its own variables.

The main result (`projection_correct`) states that projection preserves
observations on all channels, under a non-interference side condition.

(Decomposition plan, Section 4.2: Process projection.)
-/

import FulcrumCSP.Transform.Reorder

namespace FulcrumCSP

/-! ## Projection operator -/

/-- Project a statement onto a set of variables `vs`.

    - Assignments to variables in `vs` are retained; others become `skip`.
    - All channel operations (send, recv) are retained regardless of `vs`,
      since they constitute the observable behavior.
    - Structural connectives (seq, par, selections, loops) are projected
      recursively into their sub-statements.

    (Decomposition plan, Section 4.2.) -/
def Stmt.project {V : Type} (vs : Finset VarId) : Stmt V → Stmt V
  | .skip => .skip
  | .assign x e => if x ∈ vs then .assign x e else .skip
  | .send c e => .send c e
  | .recv c x => .recv c x
  | .seq s₁ s₂ => .seq (s₁.project vs) (s₂.project vs)
  | .par s₁ s₂ => .par (s₁.project vs) (s₂.project vs)
  | .detSel cmds => .detSel (projectCmds vs cmds)
  | .nondetSel cmds => .nondetSel (projectCmds vs cmds)
  | .loop cmds => .loop (projectCmds vs cmds)
where
  projectCmds {V : Type} (vs : Finset VarId) :
      List (Expr V × Stmt V) → List (Expr V × Stmt V)
    | [] => []
    | (g, b) :: rest => (g, b.project vs) :: projectCmds vs rest

/-! ## Sub-statement predicates (inductive, to avoid termination issues
    with nested `List (Expr V × Stmt V)`) -/

/-- `SendExprOf s c e` holds when `s` contains a `send c e` sub-statement. -/
inductive SendExprOf {V : Type} : Stmt V → ChanId → Expr V → Prop where
  | here (c : ChanId) (e : Expr V) : SendExprOf (.send c e) c e
  | seqL {s₁ s₂ : Stmt V} {c : ChanId} {e : Expr V} :
      SendExprOf s₁ c e → SendExprOf (.seq s₁ s₂) c e
  | seqR {s₁ s₂ : Stmt V} {c : ChanId} {e : Expr V} :
      SendExprOf s₂ c e → SendExprOf (.seq s₁ s₂) c e
  | parL {s₁ s₂ : Stmt V} {c : ChanId} {e : Expr V} :
      SendExprOf s₁ c e → SendExprOf (.par s₁ s₂) c e
  | parR {s₁ s₂ : Stmt V} {c : ChanId} {e : Expr V} :
      SendExprOf s₂ c e → SendExprOf (.par s₁ s₂) c e
  | detSelBody {cmds : List (Expr V × Stmt V)} {c : ChanId} {e : Expr V}
      {g : Expr V} {b : Stmt V} :
      (g, b) ∈ cmds → SendExprOf b c e → SendExprOf (.detSel cmds) c e
  | nondetSelBody {cmds : List (Expr V × Stmt V)} {c : ChanId} {e : Expr V}
      {g : Expr V} {b : Stmt V} :
      (g, b) ∈ cmds → SendExprOf b c e → SendExprOf (.nondetSel cmds) c e
  | loopBody {cmds : List (Expr V × Stmt V)} {c : ChanId} {e : Expr V}
      {g : Expr V} {b : Stmt V} :
      (g, b) ∈ cmds → SendExprOf b c e → SendExprOf (.loop cmds) c e

/-- `AssignOf s x e` holds when `s` contains an `assign x e` sub-statement. -/
inductive AssignOf {V : Type} : Stmt V → VarId → Expr V → Prop where
  | here (x : VarId) (e : Expr V) : AssignOf (.assign x e) x e
  | seqL {s₁ s₂ : Stmt V} {x : VarId} {e : Expr V} :
      AssignOf s₁ x e → AssignOf (.seq s₁ s₂) x e
  | seqR {s₁ s₂ : Stmt V} {x : VarId} {e : Expr V} :
      AssignOf s₂ x e → AssignOf (.seq s₁ s₂) x e
  | parL {s₁ s₂ : Stmt V} {x : VarId} {e : Expr V} :
      AssignOf s₁ x e → AssignOf (.par s₁ s₂) x e
  | parR {s₁ s₂ : Stmt V} {x : VarId} {e : Expr V} :
      AssignOf s₂ x e → AssignOf (.par s₁ s₂) x e
  | detSelBody {cmds : List (Expr V × Stmt V)} {x : VarId} {e : Expr V}
      {g : Expr V} {b : Stmt V} :
      (g, b) ∈ cmds → AssignOf b x e → AssignOf (.detSel cmds) x e
  | nondetSelBody {cmds : List (Expr V × Stmt V)} {x : VarId} {e : Expr V}
      {g : Expr V} {b : Stmt V} :
      (g, b) ∈ cmds → AssignOf b x e → AssignOf (.nondetSel cmds) x e
  | loopBody {cmds : List (Expr V × Stmt V)} {x : VarId} {e : Expr V}
      {g : Expr V} {b : Stmt V} :
      (g, b) ∈ cmds → AssignOf b x e → AssignOf (.loop cmds) x e

/-- `GuardOf s g b` holds when `(g, b)` is a guarded command in a
    selection or loop within `s`. -/
inductive GuardOf {V : Type} : Stmt V → Expr V → Stmt V → Prop where
  | detSelHere {cmds : List (Expr V × Stmt V)} {g : Expr V} {b : Stmt V} :
      (g, b) ∈ cmds → GuardOf (.detSel cmds) g b
  | nondetSelHere {cmds : List (Expr V × Stmt V)} {g : Expr V} {b : Stmt V} :
      (g, b) ∈ cmds → GuardOf (.nondetSel cmds) g b
  | loopHere {cmds : List (Expr V × Stmt V)} {g : Expr V} {b : Stmt V} :
      (g, b) ∈ cmds → GuardOf (.loop cmds) g b
  | seqL {s₁ s₂ : Stmt V} {g : Expr V} {b : Stmt V} :
      GuardOf s₁ g b → GuardOf (.seq s₁ s₂) g b
  | seqR {s₁ s₂ : Stmt V} {g : Expr V} {b : Stmt V} :
      GuardOf s₂ g b → GuardOf (.seq s₁ s₂) g b
  | parL {s₁ s₂ : Stmt V} {g : Expr V} {b : Stmt V} :
      GuardOf s₁ g b → GuardOf (.par s₁ s₂) g b
  | parR {s₁ s₂ : Stmt V} {g : Expr V} {b : Stmt V} :
      GuardOf s₂ g b → GuardOf (.par s₁ s₂) g b
  | detSelNested {cmds : List (Expr V × Stmt V)} {g : Expr V} {b : Stmt V}
      {g' : Expr V} {b' : Stmt V} :
      (g', b') ∈ cmds → GuardOf b' g b → GuardOf (.detSel cmds) g b
  | nondetSelNested {cmds : List (Expr V × Stmt V)} {g : Expr V} {b : Stmt V}
      {g' : Expr V} {b' : Stmt V} :
      (g', b') ∈ cmds → GuardOf b' g b → GuardOf (.nondetSel cmds) g b
  | loopNested {cmds : List (Expr V × Stmt V)} {g : Expr V} {b : Stmt V}
      {g' : Expr V} {b' : Stmt V} :
      (g', b') ∈ cmds → GuardOf b' g b → GuardOf (.loop cmds) g b

/-! ## Non-interference -/

/-- Non-interference predicate for projection.

    A statement `s` satisfies non-interference with respect to variable
    set `vs` if:
    1. Guard expressions in selections and loops reference only variables
       in `vs` (so projection does not change guard evaluation).
    2. Expressions in send operations reference only variables in `vs`
       (so projected values are identical).
    3. Assignments outside `vs` do not feed into any expression that
       references variables in `vs` (no data flow from removed to retained).

    This is a semantic condition that ensures the projection is
    observation-preserving.  In the Martin decomposition flow, it is
    guaranteed by the clustering algorithm that groups variables and
    channels into independent sub-processes.

    (Decomposition plan, Section 4.2: Non-interference side condition.) -/
def NonInterference {V : Type} (s : Stmt V) (vs : Finset VarId) : Prop :=
  -- Guard expressions only reference variables in `vs`
  (∀ (g : Expr V) (b : Stmt V), GuardOf s g b → g.vars ⊆ vs) ∧
  -- Send expressions only reference variables in `vs`
  (∀ (c : ChanId) (e : Expr V), SendExprOf s c e → e.vars ⊆ vs) ∧
  -- Assignments outside `vs` do not affect variables in `vs`
  -- (simplified: variables assigned outside `vs` are disjoint from
  --  variables read by retained assignments and channel operations)
  (∀ (x : VarId) (e : Expr V), AssignOf s x e → x ∉ vs → Disjoint e.vars vs)

/-! ## Main projection theorem -/

/-- Projection preserves observations: for every trace of the original
    system, the projected system has a trace with the same observations
    on all channels.

    This is the correctness theorem for the projection transform in
    the Martin decomposition flow.  The non-interference side condition
    ensures that removing assignments to variables outside `vs` does not
    change guard evaluation or communicated values.

    (Decomposition plan, Section 4.2.) -/
theorem projection_correct {V : Type} [CspVal V] [Inhabited V]
    (s : Stmt V) (vs : Finset VarId) (pe : ProbeEnv)
    (hni : NonInterference s vs)
    (ext : ChanId → Prop)
    (t : List (Action V))
    (ht : (processLTS s pe).traces t) :
    ∃ t' : List (Action V),
      (processLTS (s.project vs) pe).traces t' ∧ ObsEquiv ext t t' := by
  sorry

end FulcrumCSP
