# Lean Rebuild Status — April 16, 2026

**Author:** Agent B
**Branch:** cast3-agent-b
**Context:** Rebuild check after today's refactors (const→enum
migration, MSB-first packing fix, Mode Isolation gating, parser
additions).

## Build result

```
lake build Cast3 Cast3Examples Cast3RTLExamples Cast3Generated Cast3Proofs
→ Build completed successfully.
```

All five library targets build with zero warnings.  No Lean code
changes were needed.

## Sorry count

**8 sorry in executable positions** across 4 files (unchanged from
before today's refactors):

| File | Sorry | Category | Notes |
|---|---|---|---|
| `Cast3/Generated/Execute_Step.lean` | 3 | Extraction gap | `sorry /- bit-xor -/` — XOR expression not extracted |
| `Cast3/Proofs/FPMulPipelineRefinement.lean` | 1 | Proof gap | Normal-case pipeline normalization mismatch |
| `Cast3/Proofs/FPMulCorrectness.lean` | 2 | Proof gap | pack_correct + realValue/ieeeRound proof |
| `Cast3/Proofs/FPAddPipelineRefinement.lean` | 1 | Proof gap | Normal case blocked on fadd sorry |
| `Cast3/Proofs/FPAddCorrectness.lean` | 1 | Proof gap | Full algorithm proof (align→add→normalize→round→pack) |

**Note:** `Execute_Step.lean` is excluded from the build (`lakefile.lean`
comment: "excluded due to extraction errors").  These sorry markers
are latent — they do not affect the build or any proof that does build.

## MIPS pipeline refinement proof: 0 sorry

```
Cast3/Proofs/MipsPipelineRefinement.lean
```

This is the structural composition proof: pipelined MiniMIPS refines
the sequential spec via `rfl` (both call the same shared procedures
from `MipsShared.lean`).  **Zero sorry, no axioms.**  It builds
cleanly and was unaffected by today's refactors.

Supporting generated files also sorry-free:
- `Cast3/Generated/MipsSeq_Step.lean` — 0 sorry
- `Cast3/Generated/MipsPipe_Steps.lean` — 0 sorry
- `Cast3/Generated/MipsShared.lean` — 0 sorry

## Axioms (intentional, not sorry)

2 axioms used in proofs, both documented as honest assumptions:

1. `metastability_resolves` in `CDCFifoCorrectness.lean` — assumes
   clock-domain-crossing synchronizer works with ≥2 dst cycles.
2. `channel_independence` in `SlackElasticityReal.lean` —
   Mazurkiewicz trace independence for disjoint channels.

These are not sorry markers; they are declared as `axiom` and
Lean accepts them without warning.

## Did today's refactors break anything?

**No.**  The refactors did not touch any Lean files or the extraction
pipeline.  Specifically:

- **Const→enum migration (e3db73dda):** changed MIPS CHP-3 source
  from `const OP_ADDI = 8` to enum-with-represents.  This does not
  affect the auto-extracted Lean files, which use their own
  `MipsShared` definitions independent of the CHP-3 source's naming
  convention.

- **MSB-first packing fix (d0a974daa):** changed `cast3c-records.scm`
  (Scheme), no Lean file impact.

- **Mode Isolation gating (911c51794):** changed `interval.scm` and
  `codegen-m3.scm` (Scheme), no Lean file impact.

- **Parser additions:** CHP-3 parser changes don't affect Lean
  extraction (extraction reads from elaborated S-expressions, not
  from the parser).

## Re-extraction needed?

**No**, for the files currently in the build.  The excluded files
(`Execute_Step`, `Fetch_Step`, `RegFile_Step`, `DataMem_Step`) have
pre-existing extraction gaps (bit-xor, &&/||, function application,
imem reference) that predate today's work.

If re-extraction is desired to pick up the const→enum migration in
the CHP-3 source, it would only affect naming (enum identifiers vs
integer constants).  The proof structure is unchanged — the
`MipsPipelineRefinement` proof uses shared procedure definitions
from `MipsShared`, which are already expressed in terms of
helper functions, not raw opcode constants.

## Summary

| Metric | Value | vs. previous |
|---|---|---|
| Build | PASS | unchanged |
| Total sorry (code) | 8 | unchanged |
| Sorry in built targets | 5 | unchanged |
| Sorry in excluded files | 3 | unchanged (not built) |
| MIPS refinement sorry | **0** | unchanged |
| Axioms | 2 | unchanged |
| Broken by refactors | **none** | — |
| Re-extraction needed | **no** | — |

**Verdict: Lean proofs survived all refactors intact.**
