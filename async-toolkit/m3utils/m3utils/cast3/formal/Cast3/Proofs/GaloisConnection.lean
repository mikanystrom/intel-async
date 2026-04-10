/-
  Cast3.Proofs.GaloisConnection

  Galois insertions for CAST-3 multi-level data refinement.

  A Galois insertion (α, γ) between types C and A satisfies:
    α (γ a) = a   for all a ∈ A     (insertion / round-trip)

  This is the common case in hardware refinement: the concrete type
  (e.g. bits[8]) embeds losslessly into the abstract type (e.g. ℕ)
  for values within the concrete range.

  We also prove that Galois insertions compose: if (α₁, γ₁) is an
  insertion C₁ → A₁ and (α₂, γ₂) is an insertion C₂ → A₂ with
  A₁ = C₂, then (α₂ ∘ α₁, γ₁ ∘ γ₂) is an insertion C₁ → A₂.
-/

namespace Cast3.Proofs.GaloisConnection

/-! ## Galois insertion -/

/-- A Galois insertion between concrete type C and abstract type A.

    The insertion property says: abstracting a concretization recovers
    the original abstract value.  For hardware, this means that going
    from abstract to concrete (gamma) and back (alpha) is lossless. -/
structure GaloisInsertion (C : Type) (A : Type) where
  /-- Abstraction: map concrete to abstract -/
  alpha : C → A
  /-- Concretization: map abstract to concrete -/
  gamma : A → C
  /-- The insertion (round-trip) property: α(γ(a)) = a -/
  insertion : ∀ (a : A), alpha (gamma a) = a

/-! ## Bounded insertion

For truncating types (bits[N] ↔ ℕ), the insertion only holds for
values within the concrete range.  We capture this with a predicate. -/

/-- A bounded Galois insertion: the round-trip property holds for
    abstract values satisfying a predicate `inRange`. -/
structure BoundedGaloisInsertion (C : Type) (A : Type) where
  alpha : C → A
  gamma : A → C
  inRange : A → Prop
  insertion : ∀ (a : A), inRange a → alpha (gamma a) = a

/-! ## Composition -/

/-- Composing two Galois insertions yields a Galois insertion.

    Given (α₁, γ₁) : C₁ → M and (α₂, γ₂) : M → A₂,
    the composite (α₂ ∘ α₁, γ₁ ∘ γ₂) is a Galois insertion C₁ → A₂. -/
def GaloisInsertion.compose
    {C M A : Type}
    (gi1 : GaloisInsertion C M)
    (gi2 : GaloisInsertion M A) :
    GaloisInsertion C A where
  alpha := gi2.alpha ∘ gi1.alpha
  gamma := gi1.gamma ∘ gi2.gamma
  insertion := by
    intro a
    simp [Function.comp]
    rw [gi1.insertion (gi2.gamma a)]
    exact gi2.insertion a

/-- Composing two bounded Galois insertions. The range predicate
    of the composite requires both predicates to hold at the
    appropriate levels. -/
def BoundedGaloisInsertion.compose
    {C M A : Type}
    (gi1 : BoundedGaloisInsertion C M)
    (gi2 : BoundedGaloisInsertion M A) :
    BoundedGaloisInsertion C A where
  alpha := gi2.alpha ∘ gi1.alpha
  gamma := gi1.gamma ∘ gi2.gamma
  inRange := fun a => gi2.inRange a ∧ gi1.inRange (gi2.gamma a)
  insertion := by
    intro a ⟨h2, h1⟩
    simp [Function.comp]
    rw [gi1.insertion (gi2.gamma a) h1]
    exact gi2.insertion a h2

/-! ## Trace lifting

Element-wise lifting of a Galois insertion to sequences (traces). -/

/-- Lift α to traces: map each element of a list. -/
def liftAlpha {C A : Type} (α : C → A) (trace : List C) : List A :=
  trace.map α

/-- Trace refinement: every concrete trace, lifted through α,
    is in the set of abstract traces. -/
def traceRefines {C A : Type}
    (α : C → A)
    (concreteTraces : List C → Prop)
    (abstractTraces : List A → Prop) : Prop :=
  ∀ t, concreteTraces t → abstractTraces (liftAlpha α t)

/-- The identity Galois insertion: α = γ = id. -/
def GaloisInsertion.id (T : Type) : GaloisInsertion T T where
  alpha := _root_.id
  gamma := _root_.id
  insertion := by intro a; rfl

end Cast3.Proofs.GaloisConnection
