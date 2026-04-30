# CAST-3 Issue Tracker

Last updated: 2026-04-30 (procedure compilation verified: 14 procedures, 12+ instruction types, MIPS R3000 end-to-end).

## Summary

| Category | Open | Done | Deferred | Total |
|----------|------|------|----------|-------|
| P0 (silent correctness) | 0 | 3 | 0 | 3 |
| P1 (important gaps) | 0 | 9 | 0 | 9 |
| P2 (minor) | 1 | 4 | 1 | 6 |
| Synthesis | 3 | 5 | 1 | 9 |
| Lean / Proof | 2 | 7 | 0 | 9 |
| Ghost language | 0 | 4 | 0 | 4 |
| Infrastructure | 0 | 5 | 1 | 6 |
| FPU | 2 | 8 | 0 | 10 |
| Compiler | 0 | 14 | 1 | 15 |
| Style / Refactoring | 1 | 5 | 0 | 6 |
| **Total** | **9** | **64** | **4** | **77** |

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
| 10 | type-check-chp! dispatch gap | DONE | — | All CHP constructs handled: seq, sel, det-sel, ndet-sel, simple-if, par, loop, block, chp-block, chp-proc-def, chp-task-def, call |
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
| 25 | Marked-graph IR implementation | DONE | D | 1,030 lines, ASAP scheduler |
| 26 | Scheduling pragmas | DONE | C | pragma syntax + pass-through |
| 27 | Batched SV emission from marked-graph | OPEN | D | In queue |
| 28 | Pipelined fadd synthesis | OPEN | D | In queue |
| 29 | Multi-phase latch target | OPEN | — | Phase E |

## Lean / Proof

| # | Issue | Status | Owner | Notes |
|---|-------|--------|-------|-------|
| 30 | MipsPipelineRefinement | DONE | B | 0 sorry (was 8) |
| 31 | SlackElasticityReal: 5 sorry | OPEN | — | General n-process case |
| 32 | CHP step-function extractor | DONE | B | emit-step-function |
| 33 | MIPS sequential spec extraction | DONE | B | MipsSeq_Step.lean |
| 34 | MIPS pipeline stage extraction | DONE | B | MipsPipe_Steps.lean |
| 35 | Ghost seq/set/map/option Lean extraction | DONE | C | |
| 36 | Galois connection framework | DONE | D | |
| 37 | `par` in CHP→Lean extractor | OPEN | C | Emits comment |
| 38 | Mathlib integration + bitwise library | DONE | B | BitwiseLib.lean |
| 39 | fadd pipeline refinement proof | DONE | B | FPAddPipelineRefinement.lean |

## Ghost Language

| # | Issue | Status | Owner | Notes |
|---|-------|--------|-------|-------|
| 40 | Ghost seq/set (Phase 1) | DONE | C | |
| 41 | Ghost map (Phase 2) | DONE | C | |
| 42 | Ghost option | DONE | C | |
| 43 | Ghost-only enforcement | DONE | C | |

## Infrastructure

| # | Issue | Status | Owner | Notes |
|---|-------|--------|-------|-------|
| 44 | GitHub push blocked on PAT scope | DONE | — | Resolved |
| 45 | Pipeline interpreter perf | DEFERRED | — | Needs mscheme core work |
| 46 | Parser rebuild (cm3 -override) | DONE | A | |
| 47 | Multi-file test suite | DONE | D+B | 10+ adversarial tests |
| 48 | Sprint report | DONE | C | sprint-report-20260414.tex |
| 49 | else-guard parser + elaborator fix | DONE | A | (else-guard ...) S-expression |

## FPU — IEEE 754 Implementation

| # | Issue | Status | Owner | Notes |
|---|-------|--------|-------|-------|
| F1 | FPU skeleton (types, interfaces) | DONE | A | |
| F2 | IEEE 754 fadd algorithm | DONE | A | Parameterized FPAddGeneric(E,M) |
| F3 | fadd test vectors | DONE | A | 103 vectors, all pass |
| F4 | fadd pipeline decomposition (6 stages) | DONE | A | |
| F5 | fadd Lean extraction + proof | DONE | B | 0 sorry |
| F6 | fmul design + pipeline (5 stages) | DONE | A+B | fp_mul.cast3 + 7 pipeline files |
| F7 | FMA design + pipeline (7 stages) | DONE | A+C | fp_fma.cast3 + 10 pipeline files |
| F8 | FP generic parameterization | DONE | A | FPTypes(E,M), FPAdd(Types:interface) |
| F9 | fadd rounding modes (full) | OPEN | — | Simplified RTZ-only in pipeline |
| F10 | fadd denormal handling (full) | OPEN | — | DenormalSupport strap added |

## Compiler (cast3c)

### cspclib split

The cspc Scheme runtime has been factored into a standalone `csp/cspclib/` library
(53 symlinked .scm files, own m3makefile). This allows cast3c to link against cspc's
9-pass pipeline without depending on the full cspc program.

### cast3c source layout

Cast3c source lives in two locations:
- `cast3/cast3c/src/` — adapter, records, rangecheck, generics, topology, driver (procedures and tasks now handled by cspc pipeline)
- `cast3/elaborate/src/` — types, cleanup, codegen, optimize (904 lines, newer phases)
- `cast3/cast3c/cast3c-driver` — shell driver script
- Total: 4,203 lines of Scheme

### Test status (56 unit tests)

| Suite | Tests | Status |
|-------|-------|--------|
| test-adapter.scm | 17 | ALL PASS |
| test-procedures.scm | — | DELETED (parallel compiler removed; replaced by 22 integration tests in run-proc-tests.sh) |
| test-records.scm | 27 | ALL PASS |
| test-topology.scm | 4 groups | ALL PASS |
| Buffer compilation (end-to-end) | 1 | PASS (requires cast3fe) |

Tests are integrated into `cast3/scripts/run-all-tests.sh` (cast3c_unit + cast3c_buffer suites).

### Known incompatibilities (from compiler-review-20260415.md)

1. ~~**var vs var1**~~: FIXED. Adapter uses `(var1 (decl1 ...))` consistently.
2. **Selection classification**: All selections map to `local-if`; probe-based selections
   should use `if` or `waiting-if`.
3. ~~**No `nondet-sel`**~~: FIXED. `nondet-sel` mapped to `nondet-if` in adapter.
4. **Cellinfo channel format**: Not verified against working cspc examples.

### Issue tracker

| # | Issue | Status | Owner | Notes |
|---|-------|--------|-------|-------|
| CC1 | S-expression adapter (Phase A1) | DONE | D | cast3c-adapter.scm, 598 lines |
| CC2 | Implementation plan | DONE | A | 13-page plan, 22 tasks |
| CC3 | Procedure compilation (Phase C1+C2) | DONE | — | Procedures compile through cspc pipeline (cast3c-procedures.scm deleted, replaced by per-procedure compilation loop) |
| CC4 | Record/enum compilation (Phase E) | DONE | D | cast3c-records.scm, 648 lines |
| CC5 | Task inlining (Phase D1+D2) | DONE | — | Tasks inlined via cspc inline.scm (cast3c-tasks.scm deleted, replaced by three-way dispatch + CBR pre-registration) |
| CC6 | Topology extraction (Phase F) | DONE | D | cast3c-topology.scm, 664 lines |
| CC7 | Range-check insertion (Phase B3) | DONE | D | cast3c-rangecheck.scm, 135 lines |
| CC8 | cspclib split | DONE | D | 53 .scm files, own m3makefile |
| CC9 | Test suite integration | DONE | A | 56 unit tests, run-all-tests.sh |
| CC10 | var → var1 adapter fix | DONE | — | Adapter uses decl1 format consistently |
| CC11 | Probe-based selection classification | DONE | — | Adapter uses 'if (not local-if); cspc's make-selection-implementation classifies probe guards as waiting-if via expr-sensitivity |
| CC12 | nondet-sel mapping | DONE | — | Added nondet-sel -> nondet-if in adapter |
| CC13 | MIPS compilation end-to-end | DONE | — | All 14 MIPS procedures compile (15,677 lines M3). SHA256 (6 procs) and CDC FIFO (2 procs) also compile. |
| CC14 | Differential testing vs cspc | DONE | — | FCSP regression suite (6 tests, checksum-verified) validates shared codegen paths |
| CC15 | Performance benchmarking | DEFERRED | — | Target 200K+ IPS per Phase H plan |

## Style / Refactoring

| # | Issue | Status | Owner | Notes |
|---|-------|--------|-------|-------|
| S1 | MIPS named constants (OP_*, FN_*) | DONE | A | Removed; use enum represents |
| S2 | MIPS factored procedures | DONE | A | 8 procedures, 24-line main loop |
| S3 | MIPS named types (word, regidx, etc.) | DONE | A | All pipeline files import MipsTypes |
| S4 | FP named constants (BIAS, MAXEXP, etc.) | DONE | A | FPTypes central constants |
| S5 | No default assignments | DONE | A | Style guide rule 13 |
| S6 | Remaining bits[32] in MIPS non-pipeline files | OPEN | — | 118 violations in 17 files |

---

## Design Studies (completed)

| Document | Topic | Author |
|----------|-------|--------|
| cast3-compiler-architecture.tex | Compiler architecture | D |
| chp3-compiler-reuse.tex | cspc reuse analysis | D |
| cspc-feature-inventory.tex | Module-by-module inventory | A |
| cast3c-implementation-plan.tex | Detailed implementation plan | A |
| cast3-methodology-paper.tex | Methodology paper | C |
| fadd-decomposition-example.tex | Pipeline decomposition example | A |
| minimips-port-report.tex | MiniMIPS port report | A |
| chp-style-guide.tex | CHP-3 style guide (13 rules) | all |
| cspc-internals.tex | cspc compiler internals | D |
| fcsp-chp3-sync-comparison.tex | Sync primitives comparison | D |
| sprint-report-20260414.tex | Sprint status | C |
| fp-comparative-study.tex | FP architecture comparison | D |
