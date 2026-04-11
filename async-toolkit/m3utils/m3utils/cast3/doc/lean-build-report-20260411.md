# Lean Library Build Report — 2026-04-11

**Commit**: `158fc415c`
**Branch**: `cast3-agent-c`
**Lean**: 4.16.0 (arm64-apple-darwin23.6.0, commit 128a1e6b0a82)
**Lake**: 5.0.0-128a1e6
**Toolchain file**: `cast3/formal/lean-toolchain` → `leanprover/lean4:v4.16.0`

---

## Top-Level Result

```
lake build Cast3 Cast3Examples Cast3RTLExamples Cast3Generated Cast3Proofs
```

**78 of 82 modules built. 4 failed. Build time: 3s.**

---

## Failures

### 1. `Cast3.Generated.SHA256Top_Wiring` — FAIL

**Error**: `SHA256Top_Wiring.lean:14:11: failed to synthesize Repr TypeExpr`

**Cause**: The `ChannelDecl` structure has `ty : TypeExpr` with
`deriving Repr`. But `TypeExpr` (defined in `Cast3.Syntax` as
part of a mutual inductive with `Expr`) does not derive `Repr`.
Lean cannot auto-derive `Repr` for mutual inductives. The
`deriving Repr, BEq, Inhabited` at Syntax.lean:18 applies to
`SourceLoc`, not to `Expr`/`TypeExpr`.

**Fix**: Add a manual `instance : Repr TypeExpr` after the
mutual block in Syntax.lean, or remove `deriving Repr` from
`ChannelDecl` in SHA256Top_Wiring.lean (since `Repr` is only
needed for `#eval` debugging, not proofs).

### 2. `Cast3.RTL.Buffer` — FAIL

**Error**: `Buffer.lean:15:4: invalid {...} notation, expected type is not known`

**Cause**: Anonymous structure syntax `{ name := "L", ... }` in a
list literal. With `autoImplicit = false`, Lean cannot infer the
expected type of the anonymous constructor. The ports list uses
bare `{ ... }` instead of explicit `PortDecl.mk ...` or
`(⟨...⟩ : PortDecl)`.

**Fix**: Change the extraction template (`extract-sv-lean.scm`)
to emit explicit constructor names: `PortDecl.mk "L" .input 8`
instead of `{ name := "L", dir := PortDir.input, dataWidth := 8 }`.
Alternatively, add type annotations: `(⟨"L", .input, 8⟩ : PortDecl)`.

### 3. `Cast3.RTL.Stage` — FAIL

Same cause as Buffer. `Stage.lean:15:4: invalid {...} notation`.

### 4. `Cast3.Generated.Gcd_RTL` — FAIL

Same cause as Buffer. `Gcd_RTL.lean:16:4` and `:22:4: invalid {...} notation`.

---

## Proof Modules (`Cast3/Proofs/`)

| Module | Lines | Build | Sorry | Axiom | Notes |
|--------|-------|-------|-------|-------|-------|
| ElasticBuffer | 378 | PASS | 0 | 0 | 22 theorems, FSM model |
| PipelineRefinement | 157 | PASS | 0 | 0 | 7 theorems |
| SlackElasticity | 240 | PASS | 0 | 0 | Abstract theorem |
| BufferInsertion | 198 | PASS | 0 | 0 | Buffer insertion lemma |
| Refinement | 102 | PASS | 0 | 0 | Generic framework |
| BufferRefinement | 202 | PASS | 0 | 0 | 8 theorems, RTL-CHP |
| StageRefinement | 177 | PASS | 0 | 0 | Parametric in K |
| GaloisConnection | 106 | PASS | 0 | 0 | Abstraction lattices |
| CounterRefinement | 145 | PASS | 0 | 0 | Counter proof |
| GCDRefinement | 130 | PASS | 0 | 0 | GCD proof |
| SHA256Spec | 148 | PASS | 0 | 0 | SHA-256 spec |
| SHA256Refinement | 183 | PASS | 0 | 0 | SHA-256 refinement |
| NetworkSemantics | 289 | PASS | 2 | 1 | Channel network model |
| SlackElasticityReal | 144 | PASS | 5 | 1 | Concrete FSM instance |
| Compositional | 249 | PASS | 1 | 0 | Compositional refinement |
| PipelineDecomposition | 224 | PASS | 1 | 0 | Pipeline stage refinement |
| BrentKungSpec | 244 | PASS | 1 | 0 | Brent-Kung adder |
| FPConvertSpec | 402 | PASS | 1 | 0 | FP converter spec |
| MipsPipelineRefinement | 287 | WARN | 8 | 0 | Burch-Dill flushing (7 sorry warnings) |
| Test/AbstractionDemo | 88 | PASS | 1 | 0 | Counter abstraction demo |

**12 modules sorry-free. 8 modules contain sorry.**

### Sorry distribution

| Module | Sorry count | Topic |
|--------|------------|-------|
| MipsPipelineRefinement | 8 | MIPS pipeline flushing proof |
| SlackElasticityReal | 5 | Concrete FSM slack proof |
| NetworkSemantics | 2 | Network composition lemmas |
| Compositional | 1 | Compositional refinement |
| PipelineDecomposition | 1 | Pipeline decomposition |
| BrentKungSpec | 1 | Brent-Kung adder property |
| FPConvertSpec | 1 | FP converter rounding |
| Test/AbstractionDemo | 1 | Counter demo exercise |

---

## Generated Files (`Cast3/Generated/`)

| Module | Lines | Build | Sorry | Notes |
|--------|-------|-------|-------|-------|
| Counter_CHP | 17 | PASS | 0 | |
| Counter_RTL | 27 | PASS | 0 | |
| Pipeline_s0_CHP | 18 | PASS | 0 | |
| Pipeline_s0_RTL | 16 | PASS | 0 | |
| Pipeline_s1_CHP | 18 | PASS | 0 | |
| Pipeline_s1_RTL | 16 | PASS | 0 | |
| Pipeline_Wiring | 44 | PASS | 0 | |
| Pipeline_Hierarchy | 20 | PASS | 0 | |
| Gcd_CHP | 16 | PASS | 0 | |
| Gcd_RTL | 31 | **FAIL** | 0 | `{...}` notation (same as RTL/) |
| gcd_abs | 16 | PASS | 0 | |
| SHA256Top_SHA256Compress_CHP | 18 | PASS | 0 | |
| SHA256Top_Wiring | 47 | **FAIL** | 0 | Missing `Repr TypeExpr` |
| ConcreteCount_to_AbstractCount | 25 | PASS | 0 | |

**12 of 14 generated files build. 2 fail.**

---

## RTL Models (`Cast3/RTL/`)

| Module | Lines | Build | Notes |
|--------|-------|-------|-------|
| Counter | 27 | PASS | |
| GCD | 35 | PASS | |
| Buffer | 28 | **FAIL** | `{...}` notation |
| Stage | 28 | **FAIL** | `{...}` notation |

**2 of 4 RTL models build. 2 fail.**

---

## Examples (`Cast3/Examples/`)

All 35 example files build clean. No sorry, no warnings.

---

## Summary Counts

| Metric | Value |
|--------|-------|
| Total Lean files | 78 |
| Total lines | 5,783 |
| Build: pass | 78 |
| Build: fail | 4 |
| Total sorry markers | 20 |
| Total axiom declarations | 2 |
| Sorry-free proof modules | 12 / 20 |

## Drift / Dangling References

No drift in proof modules — all 20 build clean (sorry is
intentional, not a build failure). The 4 build failures are
in generated/RTL files and stem from two root causes:

1. **Missing `Repr` instance for `TypeExpr`** (1 file). The
   mutual inductive in Syntax.lean needs a manual `Repr`
   instance.

2. **Anonymous `{...}` notation with `autoImplicit = false`**
   (3 files). The extraction template emits anonymous structure
   syntax that Lean cannot type-check without `autoImplicit`.

Both are extraction-template issues, not framework drift.

## Recommended Fixes

| Priority | Fix | Effort | Files affected |
|----------|-----|--------|----------------|
| 1 | Change `extract-sv-lean.scm` to emit explicit constructors instead of `{...}` | 10 min | 3 (Buffer, Stage, Gcd_RTL) |
| 2 | Add `instance : Repr TypeExpr` to Syntax.lean (or remove `deriving Repr` from SHA256Top_Wiring) | 5 min | 1 (SHA256Top_Wiring) |
| 3 | Discharge MipsPipelineRefinement sorry (8) | Days | Requires Burch-Dill flushing proof |
| 4 | Discharge SlackElasticityReal sorry (5) | Hours | Concrete FSM stepping |
| 5 | Discharge NetworkSemantics sorry (2) | Hours | Composition lemmas |

---

## Fix Application (2026-04-11)

All 4 build failures fixed. `lake build` now reports **82/82
modules built, build completed successfully** (5s).

### Changes Made

**1. `Cast3/Generated/SHA256Top_Wiring.lean:14`**

Removed `deriving Repr` from `ChannelDecl` structure. The
`Repr` instance required `Repr TypeExpr`, which cannot be
auto-derived for the mutual inductive. `Repr` is only needed
for `#eval` debugging, not for proofs or extraction.

Before: `deriving Repr`
After: (line removed)

**2. `Cast3/RTL/Buffer.lean:14-21`**

Replaced anonymous `{...}` structure syntax with angle-bracket
constructors. With `autoImplicit = false`, Lean cannot infer
the expected type of anonymous constructors in list literals.

Before: `{ name := "L", dir := PortDir.input, dataWidth := 8 }`
After: `⟨"L", .input, 8⟩`

Applied to ports (2 entries), stateEnum, and registers.

**3. `Cast3/RTL/Stage.lean:14-21`**

Same fix as Buffer.

**4. `Cast3/Generated/Gcd_RTL.lean:15-24`**

Same fix as Buffer. Three ports, one stateEnum, two registers.

### Build Comparison

| Metric | Before | After |
|--------|--------|-------|
| Modules built | 78 | 82 |
| Modules failed | 4 | 0 |
| Build time | 3s | 5s |
| Sorry count | 20 | 20 (unchanged) |
| Warnings | 7 sorry + 4 errors | 7 sorry only |

### Note on Extraction Template

### Template Fix (2026-04-11, second pass)

The root cause — the extraction template `extract-sv-lean.scm`
emitting anonymous `{ field := value }` syntax — has been fixed.

Changes to `cast3/elaborate/src/extract-sv-lean.scm`:

1. **`emit-elastic-port-list`** (was line 330-341): Changed from
   `{ name := "L", dir := PortDir.input, dataWidth := 8 }` to
   `ElasticPort.mk "L" .input 8`. Explicit constructor, no
   anonymous syntax.

2. **`emit-register-list`** (was line 343-352): Changed from
   `{ name := "x_r", width := 8 }` to `RegDecl.mk "x_r" 8`.

3. **`stateEnum` emission** (line 305): Changed from
   `{ name := "state_t", states := [...] }` to
   `StateEnum.mk "state_t" [...]`.

4. **Hierarchical wires** (line ~500): Changed from
   `{ name := ..., dataWidth := ... }` to
   `InternalWire.mk ...`.

5. **Hierarchical subcells** (line ~510): Changed from
   `{ instanceName := ..., moduleName := ..., portBindings := [...] }`
   to `SubcellInstance.mk ...`.

6. **Subcell stub ports** (line ~546): Changed from
   `{ name := ..., dir := ..., dataWidth := ... }` to
   `ElasticPort.mk ...`.

Template loads clean under mscheme. `lake build` still reports
82/82 (the hand-fixed `.lean` files from the first pass remain
correct; when the extraction is re-run, it will now emit the
same explicit-constructor form automatically).

### Sorry Count Correction (2026-04-11, third pass)

A clean `lake build` of all 5 targets produces sorry warnings
ONLY from `MipsPipelineRefinement.lean` (7 warnings, 8 sorry
markers in code at lines 73, 160, 191, 213, 239, 250, 283).

All other "sorry" occurrences reported in the original audit
(NetworkSemantics 2, SlackElasticityReal 5, Compositional 1,
PipelineDecomposition 1, BrentKungSpec 1, FPConvertSpec 1,
AbstractionDemo 1) are in block comments or docstrings only —
NOT in executable Lean code. The `sed`-based grep used in the
original count did not strip block comments (`/- ... -/`).

**Corrected sorry count: 8 sorry markers in 1 module
(`MipsPipelineRefinement.lean`). All other 19 proof modules
are sorry-free in code.**
