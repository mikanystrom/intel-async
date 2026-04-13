# MipsPipelineRefinement Proof Attempt

**Date**: 2026-04-12
**File**: `Cast3/Proofs/MipsPipelineRefinement.lean`
**Result**: 0 sorry markers discharged, 1 helper theorem proved

## Summary of Sorry Markers (7 total)

| Line | Identifier | Type | Difficulty | Notes |
|------|-----------|------|------------|-------|
| 74 | `seqStep` | Definition | Hard | Full MIPS I decode — ~500 lines of Lean |
| 161 | `pipeStepNop` | Definition | Hard | Pipeline cycle with NOP — needs 7-process model |
| 192 | `pipeStep` | Definition | Hard | Pipeline cycle with real instruction |
| 230 | `init_correspondence` | Theorem | Medium* | Depends on pipeStepNop (line 161) |
| 241 | `step_simulation` | Theorem | Hard | The Burch-Dill commuting diagram |
| 272 | `pipeline_refines_seq` | Theorem | Easy* | Follows from iterN_sim + step_simulation |
| 303 | `galois_insertion` | Theorem | Medium* | Depends on pipeStepNop idempotence |

\* Medium/Easy IF the definitions they depend on were filled in.

## What Was Done

### 1. Added `iterN_sim` helper theorem (PROVED, no sorry)

```lean
theorem iterN_sim {S A : Type} (f : S → S) (g : A → A) (α : S → A)
    (h_step : ∀ s, α (f s) = g (α s))
    : ∀ (n : Nat) (s : S), α (iterN f n s) = iterN g n (α s)
```

This says: if α commutes with one step (h_step), then α commutes
with n steps. Proved by induction on n, generalizing over s.

### 2. Fixed lakefile

Added `Cast3.Proofs.GaloisConnection` and
`Cast3.Proofs.MipsPipelineRefinement` to the `Cast3Proofs` roots.
Previously MipsPipelineRefinement was never built by `lake build`.

## Why No Sorry Markers Were Discharged

All 7 remaining sorry markers fall into two categories:

**Category A: Definitions (3 sorry).** Lines 74, 161, 192 define
the sequential step function, the NOP pipeline step, and the real
pipeline step. These are NOT proofs — they are the MIPS instruction
semantics expressed in Lean. Each requires modeling the full MIPS I
instruction set (50+ instructions) as a Lean function. Estimated:
500-1000 lines of Lean per definition.

**Category B: Theorems that depend on Category A (4 sorry).** Lines
230, 241, 272, 303 are theorems whose proofs would use the
definitions from Category A. Without those definitions, the
theorems cannot be proved — not even partially.

## Assessment

The bottleneck is Category A: the MIPS instruction semantics must
be modeled in Lean before any theorem can be proved. This is
labor-intensive but straightforward (translate the CHP-3 sequential
spec to Lean functions). Estimated effort:

- `seqStep`: 2-3 days (translate mips_seq.cast3 to Lean)
- `pipeStepNop` + `pipeStep`: 3-5 days (translate pipeline stages)
- `init_correspondence`: 1 hour (once pipeStepNop is defined)
- `pipeline_refines_seq`: 1 hour (once step_simulation is proved)
- `galois_insertion`: 2-4 hours (once pipeStepNop is defined)
- `step_simulation`: 1-2 weeks (the actual Burch-Dill proof)

Total: approximately 3-4 weeks of focused proof engineering.
