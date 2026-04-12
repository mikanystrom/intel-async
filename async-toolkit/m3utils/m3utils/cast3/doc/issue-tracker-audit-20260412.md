# Issue Tracker Audit — 2026-04-12

**Auditor**: Agent D
**Scope**: All known issues from the semantic-checking-audit, synthesis-plan,
multi-file-elaboration-plan, and manual/grammar reviews.

## Project Metrics

| Metric | Count |
|--------|-------|
| Test files (.cast3) | 266 |
| Error tests (.expected-error) | 68 |
| Interpreter tests | 32 |
| Design directories | 10 |
| Lean proof files | 19 |
| Lean sorry count | 22 (across 7 files) |
| Documentation (.tex) | 20+ documents |

## Issue Summary

### P0 — Silent correctness bugs (3 total: 0 open, 3 done)

| # | Issue | Status | Commit |
|---|-------|--------|--------|
| 1 | bits→nat coercion loses checked semantics | DONE | Agent A, semantic checks |
| 2 | Signed/unsigned comparison uses raw bits | DONE | Agent A, semantic checks |
| 3 | Bit-range x{31:24} on bits[16] not rejected | DONE | Agent A, semantic checks |

### P1 — Poor errors / important gaps (8 total: 2 open, 6 done)

| # | Issue | Status | Notes |
|---|-------|--------|-------|
| 4 | Const division by zero | DONE | Agent A |
| 5 | Const array-index OOB | DONE | Agent A |
| 6 | Duplicate record field names | DONE | Agent A |
| 7 | Reveal port mismatch | DONE | Agent D, check-reveal-ports! enhanced |
| 8 | Channel type mismatch at boundary | DONE | Agent D, check-port-bindings! tightened |
| 9 | Multi-file elaboration | OPEN | Phase 1 done (module-cache); Phases 2-5 remain |
| 10 | Function calls in synthesis | DONE | Agent D, synth-rtl.scm Phase A |
| 11 | type-check-chp! send dispatch gap | OPEN | Send truncation check in code but seq recursion doesn't fire for all CHP structures |

### P2 — Minor / convenience (5 total: 1 open, 3 done, 1 deferred)

| # | Issue | Status | Notes |
|---|-------|--------|-------|
| 12 | Send/recv direction at usage | DONE | Added in P0 check pass |
| 13 | Recursive procedure detection | DEFERRED | Low priority |
| 14 | Output-param exact type enforcement | DONE | Decided: subtype is correct |
| 15 | Range check for non-const init exprs | DONE | Agent A |
| 20 | Branded keyword limbo | DONE | Removed from docs, already absent from parser |

### Synthesis issues (3 open)

| # | Issue | Status | Notes |
|---|-------|--------|-------|
| 16 | par composition in synth-rtl.scm | OPEN | Phase B target |
| 17 | Communication in selection guards | OPEN | Phase A remainder |
| 18 | Qualified constant access (SHA256Types.K0) | OPEN | Pre-existing; constant folding needed |

### Proof / formal issues (2 open)

| # | Issue | Status | Notes |
|---|-------|--------|-------|
| 19 | MipsPipelineRefinement: 8 sorry | OPEN | Burch-Dill proof obligations |
| 21 | SlackElasticityReal: 5 sorry | OPEN | General n-process case |

## Totals

| Category | Open | Done | Deferred |
|----------|------|------|----------|
| P0 | 0 | 3 | 0 |
| P1 | 2 | 6 | 0 |
| P2 | 1 | 3 | 1 |
| Synthesis | 3 | 0 | 0 |
| Proof | 2 | 0 | 0 |
| **Total** | **8** | **12** | **1** |

## Stale Entries

None. All DONE items have corresponding commits or code changes
verifiable in the codebase.

## New Issues Noticed

1. **#11 (NEW, P1)**: The `type-check-chp!` send handler does not
   fire for all CHP body structures. The `(seq)` case recursion
   appears correct but the send check at line 2061 is never reached
   for some test files. Root cause unknown — may be a `case`/symbol
   matching issue in mscheme.

2. **#18 (NEW, P2)**: Qualified constant access in synthesis
   (`SHA256Types.K0`) emits as an SV identifier instead of a numeric
   literal. Needs constant folding at the synthesis level.

## Current P0/P1/P2 Gap Status

**P0: All clear.** The three silent-correctness bugs (bits→nat
coercion, signed/unsigned comparison, bit-range bounds) are all
addressed.

**P1: Two open.** Multi-file elaboration (Phase 1 done, needs
Phases 2-5) and the type-checker send-dispatch gap.

**P2: One open** (recursive procedure detection, deferred).

**Synthesis: Three open.** Parallel composition, comm-in-guards,
and qualified constant access. These are Phase A/B items from the
synthesis plan.

**Proofs: Two open.** The 8 sorry obligations in MipsPipelineRefinement
and 5 in SlackElasticityReal are known proof engineering targets.
