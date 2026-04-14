# CAST-3 Issue Tracker

Last updated: 2026-04-14 by Agent C.

## Summary

| Category | Open | Done | Deferred | Total |
|----------|------|------|----------|-------|
| P0 (silent correctness) | 0 | 3 | 0 | 3 |
| P1 (important gaps) | 1 | 8 | 0 | 9 |
| P2 (minor) | 1 | 4 | 1 | 6 |
| Synthesis | 3 | 5 | 1 | 9 |
| Lean / Proof | 3 | 6 | 0 | 9 |
| Ghost language | 0 | 4 | 0 | 4 |
| Infrastructure | 1 | 3 | 1 | 5 |
| FPU | 5 | 5 | 0 | 10 |
| **Total** | **14** | **38** | **3** | **55** |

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
| 7 | Reveal port mismatch | DONE | D | check-reveal-ports! |
| 8 | Channel type mismatch at boundary | DONE | D | check-port-bindings! |
| 9 | Multi-file elaboration | DONE | all | All 5 phases + adversarial tests |
| 10 | type-check-chp! dispatch gap | OPEN | — | seq recursion doesn't reach all CHP structures |
| 11 | type-check-subcells! refactoring | DONE | A | |
| 12 | Function calls in synthesis | DONE | D | |

## P2 — Minor / Convenience

| # | Issue | Status | Owner | Notes |
|---|-------|--------|-------|-------|
| 13 | Recursive procedure detection | DEFERRED | — | Low priority |
| 14 | Output-param exact type enforcement | DONE | — | Subtype is correct |
| 15 | Range check for non-const init exprs | DONE | A | |
| 16 | Send/recv direction at usage | DONE | A | |
| 17 | Branded keyword limbo | DONE | D | |
| 18 | Qualified constant access in synthesis | OPEN | — | Needs const folding |

## Synthesis

| # | Issue | Status | Owner | Notes |
|---|-------|--------|-------|-------|
| 19 | Simple par composition | DONE | D | synth-rtl.scm Phase B |
| 20 | Fork/join par with communication | DEFERRED | — | Superseded by marked-graph |
| 21 | det-sel synthesis | DONE | C | |
| 22 | simple-if synthesis | DONE | C | |
| 23 | Communication in selection guards | OPEN | — | |
| 24 | Assert to SVA emission | DONE | A | |
| 25 | Marked-graph IR implementation | DONE | D | 1,030 lines, ASAP scheduler, pragma handling |
| 26 | Scheduling pragmas | DONE | C | pragma syntax + elaborator pass-through |
| 27 | Batched SV emission from marked-graph | OPEN | D | In queue |
| 28 | Pipelined fadd synthesis | OPEN | D | In queue |
| 29 | Multi-phase latch target | OPEN | — | Phase E |

## Lean / Proof

| # | Issue | Status | Owner | Notes |
|---|-------|--------|-------|-------|
| 30 | MipsPipelineRefinement | DONE | B | 1 sorry (symbolic flush defn), down from 8 |
| 31 | SlackElasticityReal: 5 sorry | OPEN | — | General n-process case |
| 32 | CHP step-function extractor | DONE | B | emit-step-function |
| 33 | MIPS sequential spec extraction | DONE | B | MipsSeq_Step.lean |
| 34 | MIPS pipeline stage extraction | DONE | B | MipsPipe_Steps.lean |
| 35 | Ghost seq/set/map/option Lean extraction | DONE | C | seqType, setType, mapType, optionType |
| 36 | Galois connection framework | DONE | D | |
| 37 | `par` in CHP→Lean extractor | OPEN | C | Emits comment; blocks par-heavy designs |
| 38 | Mathlib integration + bitwise library | OPEN | B | In queue |
| 39 | fadd pipeline refinement proof | OPEN | B | In queue |

## Ghost Language

| # | Issue | Status | Owner | Notes |
|---|-------|--------|-------|-------|
| 40 | Ghost seq/set (Phase 1) | DONE | C | Parser + elaborator + interpreter + Lean |
| 41 | Ghost map (Phase 2) | DONE | C | map from K to V, full stack |
| 42 | Ghost option | DONE | C | option T, none/some/unwrap |
| 43 | Ghost-only enforcement | DONE | C | In resolve-expr pass |

## Infrastructure

| # | Issue | Status | Owner | Notes |
|---|-------|--------|-------|-------|
| 44 | GitHub push blocked on PAT scope | OPEN | — | |
| 45 | Pipeline interpreter perf | DEFERRED | — | Needs mscheme core work |
| 46 | Parser rebuild (cm3 -override) | DONE | A | |
| 47 | Multi-file test suite | DONE | D+B | 10+ adversarial tests |
| 48 | Sprint report | DONE | C | sprint-report-20260414.tex |

## FPU — IEEE 754 Implementation

| # | Issue | Status | Owner | Notes |
|---|-------|--------|-------|-------|
| F1 | FPU skeleton (types, interfaces) | DONE | A | |
| F2 | IEEE 754 fadd algorithm (290 lines) | DONE | A | |
| F3 | fadd test vectors (8/8 pass) | DONE | A | |
| F4 | fadd pipeline decomposition (6 stages) | DONE | A | 8 files in designs/fp/pipeline/ |
| F5 | fadd Lean extraction + proof scaffolding | DONE | B | 14→6 sorry |
| F6 | fadd alignment shift testing | OPEN | — | |
| F7 | fadd rounding modes | OPEN | — | |
| F8 | fadd denormal handling | OPEN | — | |
| F9 | fmul design | OPEN | — | Not started |
| F10 | FMA design | OPEN | — | Not started |

---

## Design Studies (completed, for reference)

| Document | Topic | Author |
|----------|-------|--------|
| cast3-synthesis-plan.tex | Synthesis pipeline plan | D |
| hse-reshuffling-vs-synchronous.tex | HSE vs sync RTL | D |
| marked-graph-ir-study.tex | Marked-graph IR + complexity | D |
| multi-file-elaboration-plan.tex | Multi-file elab plan | D |
| ghost-language-types-study.tex | Ghost type extensions | D |
| pseudo-static-ports-design.tex | Strap ports | D |
| multi-level-design-study.tex | Galois connections | B |
| chp-transformation-proofs.tex | Proof techniques | D |
| semantic-checking-audit.tex | Error checking gaps | D |
| chp-transformations-unified.tex | Transformation catalog | C |
| unified-pipeline-transformations.tex | Pipeline transforms | D |
| fp-unit-feasibility.tex | FPU feasibility | D |
| sprint-report-20260414.tex | Sprint status | C |
