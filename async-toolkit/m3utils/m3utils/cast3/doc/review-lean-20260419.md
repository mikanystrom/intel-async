# Lean Proofs and Transformations Review -- April 19, 2026

## Summary

- Total .lean files: 99 (excluding lakefile.lean and .lake/)
- Files with sorry: 7 (in proof/theorem code)
- Total sorry count: 7 sorry markers in proof terms + 9 sorry in Generated code (code-gen gaps)
- Axioms: 3
- lake build: PASS

## 1. Sorry Inventory

### Proof files (7 sorry markers in 4 files)

| File | Theorem/Lemma | Sorry Count | Notes |
|------|--------------|-------------|-------|
| Transformations.lean:106 | `projection_refines` (T1) | 1 | Full trace semantics needed |
| Transformations.lean:163 | `pipeline_refines` (T2) | 1 | Burch-Dill induction |
| Transformations.lean:428 | `mips_is_T2_instance` | 1 | Bridging to MipsPipelineRefinement |
| FPAddCorrectness.lean:138 | `fadd_correct` | 1 | Normal-case IEEE 754 round proof |
| FPMulCorrectness.lean:116 | `fmul_sign_xor` | 1 | Requires pack_correct generalization |
| FPMulCorrectness.lean:130 | `fmul_correct` | 1 | Normal-case IEEE 754 round proof |
| FPAddPipelineRefinement.lean:180 | `pipeline_eq_fadd` | 1 | Blocked on fadd_correct sorry |
| FPMulPipelineRefinement.lean:188 | `pipeline_eq_fmul` | 1 | Normal case structural mismatch |

Note: AbstractionDemo.lean's header comment mentions "1 intentional sorry" but the actual code has zero sorry markers -- the comment is stale.

### Generated files (9 sorry markers in 4 files -- code generation gaps)

| File | Context | Sorry Count | Notes |
|------|---------|-------------|-------|
| Execute_Step.lean | `sorry /- bit-xor -/` | 3 | XOR instruction (funct 38, 39; opcode 14) |
| Execute_Step.lean | `sorry /- && -/` and `sorry /- \|\| -/` | 5 | Compound boolean guards |
| Decode_Step.lean | `sorry /- && -/` | 1 | Compound boolean guard |
| MemStage_Step.lean | `sorry /- && -/` | 1 | Compound boolean guard |
| RegFile_Step.lean | `sorry /- && -/` | 1 | Compound boolean guard |

These are all in the MIPS pipeline Generated code. The code generator does not handle bitwise XOR (`^^^`) or compound boolean expressions (`&&`, `||`) in guard conditions. These are extraction tooling bugs, not proof gaps.

## 2. Transformation Catalog (T1-T6)

All six transformations are defined in `Cast3/Proofs/Transformations.lean`.

| ID | Name | Preconditions | Status |
|----|------|--------------|--------|
| T1 | Projection (DDD) | `ProjectionPrecondition`: accessed, exclusive, serializable | **SORRY** -- `projection_refines` is sorry'd. Preconditions use `True` placeholders for exclusive and serializable. |
| T2 | Straight Pipelining | `PipelinePrecondition`: cuts in bounds, sorted | **SORRY** -- `pipeline_refines` is sorry'd. The Burch-Dill flush-based induction is stated but not proved here (proved separately in MipsPipelineRefinement). |
| T3 | Slack Introduction | `SlackPrecondition`: maximal nondeterminism | **PROVED** -- `slack_refines` trivially reduces to the hypothesis. The real proof is in SlackElasticity.lean (fully proved). |
| T4a | Independent Parallelism | `IndependentPrecondition`: commutativity | **PROVED** -- `independent_parallel_refines` follows directly from commutativity. |
| T4b | Dynamic Conflict Resolution | `DynamicResolution` structure | **Defined** -- no proof obligation stated (structure only). |
| T4c | More Tokens in Loop | Commuting diagram hypothesis | **PROVED** -- `more_tokens_refines` proved by induction on n with `Function.iterate_succ'`. Clean proof. |
| T4d | Speculative Execution | `SpeculationModel` structure | **Defined** -- model only (commit/rollback correctness baked into structure fields). |
| T4e | Arbitration | `ArbitrationModel` structure | **Defined** -- model only with `True` placeholders. |
| T5 | Representation Transform | `ReprPrecondition`: Galois insertion | **PROVED** -- `repr_refines` and `repr_compose` both fully proved. |
| T6 | Function Server | `ServerPrecondition`: purity | **PROVED** -- `server_refines` is trivially `rfl` (idealized model). |

### MIPS Instance Section

- `mips_is_T2_instance`: **SORRY** -- bridges to MipsPipelineRefinement but imem threading mismatch.
- `mips_regfile_is_T1_instance`: Placeholder (`True`).
- `mips_datamem_is_T1_instance`: Placeholder (`True`).
- `mips_decomposition_refines`: Placeholder (`True`).

### Assessment

The transformation catalog is well-structured. T3, T4a, T4c, T5, T6 are proved. T1 and T2 are the hardest (they require a full CHP process model with trace semantics) and are appropriately marked as sorry. The MIPS instance section needs work to connect the catalog to the existing MipsPipelineRefinement proof.

## 3. Pipeline Refinement

### PipelineRefinement.lean -- COMPLETE (0 sorry)

This proves a two-stage adder pipeline refines a single-stage spec:
- `spec_semantics`, `stage0_semantics`, `stage1_semantics`: AST interpretation
- `pipeline_add_identity`: algebraic identity (x+1)+0 = x+1
- `forward_simulation`: the main theorem

Clean proof chain from AST through interpretation to algebraic equality. No sorry.

### PipelineDecomposition.lean -- COMPLETE (0 sorry)

Compositional proof for a two-stage Pipeline design using generated models:
- 10 structural verification theorems (all `rfl`)
- Per-subcell refinement via `subcellRefines_refl`
- System-level theorem `pipeline_rtl_refines_chp` via `compositional_refinement`

This is the cleanest example of the compositional proof methodology. Zero sorry, imports only Generated/ and Compositional.lean.

### Assessment

The proof chain is complete for the simple Pipeline case. The only gap is that `subcellRefines` is reflexive here (both CHP and RTL use `stageSpec`), which makes the proof trivially true. A stronger proof would define distinct CHP and RTL `SubcellSpec`s and prove them equal via the StageRefinement FSM proof.

## 4. Galois Connection Infrastructure

### GaloisConnection.lean -- COMPLETE (0 sorry)

Well-structured with:
- `GaloisInsertion`: unbounded (full round-trip)
- `BoundedGaloisInsertion`: with `inRange` predicate (essential for hardware)
- `compose` for both variants: fully proved
- `traceRefines`: trace-level lifting
- Identity insertion

### Usage

- Used in Transformations.lean T5 (`repr_refines`, `repr_compose`)
- Used in AbstractionDemo.lean (concrete examples: bits[8], bits[16], composition)
- Used implicitly by MipsPipelineRefinement (flush/gamma pattern)

### Assessment

The infrastructure is correct and well-designed. The bounded variant with `inRange` is the right abstraction for hardware (truncating types). Composition is properly proved. The `traceRefines` definition is present but not yet used in any concrete proof -- it would be the natural bridge to the trace-based proofs in SlackElasticity.

## 5. Axioms Review

| # | File | Axiom | Assessment |
|---|------|-------|------------|
| 1 | NetworkSemantics.lean:278 | `channel_independence` | **Justified** -- Mazurkiewicz independence for CHP networks. Properly documented. Formalizing this would require full CHP interleaving semantics -- significant work outside the project's scope. Sound because CHP processes share no mutable state. |
| 2 | SlackElasticityReal.lean:94 | `channel_independence` | **Justified** -- Same property, simpler model (different Network type). Duplicate of the above for a simpler formalization. |
| 3 | CDCFifoCorrectness.lean:63 | `metastability_resolves` | **Justified** -- Standard 2-flop synchronizer assumption. Cannot be proved from digital logic; depends on analog MTBF analysis. Standard in all CDC designs. However, the axiom body is `True` (trivially satisfied), which means it provides no actual constraint. This should probably be strengthened. |

### Assessment

All three axioms are legitimate modeling assumptions, not proof gaps disguised as axioms. They are properly declared with `axiom` rather than `sorry`, and each has clear documentation explaining why it cannot be proved within the formalization.

The `metastability_resolves` axiom is suspiciously weak -- its conclusion is just `True`, meaning it can never be used to derive anything useful. It should probably state that the synchronized value equals the source value, not just `True`.

## 6. Build Status

```
lake build: PASS (Build completed successfully)
```

All 99 .lean files compile without errors. The sorry markers produce warnings but do not prevent compilation.

## 7. File-by-File Notes

### Core Infrastructure

| File | Sorry | Key Observations |
|------|-------|-----------------|
| Basic.lean | 0 | Clean. 5 type abbreviations + Direction + EncodingStrategy. |
| Syntax.lean | 0 | Comprehensive AST with 6 mutually recursive blocks. Covers full CAST-3 language including M3-style extensions. Well-organized. |
| RTL.lean | 0 | RTL module model. Uses `Nat` for bit vectors (noted as simplification). ElasticPort, HierarchicalModule for compositions. |

### Proofs (detailed)

| File | Sorry | Assessment |
|------|-------|-----------|
| Refinement.lean | 0 | Clean generic framework. SimRelation + RTLModel + CHPModel + `refines` definition. |
| ElasticBuffer.lean | 0 | **Excellent.** 21 theorems covering FSM transitions, trace semantics, data integrity, count invariants. Foundation for many other proofs. |
| BufferRefinement.lean | 0 | **Excellent.** Full forward simulation proof. 4-case exhaustive split (Empty/Full x L_valid/R_ready). |
| StageRefinement.lean | 0 | **Excellent.** Parametric over K. Proves for ALL constants, not just one. Same clean structure as BufferRefinement. |
| CounterRefinement.lean | 0 | **Excellent.** `counter_correct`: k-th output = k % 100. Full induction with wraparound. Concrete examples via native_decide. |
| GCDRefinement.lean | 0 | **Excellent.** Full termination proof via well-founded induction on a+b. Uses Nat.gcd auxiliary lemmas. |
| SlackElasticity.lean | 0 | **Key theorem.** `fsm_trace_identity` proves elastic buffer implements identity on value sequences. `slack_elasticity` is the main result. |
| SlackElasticityReal.lean | 0 | General case via channel_independence axiom. Honestly documented. |
| NetworkSemantics.lean | 0 | CHP interleaving model. Good infrastructure but properties 2-5 in the two-process section are somewhat skeletal. channel_independence axiom. |
| BufferInsertion.lean | 0 | Restricted two-process slack-elasticity. `buffer_sends_input_values` is the key lemma. |
| Compositional.lean | 0 | **Key theorem.** `compositional_refinement` proved by funext + driver lookup. Clean and general. |
| PipelineRefinement.lean | 0 | AST-level proof. Clean interpretation + algebraic identity. |
| PipelineDecomposition.lean | 0 | Full compositional proof using generated models. |
| GaloisConnection.lean | 0 | Well-structured Galois insertion framework with composition. |
| Transformations.lean | 3 | T1, T2 sorry'd. MIPS instance mostly placeholder. See section 2. |
| BrentKungSpec.lean | 0 | GP associativity proved. Concrete tests. Good spec for parallel prefix adder. |
| FPAddCorrectness.lean | 1 | Special cases proved (NaN, Inf, zero). Normal case sorry (main theorem). |
| FPMulCorrectness.lean | 2 | Special cases proved (7 lemmas). Normal case + sign correctness sorry'd. |
| FPAddPipelineRefinement.lean | 1 | Burch-Dill framework proved (0 sorry). 9 special cases proved. Universal theorem sorry'd (blocked on fadd_correct). |
| FPMulPipelineRefinement.lean | 1 | Same pattern as FPAdd. 8 special cases proved. Universal theorem sorry'd. |
| FPConvertSpec.lean | 0 | Half-to-single conversion spec. Parameterized properties. |
| SHA256Spec.lean | 0 | SHA-256 spec (not fully audited in this review). |
| SHA256Refinement.lean | 0 | RTL vs spec proof for SHA-256 compress (not fully audited). |
| MipsPipelineRefinement.lean | 0 | **Excellent.** `step_simulation` proved by `simp` because both sides share code. `flush_iterN_pipeStep` for N-step refinement. |
| CDCFifoCorrectness.lean | 0 | Properties are mostly `True` placeholders. Only gray code functions are real. Needs significant work. |
| Test/AbstractionDemo.lean | 0 | Concrete Galois insertion examples. Stale comment claims 1 sorry. |

### Generated files

28 Generated .lean files total. Most are clean. 4 have sorry markers from code generation tooling gaps (XOR operation and compound boolean guards in MIPS Execute/Decode/MemStage/RegFile).

## Recommendations

### Priority 1 (High value, moderate effort)

1. **Fix Generated code-gen sorry markers.** The 9 sorry markers in Generated files are tooling bugs:
   - Add XOR (`^^^`) support to the Lean extractor
   - Add compound boolean guard (`&&`, `||`) support
   - These block the MIPS pipeline from being fully verified at the Generated level

2. **Close FPAdd/FPMul normal-case sorry.** The `fadd_correct` and `fmul_correct` theorems are the single highest-value sorry closures. All special cases are proved; the normal case requires proving the alignment-add-normalize-round-pack pipeline preserves the mathematical value. This is substantial but well-scoped.

### Priority 2 (Structural improvements)

3. **Strengthen CDCFifoCorrectness.** Properties 2-5 are `True` placeholders. The `metastability_resolves` axiom has a `True` conclusion. This file provides no actual assurance. Either fill in real properties or remove it.

4. **Connect Transformations.lean to existing proofs.** The MIPS instance section has 3 placeholder theorems and 1 sorry. `mips_is_T2_instance` should be provable by bridging to `step_simulation` in MipsPipelineRefinement. The imem threading mismatch is a type-signature issue, not a mathematical gap.

5. **Fix stale AbstractionDemo comment.** The header says "1 intentional sorry" but the code has zero sorry.

### Priority 3 (Longer term)

6. **Prove T1 (projection_refines) and T2 (pipeline_refines).** These are the hardest sorry markers. They require formalizing CHP process trace semantics beyond what NetworkSemantics currently provides. Consider proving T2 via the existing `more_tokens_refines` pattern (which IS proved).

7. **Strengthen PipelineDecomposition.** The proof works because CHP and RTL SubcellSpecs are definitionally equal (`stageSpec`). A more convincing proof would define distinct CHP and RTL specs and prove them equal via StageRefinement.

8. **Use `BitVec n` instead of `Nat` for RTL.** RTL.lean notes this simplification. Using `BitVec` would catch overflow bugs and make proofs more realistic.

### Summary Statistics

| Category | Count |
|----------|-------|
| Proof files with 0 sorry | 19 / 23 |
| Proof files with sorry | 4 / 23 |
| Total sorry in proofs | 8 |
| Generated files with sorry | 4 / 28 |
| Total sorry in generated | 9 |
| Axioms | 3 (all justified) |
| Fully proved key theorems | buffer_rtl_refines_chp, stage_rtl_refines_chp, counter_correct, gcd_correct, slack_elasticity, compositional_refinement, forward_simulation (pipeline), step_simulation (MIPS), gpComp_assoc |
