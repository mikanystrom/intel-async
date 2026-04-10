# Multi-Level Representation and Refinement — Design Plan

**Date**: 2026-04-10
**Priority**: HIGH — central to the project
**Status**: Design study, no implementation yet

## What problem we are solving

CAST-3/CHP-3 must support describing the same conceptual hardware
system at multiple levels of abstraction simultaneously, and
formally relating those levels through verified refinement steps.

This is the heart of the project's value proposition: write the
spec at a high level, refine it through provably-correct steps to
RTL, and have a continuous chain of trust from spec to silicon.

## What we have today

- **Types**: nat, int, bits, sbits, records, arrays, etc.  All
  concrete first-class types.  No subtyping confusion (per OPEN-1
  resolution).
- **Process types**: opaque type `T <: process(...)` revealed in
  the module.  M3-style.
- **Generic instantiation**: parametric polymorphism over
  interfaces and values.
- **Refinement claims**: extends/replace mechanism, recorded in
  CDB-3 with trust levels.

What is missing: a way to express that **the same channel exists
at multiple abstraction levels** with explicit conversion maps,
and to compose processes that operate at different levels.

## The insight

Subtyping (Liskov-style) is the wrong tool.  The relationship
between an abstract `int` channel and a concrete `bits[32]`
channel is not "X is a kind of Y."  It is a **representation
mapping**: a Galois connection consisting of an abstraction
function (concrete to abstract) and a concretization function
(abstract to concrete).

Ghost-ness is relative.  When we run the concrete level,
the abstract values are ghosts.  When we prove at the abstract
level, the concrete values do not yet exist.

A system can be at mixed levels.  Two processes connected by a
channel can be at different abstraction levels, with the
representation map applied at the boundary.

## Design questions

### Q1. How is a representation declared?

Tentative:
```
abstraction concrete_pc -> abstract_pc by
  alpha(c : -bits[32]) : int = ...;
  gamma(a : -int) : bits[32] = ...;
end;
```

Where does the declaration live?  In an interface that imports
both types?  As a separate file?  As part of CDB-3 metadata?

### Q2. What proof obligation does it carry?

A Galois connection requires that alpha and gamma form an
adjunction.  Specifically:
```
forall c : concrete, gamma(alpha(c)) >= c       (* extensiveness *)
forall a : abstract, alpha(gamma(a)) <= a       (* reductiveness *)
```

For our purposes (where the abstract type is usually a strict
generalisation), often:
```
alpha(gamma(a)) = a            (* gamma is right-inverse of alpha *)
```

The proof obligation is to discharge these.  For simple cases
like sign-extension, the proofs are trivial.  For lossy
abstractions, they are non-trivial.

### Q3. How does a channel know its level?

Options:
- **Static**: each channel is declared at one level only.  The
  level is part of the type.  `channel(concrete_pc)` and
  `channel(abstract_pc)` are different types.
- **Polymorphic**: a single channel can be viewed at any level
  in the abstraction chain.  The level is selected by context.

The static option is simpler.  The polymorphic option is more
expressive but requires a level inference system.

Recommendation: start with static.  Each channel is at one
level.  If you need a system at a different level, you write
it at that level.  Composition of levels happens at the
process/instance boundary, not at the channel.

### Q4. How does process composition handle level boundaries?

If process P sends `concrete_pc` and process Q expects
`abstract_pc`, they cannot connect directly.  Options:
- **Explicit converter process**: write a process that reads
  concrete and sends abstract via gamma.  Verbose but clear.
- **Implicit conversion**: the elaborator inserts the gamma/alpha
  call automatically when connecting channels of related types.
  Concise but magical.

Recommendation: explicit converter for now.  An optimisation
pass can elide them or insert them automatically later.

### Q5. How does the interpreter handle multiple levels?

The interpreter runs at one level at a time.  When it encounters
a process at a higher level than the rest, it must use the
abstract semantics for that process and the maps at the
boundaries.

For now, the interpreter runs everything at the lowest concrete
level.  The abstract semantics are for proof, not simulation.

### Q6. How does the proof system reference the level?

Lean proofs work with mechanical extractions of CHP and RTL.
The abstraction map is a function in Lean.  The proof obligations
are propositions about the function.

The Lean side already supports this in principle (functions and
proofs about functions).  What is missing is the connection from
CAST-3 to Lean: the elaborator needs to emit the abstraction
function and the proof obligation.

### Q7. How does CDB-3 record the chain?

Each refinement step is a typed edge in CDB-3:
```
{
  "from": "MipsAbstract.T",
  "to": "MipsConcrete.T",
  "via": "abstraction MipsAbstract -> MipsConcrete",
  "trust": "verified",
  "proof": "Cast3.Proofs.MipsAbstraction"
}
```

The chain is queryable: "what concrete implementations exist for
this abstract spec?", "what proofs verify this refinement step?".

### Q8. Multiple-step chains

If A refines B refines C, you should be able to:
- Reason about A directly
- Reason about C directly
- Reason about A vs C by composing the maps
- Replace any concrete with any of its abstractions in proof
  contexts

The composition of Galois connections is itself a Galois
connection.  The system should compose them automatically.

## Phased implementation plan

### Phase 0: Design write-up (1 week)

- Write a complete design document
- Worked examples: bits[32] PC vs int PC; array of bits[8]
  memory vs ghost mathematical state
- Decide on syntax
- Identify the proof obligations
- Get human approval

### Phase 1: Syntax in parser (1 week)

- Add `abstraction` keyword and grammar production
- Parse `abstraction X -> Y by ... end`
- Emit S-expression

### Phase 2: Elaborator support (2 weeks)

- Validate abstraction declarations
- Type-check the alpha and gamma procedures
- Build a representation registry
- Emit metadata for CDB-3 and Lean

### Phase 3: Proof obligations in Lean (1 week)

- Emit Galois-connection lemmas as Lean theorems
- Discharge them where possible
- Mark as `axiom` where deferred

### Phase 4: Interpreter awareness (1 week)

- Allow the interpreter to run at a specified level
- Apply the abstraction/concretization at boundaries
- Trace output shows which level each value is at

### Phase 5: Compositional proof framework (2 weeks)

- Lean lemmas for composition of refinement steps
- Compositional Lean tactics for multi-level systems
- Apply to a real example: the MiniMIPS pipeline at three
  levels (sequential spec, dehandshaked RTL, gate-level)

### Phase 6: Real-design demonstration (2 weeks)

- Pick one design (probably the sequential MiniMIPS)
- Express it at three abstraction levels
- Prove the refinement chain
- Run all three levels through the interpreter
- Run the concrete level through synthesis to RTL
- Demonstrate the trust chain end-to-end

**Total estimated effort: 10 weeks**

## Why this is the priority

Without multi-level representation, the project produces
single-level artifacts: a CHP description and a separate Lean
proof, with no formal connection between abstract specs and
concrete implementations.  That is the same as conventional
verification — useful but not differentiated.

With multi-level representation, the project produces a
**continuous trust chain**: write the spec at any level, refine
through verified steps, run at any level, prove at any level.
This is the project's unique value proposition.

Every other priority depends on this.  The cspc port, the
synthesis pipeline, the MiniMIPS milestone — all of them are
more compelling if they sit inside a multi-level framework.

## Open questions for the human

1. Is the term "abstraction" right, or should it be
   "representation," "refinement," or something else?
2. Do we need full Galois connections, or is a simpler
   bisimulation/refinement relation enough?
3. Should the maps be procedures (executable) or formulas
   (declarative)?  Or both?
4. Should level boundaries be explicit converter processes,
   or should the elaborator insert them?
5. How does this interact with elastic channels and the
   handshake protocol?  Are valid/ready signals at a different
   level than the data they carry?

## Next step

Get human approval on the design direction, then start Phase 0
with a focused write-up and worked examples.
