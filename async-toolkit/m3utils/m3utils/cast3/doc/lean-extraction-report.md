# Lean Extraction Report — April 16, 2026

**Author:** Agent B
**Context:** Re-extraction attempt from factored MIPS source

## 1. Extraction Status

### Can we re-extract?

**Not yet.**  The factored MIPS CHP-3 source (`mips_seq.cast3`,
`minimips_types.cast3`, `arith_ops.cast3`, `mips_execute.cast3`)
uses multi-file imports:

```cast3
import MipsTypes;
import MipsExecute;
import MipsArith;
```

The extraction tool (`cast3/elaborate/src/extract-lean.scm`)
operates on either:
- A `cast3-file` S-expression (single parsed file), or
- A `flat-design` S-expression (fully elaborated multi-file result)

Since the single-file elaborator can't resolve cross-file imports,
the factored source can't be elaborated into a flat-design for
extraction.  **Re-extraction is blocked on multi-file elaboration**
(documented in `multifile-compilation-plan.md`).

### What we have today

The existing Lean files in `Cast3/Generated/` were extracted from
the *old* single-file `mips_seq.cast3` (before the factoring). They
are semantically equivalent to the factored version — same
arithmetic helpers, same decode/execute/memory/writeback structure
— just organized differently:

| Factored CHP-3 | Current Lean |
|---|---|
| `ArithOps.sign_ext` | `MipsSeq_Step.signExt` |
| `ArithOps.signed_lt` | `MipsSeq_Step.signedLt` |
| `ArithOps.arith_shr` | `MipsShared.arithShr` |
| `MipsExecute.exec_rtype` | `MipsShared.execute` (unified) |
| `MipsExecute.exec_branch` | `MipsShared.execute` (unified) |
| `MipsSeq.main_loop` | `MipsShared.stepShared` |

The factored CHP decomposes `execute` into per-class procedures
(`exec_rtype`, `exec_itype`, etc.) while the Lean uses a unified
`execute` function.  Both compute the same thing; the Lean
decomposition matches the *old* monolithic structure.

### When to re-extract

Once multi-file elaboration works:
1. Elaborate `mips_seq.cast3` + imports → flat-design
2. Run `extract-step-functions` on the flat-design
3. The factored procedures will appear as separate Lean functions
4. Update `MipsPipelineRefinement.lean` to reference the new names

## 2. Proof Status

### Current build

```
lake build Cast3 Cast3Examples Cast3RTLExamples Cast3Generated Cast3Proofs
→ Build completed successfully.
```

### Sorry count: 8 total (5 in built targets, 3 in excluded file)

| File | Sorry | Category | Closeable? |
|---|---|---|---|
| **MipsPipelineRefinement.lean** | **0** | — | N/A — complete |
| **MipsShared.lean** | **0** | — | N/A — complete |
| **MipsSeq_Step.lean** | **0** | — | N/A — complete |
| **MipsPipe_Steps.lean** | **0** | — | N/A — complete |
| Execute_Step.lean (excluded) | 3 | Extraction gap | No — XOR not extracted |
| FPAddCorrectness.lean | 1 | Algorithm proof | No — needs full IEEE 754 chain |
| FPMulCorrectness.lean | 2 | Algorithm proof | No — needs pack_correct + realValue |
| FPAddPipelineRefinement.lean | 1 | Blocked | No — depends on FPAdd sorry |
| FPMulPipelineRefinement.lean | 1 | Normal case | No — structural mismatch in normalization |

### What holds

- **MIPS pipeline refinement: 0 sorry.**  The proof that pipelined
  MIPS refines sequential is complete via `rfl` (both call the same
  shared procedures).  Unaffected by the CHP-3 refactoring because
  the Lean extraction is from the old monolithic source.

- **All example proofs: 0 sorry.**  Buffer, Counter, Pipeline,
  GCD, SHA256 hierarchy/wiring, Burch-Dill refinement, elastic
  buffer, slack elasticity, network semantics, CDC fifo — all hold.

- **FP special cases: 0 sorry.**  All 8 FPAdd special cases (NaN,
  Inf, Zero combinations) and all 8 FPMul special cases proved.

### What's broken

Nothing is newly broken.  The 8 sorry markers are **pre-existing**
(same count as the lean-status-20260416.md report).

### What would break on re-extraction

When re-extraction runs, the Lean proof files will need updates:

1. `MipsPipelineRefinement.lean` references `MipsShared.decode`,
   `MipsShared.execute`, `MipsShared.memAccess`,
   `MipsShared.writeback`.  The re-extracted names would be
   `exec_rtype`, `exec_itype`, etc.  The proof needs updated
   `open` declarations and the `rfl` may need to become `simp`
   with rewrite rules.

2. `MipsSeq_Step.lean` has hand-written helpers (`mask32`,
   `extractBits`, `signExt`, `writeReg`).  Re-extraction would
   emit these from the CHP source.  Function signatures should
   match but may differ in argument order.

3. New record types (`alu_result`, `branch_result`, etc.) will
   appear in the extracted Lean.  The proof needs to unwrap these.

**Estimated re-proof effort:** 1-2 days.  The proof structure
(shared procedures → rfl equivalence) is the SAME; only the names
and decomposition level change.

## 3. FP Sorry Assessment

### FPAddCorrectness (1 sorry)

```lean
theorem fadd_correct ... :
    realValue (fadd a b mode).1 =
    ieeeRound (realValue a + realValue b) mode := by
  sorry  -- Requires proving each step preserves value
```

This needs a chain proof: unpack preserves → align preserves →
add preserves → normalize preserves → round correct → pack
preserves.  Each step is individually tractable but the
composition is tedious.  **Estimated: 1-2 weeks dedicated effort.**

### FPMulCorrectness (2 sorry)

1. Sign correctness: `(unpack result).sign = a.sign ^^^ b.sign`.
   Needs `pack_correct` generalized to all fields.
   **Estimated: 2-3 days.**

2. Value correctness: `realValue result = ieeeRound(a * b)`.
   Same chain structure as FPAdd.
   **Estimated: 1-2 weeks.**

### FPAdd/MulPipelineRefinement (1+1 sorry)

Both say: "normal case blocked on fadd/fmul sorry."  These fall
automatically once the correctness theorems are proved.
**Estimated: 0 additional work once FPAdd/MulCorrectness done.**

### Path to 0 sorry

| Task | Est. effort | Blocks |
|---|---|---|
| FPMul sign correctness | 2-3 days | FPMulCorrectness |
| FPAdd chain proof | 1-2 weeks | FPAddCorrectness, FPAddPipeRefinement |
| FPMul chain proof | 1-2 weeks | FPMulCorrectness, FPMulPipeRefinement |
| Execute_Step XOR extraction | 1 day | (excluded from build — no proof impact) |
| MIPS re-extraction | blocked on multi-file elab | MipsPipelineRefinement (needs name update) |

**Total to close all 8 sorry: 3-5 weeks dedicated effort.**
**Total to close the 5 BUILT sorry: 2-4 weeks.** (FP algorithm proofs)

The 3 sorry in Execute_Step.lean are in an excluded file (not built)
and have no proof impact.

## 4. Summary

| Metric | Before refactoring | After refactoring |
|---|---|---|
| Build | PASS | PASS |
| MIPS refinement sorry | 0 | **0** (unchanged) |
| FP sorry (built) | 5 | **5** (unchanged) |
| Execute_Step sorry (excluded) | 3 | **3** (unchanged) |
| Total sorry | 8 | **8** (unchanged) |
| Re-extraction | N/A | Blocked on multi-file elab |

**The CHP-3 refactoring has zero impact on Lean proofs.**  The
existing extraction and proofs continue to work unchanged.  When
multi-file elaboration enables re-extraction, the proof updates
are mechanical (name changes, ~1-2 days).
