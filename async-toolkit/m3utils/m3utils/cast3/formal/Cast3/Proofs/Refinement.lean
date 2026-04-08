/-
  Cast3.Proofs.Refinement

  Framework for proving that a synthesized RTL module refines its
  CHP specification.

  The approach uses simulation relations: an RTL FSM refines a CHP
  process if there exists a relation R between RTL states and CHP
  "program points" such that:

  1. Initial states are related.
  2. Every RTL transition preserves R (forward simulation).
  3. Related states produce the same observable I/O.

  We parameterize over:
  - An RTL state type (the FSM state + registers)
  - An input type (handshake signals from the environment)
  - An output type (handshake signals to the environment)
  - The CHP "program point" (which statement we're about to execute)

  This framework is generic; Buffer and Stage instantiate it.
-/
import Cast3.Syntax
import Cast3.RTL

namespace Cast3.Proofs.Refinement

open Cast3

/-! ## CHP program points

A sequential CHP process `*[ s1; s2; ...; sn ]` has n program
points, one before each statement.  For the purpose of refinement,
we model program points as an inductive type per process.  The
program point determines which communication the process is waiting
to perform next.
-/

/-- A CHP observable event — same as ElasticBuffer.Event -/
inductive CEvent where
  | Recv (port : String) (val : Nat)
  | Send (port : String) (val : Nat)
  | Tau    -- internal (no I/O)
  deriving Repr, DecidableEq

instance : BEq CEvent := ⟨fun a b => decide (a = b)⟩

@[simp] theorem CEvent.beq_eq_decide (a b : CEvent) :
    (a == b) = decide (a = b) := rfl

@[simp] theorem CEvent.beq_self_true (e : CEvent) :
    (e == e) = true := by simp [CEvent.beq_eq_decide]

/-! ## Generic refinement definition

We define refinement for a Mealy-style FSM:
- `S` : RTL state type
- `I` : input signal type
- `O` : output signal type
- `P` : CHP program-point type
-/

/-- A simulation relation between RTL states and CHP program points,
    with the data that the CHP process "knows" at that point. -/
structure SimRelation (S : Type) (P : Type) where
  rel : S → P → Prop

/-- The observable output of an RTL cycle -/
structure CycleResult (S : Type) where
  nextState : S
  event : Option CEvent
  deriving Repr

/-- An RTL FSM model packages the transition and output functions -/
structure RTLModel (S : Type) (I : Type) where
  init     : S
  step     : S → I → CycleResult S

/-- A CHP model packages the sequential behavior -/
structure CHPModel (P : Type) (I : Type) where
  init     : P
  step     : P → I → CycleResult P

/-- An RTL model refines a CHP model under simulation relation R:
    1. Initial states are related
    2. For every related pair (s, p) and every input i,
       the RTL step and CHP step produce related successors
       with matching observable events -/
def refines [BEq (Option CEvent)] (S P I : Type)
    (rtl : RTLModel S I) (chp : CHPModel P I)
    (R : SimRelation S P) : Prop :=
  -- 1. Initial states are related
  R.rel rtl.init chp.init ∧
  -- 2. Forward simulation: transitions preserve R and events match
  ∀ (s : S) (p : P) (i : I),
    R.rel s p →
    let sr := rtl.step s i
    let sc := chp.step p i
    R.rel sr.nextState sc.nextState ∧
    sr.event == sc.event

end Cast3.Proofs.Refinement
