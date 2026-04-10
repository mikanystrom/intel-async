# Multi-Level Design Study — Critical Review

**Reviewer**: Agent D (formal/proofs)
**Date**: 2026-04-10
**Document**: `cast3/doc/multi-level-design-study.tex`
**Verdict**: Solid foundation with **5 corrections needed** before Phase 2.

---

## 1. Formal Definitions (Section 2)

### 1.1 Galois connection — CORRECT with one caveat

The definition (Def. 1) is the standard Cousot–Cousot (1977) formulation.
The adjunction property (Eq. 3) is correctly stated. Propositions for
extensiveness and reductiveness (Prop. 1) are correct consequences.

**Caveat**: The partial order on CAST-3 types is stated as "set
inclusion on value ranges" (line 95), but this only works for nat/int
ranges. For `bits[N]` and enum types, the order is claimed to be
discrete (line 98). This is fine for Galois *insertions* (which is
what all three examples actually use), but the general Galois connection
machinery requires monotonicity of α and γ w.r.t. the order on each
domain. Since the hardware types are almost always discrete (flat
lattice), monotonicity is trivially satisfied and this machinery
is overkill. The document should acknowledge that all three examples
are actually Galois insertions with trivial (identity or modular)
α on discrete posets.

**Action**: Add a remark after Prop. 1 noting that hardware types
are typically discrete, making monotonicity trivial, and that the
Galois connection formalism primarily buys *compositionality* (not
the lattice-theoretic machinery used in abstract interpretation).

### 1.2 Galois insertion — CORRECT

Definition 2 is the standard insertion condition
α(γ(a)) = a. The document correctly identifies this as the
common case for data refinement.

### 1.3 Trace lifting — CORRECT but incomplete

The element-wise lifting of α to traces (Eq. 6) is correct for
data refinement. But it only handles the *data* on channels, not
*stuttering* or *temporal* refinement. If the concrete process
takes more steps than the abstract (e.g., pipelined implementation
splits one abstract step into three), the element-wise lifting
doesn't capture this.

**Action**: Add a note that Eq. 6 assumes *lock-step* correspondence:
each concrete communication maps 1:1 to an abstract communication.
For stuttering refinement (which the pipeline decomposition proofs
already handle in `PipelineDecomposition.lean`), a richer trace
correspondence is needed. Phase 2 syntax should allow the designer
to specify whether the refinement is lock-step or stuttering.

### 1.4 Composition — CORRECT

The composition of Galois connections is standard. The claim that
α₁₂ = α₂ ∘ α₁ and γ₁₂ = γ₁ ∘ γ₂ is correct. This is a genuine
advantage over TLA+ refinement mappings.

### 1.5 Comparison with Lamport refinement

The document's comparison is accurate. One claim needs nuance:

> "TLA+ refinement mappings do not compose automatically"

This is *mostly* true but overstated. Abadi and Lamport (1991) proved
that refinement mappings *do* compose under certain conditions (when
the intermediate specification is machine-closed). The practical issue
is that TLA+ doesn't provide syntactic support for composition, whereas
Galois connections compose by construction. Recommend softening to:
"TLA+ refinement mappings compose in theory but lack syntactic support."

**Action**: Soften the compositionality claim in Section 5.2 item 3.

---

## 2. Worked Examples

### 2.1 Counter (Example A) — WELL-POSED, minor issue

**α(c) = c** (identity on {0,...,255}): Correct. The unsigned interpretation
of bits[8] is the natural embedding into ℕ.

**γ(a) = a mod 256**: Correct. This maps any natural to its 8-bit
representative.

**α(γ(a)) = a** for a ∈ {0,...,255}: Correct (a mod 256 = a when a < 256).

**α(γ(300)) = 44 ≠ 300**: Correct, demonstrating the lossy case.

**γ(α(c)) = c** for all c ∈ bits[8]: Correct (c mod 256 = c when c < 256).

**Issue**: The proof obligation says the refinement holds "for the first
256 outputs" and requires `ghost invariant n < 256`. But this is a
*precondition on the abstract spec*, not a ghost invariant on the
concrete side. The concrete counter wraps regardless — it's the
abstract counter that must be constrained. The syntax shows the
invariant on the concrete side, which is confusing.

**Action**: Clarify that the invariant constrains the abstract state
(not the concrete state). The ghost invariant should be on the
*abstraction declaration*, not on either process body. The syntax
should be:

```
abstraction CounterImpl.T -> CounterSpec.T by
  ...
  assume bounded : forall(a : nat, alpha(gamma(a)) = a -> a < 256);
```

### 2.2 Register file (Example B) — WELL-POSED

**α(c) = c** (unsigned interpretation of bits[32]): Correct.

**γ(a) = a mod 2³²**: Correct.

**α(γ(a)) = a** for a ∈ {0,...,2³²-1}: Correct.

The ghost state `true_regs` and the ghost invariant
`regs[i] = gamma(true_regs[i])` are correctly formulated. This is the
standard simulation invariant.

**One concern**: The abstract type for `Data` is `+int` (signed
unbounded), but the α function is stated as "unsigned interpretation."
If the abstract register file stores signed integers and the concrete
stores bits[32], then α should be *signed* extension (two's complement),
not unsigned identity. The document uses `c` without clarifying the
signedness convention.

**Action**: Decide whether the abstract domain is ℤ (signed) or ℕ
(unsigned) and state α accordingly. If ℤ, then
α(c) = c for c < 2³¹, α(c) = c - 2³² for c ≥ 2³¹ (sign-extend).
If ℕ, change the abstract port type from `+int` to `+nat`.

### 2.3 Packet header (Example C) — WELL-POSED, one error

**α(c)**: Bit-range extraction. Correct.

**γ(a)**: Pack fields via shift-and-or. Correct.

**α(γ(r)) = r** for fields in [0, 2¹⁶-1]: Correct — packing and
unpacking 16-bit fields are inverse.

**γ(α(c)) = c** for all c ∈ bits[48]: Correct — extracting and
repacking all 48 bits is identity.

**Error in the guarantee syntax (line 453)**:
```
gamma := (a.src << 32) | (a.dst << 16) | a.payload
```
The shift for `src` should be `<< 32`, which is correct for a 48-bit
field where src occupies bits 47:32. But the result type is `bits[48]`,
and the shift produces a value that needs 48 bits. The `|` operator
on bits[48] is fine. This is actually correct.

Wait — `a.src` is `nat` (unbounded). Shifting an unbounded nat left
by 32 produces a large integer, then OR-ing with `a.dst << 16` and
`a.payload`. The result must be truncated to bits[48] by the
assignment `gamma := ...`. This is correct because γ's return type
is bits[48], and CAST-3 truncates on assignment to bits types.

**No error after all** — the example is well-posed.

---

## 3. Syntax and Language Interaction

### 3.1 File-level declaration — GOOD

Placing `abstraction` at the file level (peer of interface/module)
is the right choice. It avoids coupling the abstraction to either side.

### 3.2 Interaction with interfaces — GOOD

The M3 principle of immutable interfaces is preserved. The abstraction
imports both interfaces without modifying them.

### 3.3 Interaction with generics — NEEDS WORK

The generic abstraction syntax (lines 554-559) is:
```
generic abstraction(W : nat)
  BitsCounter(W).T -> NatCounter.T by ...
end;
```

**Issue**: `BitsCounter(W)` is a generic *interface instantiation*, not
a module. The abstraction should relate types from instantiated
interfaces, but the syntax doesn't show the instantiation. Is
`BitsCounter(W)` an implicit instantiation? If so, how does it interact
with the existing `interface-inst` mechanism?

**Action**: Show the explicit interface instantiation in the example:
```
interface BitsCounter8 = BitsCounter(8);
abstraction BitsCounter8.T -> NatCounter.T by ...
```
Or define the generic abstraction syntax more precisely, specifying
that `BitsCounter(W)` is syntactic sugar for an implicit instantiation.

### 3.4 Interaction with extends/replace — NEEDS CLARIFICATION

The document says (line 581): "FastPipe inherits that abstraction,
provided that FastCell(8).T refines Cell(8).T under the same
abstraction map." This is the right idea but needs a precise statement
of what "same abstraction map" means when the subcell types differ.

**Action**: State the compatibility condition precisely: for a subcell
replacement to preserve the parent's abstraction, the replacement
type must have an abstraction to the same abstract type that
*commutes* with the parent's abstraction. This is the standard
substitution principle from compositional refinement.

---

## 4. Proof Obligation Catalog

### 4.1 Monotonicity (Obligation 1) — UNNECESSARY in practice

As noted in Section 1.1, all hardware types have discrete orderings.
Monotonicity of α and γ is trivially true for any function between
discrete posets. This obligation adds verification burden with zero
value.

**Action**: Drop the monotonicity obligation. State once that hardware
types have discrete orderings, making monotonicity automatic.

### 4.2 Adjunction / insertion (Obligation 2) — CORRECT

The user specifies this as a `guarantee` clause. Correct approach.

### 4.3 Initial-state compatibility (Obligation 3) — CORRECT

α(c₀) = a₀ is the right condition. This maps directly to a Lean
`theorem init_compat`.

### 4.4 Step simulation (Obligation 4) — CORRECT but too weak for CHP

The stated condition:
> ∀ c, c': δ_C(c, c') ⟹ δ_A(α(c), α(c'))

This is *forward simulation*. For deterministic systems this is
sufficient, but CHP processes can be nondeterministic (nondeterministic
selection). For nondeterministic systems, forward simulation alone
doesn't guarantee trace inclusion — you also need either:
- backward simulation, or
- the abstract process to be deterministic.

The existing Lean proofs (BufferRefinement, StageRefinement) work
because the CHP specs are deterministic. But a general framework should
handle nondeterminism.

**Action**: Add a note that forward simulation suffices when the
abstract spec is deterministic (the common hardware case). For
nondeterministic specs, mention that backward simulation or a combined
forward-backward approach may be needed. This doesn't block Phase 2
but should be documented.

### 4.5 Channel correspondence (Obligation 5) — CORRECT

v_C sent on concrete port ⟹ α(v_C) valid on abstract port. This
is the standard I/O correspondence condition.

### 4.6 What's missing

The catalog omits **liveness / deadlock freedom**. The step simulation
only guarantees safety (no bad outputs). It doesn't guarantee that the
concrete process makes progress. For CHP, a concrete process could
deadlock while the abstract spec doesn't.

**Action**: Add a note about liveness. For Phase 2, deadlock freedom
can be deferred (it's a separate property from data refinement), but
the catalog should mention it explicitly.

---

## 5. Lean Integration Assessment

### 5.1 Does the proof obligation catalog match what Lean needs?

Yes, with minor adjustments. The existing Lean refinement framework
(`Cast3.Proofs.Refinement`) already has:
- `theorem init_compat` (initial state)
- `theorem step_sim` (forward simulation)
- Parameterization over state types, input/output types

The new obligations (insertion, channel correspondence) would extend
this framework naturally. The Lean output format (Section 4.3) is
compatible with the existing proof structure.

### 5.2 What Lean infrastructure is needed for Phase 3?

1. **`def alpha` / `def gamma`**: New Lean definitions extracted from
   the α/γ procedure bodies. The extract-lean.scm tool needs a new
   extraction path for `abstraction` declarations.

2. **`theorem insertion`**: A new proof obligation type. Straightforward
   for the bit-truncation cases (decidable, `omega` can close them).

3. **`theorem step_sim`**: Already exists in the framework. The new
   piece is connecting it to the α/γ maps rather than ad-hoc simulation
   relations.

4. **Composition theorem**: A generic Lean theorem that composes two
   Galois insertions. This should be proved once in the proof library.

---

## 6. Summary of Required Changes Before Phase 2

| # | Severity | Finding | Action |
|---|----------|---------|--------|
| F1 | Medium | Monotonicity obligation is vacuous for discrete types | Drop it; add a one-line remark |
| F2 | Medium | Counter example: ghost invariant is on wrong side | Clarify: invariant constrains abstract range, not concrete state |
| F3 | Medium | Register file: signedness of α is ambiguous | Decide signed vs unsigned; adjust α definition or abstract port type |
| F4 | Low | Trace lifting is lock-step only; no stuttering | Add remark; defer stuttering to Phase 3 |
| F5 | Low | TLA+ compositionality claim is overstated | Soften: "lack syntactic support" rather than "don't compose" |

### Not blocking Phase 2 (document only)

- Forward simulation suffices for deterministic specs (add note)
- Liveness/deadlock freedom is a separate concern (add note)
- Generic abstraction syntax needs clarification (can defer to Phase 3)
- extends/replace compatibility needs precise statement (can defer)

### Phase 2 implementation checklist (for Agent A)

1. Add `abstraction` as a top-level production in the parser grammar
2. Emit `(abstraction concrete-type abstract-type (alpha ...) (gamma ...) (guarantees ...))` S-expression
3. Elaborator: resolve type references, type-check α/γ bodies
4. Interpreter: optionally apply α/γ at channel boundaries for mixed-level simulation
5. CDB-3: record the refinement edge

### Phase 3 implementation checklist (for Agent D / Lean)

1. Add `Cast3.Syntax.Abstraction` type to the Lean AST
2. Extend extract-lean.scm to emit α/γ as Lean definitions
3. Emit insertion/initial-state/step-sim as `sorry`-marked theorems
4. Prove the composition theorem generically
5. Instantiate for the counter and register-file examples
