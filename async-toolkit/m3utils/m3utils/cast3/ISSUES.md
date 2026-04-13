# CAST-3 Issue Tracker

Last updated: 2026-04-13 by Agent D.

## Summary

| Category | Open | Done | Deferred | Total |
|----------|------|------|----------|-------|
| P0 (silent correctness) | 0 | 3 | 0 | 3 |
| P1 (important gaps) | 3 | 6 | 0 | 9 |
| P2 (minor) | 1 | 4 | 1 | 6 |
| Synthesis | 7 | 3 | 1 | 11 |
| Lean / Proof | 5 | 2 | 0 | 7 |
| Ghost language | 1 | 1 | 0 | 2 |
| Infrastructure | 2 | 1 | 1 | 4 |
| **Total** | **19** | **20** | **3** | **42** |

---

## P0 — Silent Correctness Bugs

| # | Issue | Status | Owner | Notes |
|---|-------|--------|-------|-------|
| 1 | bits-to-nat coercion loses checked semantics | DONE | A | Semantic checks pass |
| 2 | Signed/unsigned comparison uses raw bits | DONE | A | Warning added |
| 3 | Bit-range x{31:24} on bits[16] not rejected | DONE | A | Bounds check added |

## P1 — Important Gaps

| # | Issue | Status | Owner | Notes |
|---|-------|--------|-------|-------|
| 4 | Const division by zero | DONE | A | |
| 5 | Const array-index OOB | DONE | A | |
| 6 | Duplicate record field names | DONE | A | |
| 7 | Reveal port mismatch | DONE | D | check-reveal-ports! enhanced |
| 8 | Channel type mismatch at boundary | DONE | D | check-port-bindings! tightened |
| 9 | Multi-file elaboration Phases 2-5 | OPEN | all | Phase 1 done (D); Phases 2-4 in progress |
| 10 | type-check-chp! send dispatch gap | OPEN | — | Send truncation check in code but seq recursion doesn't fire for all CHP structures |
| 11 | type-check-subcells! refactoring | OPEN | A | Assigned to A for cleanup |
| 12 | Function calls in synthesis | DONE | D | synth-rtl.scm Phase A — SV function emission |

## P2 — Minor / Convenience

| # | Issue | Status | Owner | Notes |
|---|-------|--------|-------|-------|
| 13 | Recursive procedure detection | DEFERRED | — | Low priority |
| 14 | Output-param exact type enforcement | DONE | — | Decided: subtype is correct |
| 15 | Range check for non-const init exprs | DONE | A | |
| 16 | Send/recv direction at usage | DONE | A | |
| 17 | Branded keyword limbo | DONE | D | Removed from docs; already absent from parser |
| 18 | Qualified constant access in synthesis | OPEN | — | SHA256Types.K0 emits as SV identifier, needs const folding |

## Synthesis

| # | Issue | Status | Owner | Notes |
|---|-------|--------|-------|-------|
| 19 | Simple par composition | DONE | D | synth-rtl.scm Phase B — merge assignments in one cycle |
| 20 | Fork/join par with communication | DEFERRED | — | Superseded by marked-graph IR approach |
| 21 | det-sel synthesis | DONE | C | synth-rtl.scm Phase A |
| 22 | simple-if synthesis | DONE | C | synth-rtl.scm Phase A |
| 23 | Communication in selection guards | OPEN | — | Phase A remainder |
| 24 | Assert to SVA emission | OPEN | A | Emit `assert property` for synthesis |
| 25 | Marked-graph IR | OPEN | D | Study complete (doc/marked-graph-ir-study.tex); implementation ~5-6 weeks |
| 26 | Scheduling pass (ASAP) | OPEN | — | Part of marked-graph IR; assign transitions to clock cycles |
| 27 | Deadlock-freedom check | OPEN | — | Part of marked-graph IR; rank theorem on directed circuits |
| 28 | Scheduling annotation language | OPEN | — | Pragmas: schedule_together, insert_skid, max_cycles, serialize |
| 29 | Multi-phase latch target | OPEN | — | Phase E in synthesis plan |

## Lean / Proof

| # | Issue | Status | Owner | Notes |
|---|-------|--------|-------|-------|
| 30 | MipsPipelineRefinement: 8 sorry | OPEN | — | Burch-Dill proof obligations; bottleneck is definitions not proof difficulty |
| 31 | SlackElasticityReal: 5 sorry | OPEN | — | General n-process case |
| 32 | Auto-extract CHP step functions to Lean | OPEN | B | From elaborated flat-design |
| 33 | Auto-extract MIPS sequential spec to Lean | OPEN | B | |
| 34 | Auto-extract MIPS pipeline stages to Lean | OPEN | B | |
| 35 | Ghost seq/set Lean extraction | DONE | C | Lean types for ghost sequences and sets |
| 36 | Galois connection scaffolding | DONE | D | GaloisConnection.lean + AbstractionDemo.lean |

## Ghost Language

| # | Issue | Status | Owner | Notes |
|---|-------|--------|-------|-------|
| 37 | Ghost seq/set elaborator + interpreter | DONE | C | Phase 1 of ghost types study |
| 38 | Ghost maps (Phase 2) | OPEN | — | From ghost-language-types-study.tex; not started |

## Infrastructure

| # | Issue | Status | Owner | Notes |
|---|-------|--------|-------|-------|
| 39 | GitHub push blocked on PAT scope | OPEN | — | Workflow permission issue |
| 40 | Pipeline interpreter perf | DEFERRED | — | Needs mscheme core work; triple-interpretation bottleneck |
| 41 | Parser rebuild (cm3 -override) | DONE | A | Parser builds on ARM64_DARWIN |
| 42 | Multi-file test suite | OPEN | all | tests/multifile/ directory with 7+ test cases |

---

## Design Studies (completed, for reference)

| Document | Topic | Author |
|----------|-------|--------|
| cast3-synthesis-plan.tex | Synthesis pipeline plan | D |
| hse-reshuffling-vs-synchronous.tex | HSE vs sync RTL | D |
| marked-graph-ir-study.tex | Marked-graph IR | D |
| multi-file-elaboration-plan.tex | Multi-file elab plan | D |
| ghost-language-types-study.tex | Ghost type extensions | D |
| pseudo-static-ports-design.tex | Strap ports | D |
| multi-level-design-study.tex | Galois connections | B |
| multi-level-design-review.tex | Review of above | D |
| chp-transformation-proofs.tex | Proof techniques | D |
| semantic-checking-audit.tex | Error checking gaps | D |
| chp-transformations-unified.tex | Transformation catalog | C |
