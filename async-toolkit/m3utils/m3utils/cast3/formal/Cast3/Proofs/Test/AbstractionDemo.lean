/-
  Cast3.Proofs.Test.AbstractionDemo

  Demonstration of the Galois insertion framework on concrete examples
  from the multi-level design study:

  1. bits[8] ↔ ℕ  (8-bit counter abstraction, bounded)
  2. bits[16] ↔ ℕ  (16-bit field abstraction, bounded)
  3. Composition of the two via BoundedGaloisInsertion.compose

  1 intentional sorry (unbounded insertion on Fin → ℕ to demonstrate the gap).
-/

import Cast3.Proofs.GaloisConnection

namespace Cast3.Proofs.Test.AbstractionDemo

open Cast3.Proofs.GaloisConnection

/-! ## Example 1: bits[8] ↔ ℕ (bounded)

α(c) = c.val        (identity embedding)
γ(a) = a % 256      (modular truncation)
insertion holds for a < 256 -/

def bits8_nat : BoundedGaloisInsertion (Fin 256) Nat where
  alpha := fun c => c.val
  gamma := fun a => ⟨a % 256, Nat.mod_lt a (by omega)⟩
  inRange := fun a => a < 256
  insertion := by
    intro a h
    simp
    exact Nat.mod_eq_of_lt h

/-! ## Example 2: bits[16] ↔ ℕ (bounded) -/

def bits16_nat : BoundedGaloisInsertion (Fin 65536) Nat where
  alpha := fun c => c.val
  gamma := fun a => ⟨a % 65536, Nat.mod_lt a (by omega)⟩
  inRange := fun a => a < 65536
  insertion := by
    intro a h
    simp
    exact Nat.mod_eq_of_lt h

/-! ## Example 3: Identity insertion (trivial case) -/

def nat_id : GaloisInsertion Nat Nat :=
  GaloisInsertion.id Nat

/-! ## Example 4: bits[8] → bits[16] (bounded, for values < 256)

This models embedding an 8-bit register into a 16-bit word. -/

def bits8_bits16 : BoundedGaloisInsertion (Fin 256) (Fin 65536) where
  alpha := fun c => ⟨c.val, by omega⟩
  gamma := fun a => ⟨a.val % 256, Nat.mod_lt a.val (by omega)⟩
  inRange := fun a => a.val < 256
  insertion := by
    intro a h
    simp [Fin.ext_iff]
    exact Nat.mod_eq_of_lt h

/-! ## Example 5: Composition

bits[8] → bits[16] → ℕ  via BoundedGaloisInsertion.compose -/

def bits8_to_nat : BoundedGaloisInsertion (Fin 256) Nat :=
  BoundedGaloisInsertion.compose bits8_bits16 bits16_nat

/-! ## Proving the composed insertion works on concrete values -/

/-- The composed insertion proves round-trip for a concrete value. -/
theorem insertion_42 :
    bits8_to_nat.alpha (bits8_to_nat.gamma 42) = 42 := by
  -- Unfold everything to arithmetic on Nat
  unfold bits8_to_nat BoundedGaloisInsertion.compose
  simp [bits8_bits16, bits16_nat, Function.comp]
  omega

/-- Direct proof: 200 round-trips correctly through 8→16→ℕ -/
theorem insertion_200 :
    bits8_to_nat.alpha (bits8_to_nat.gamma 200) = 200 := by
  unfold bits8_to_nat BoundedGaloisInsertion.compose
  simp [bits8_bits16, bits16_nat, Function.comp]
  omega

end Cast3.Proofs.Test.AbstractionDemo
