# Validation of Agent D's Recent Work

**Reviewer**: Agent C
**Date**: 2026-04-13
**Commits validated**: `844ba9402` (marked-graph IR study), `52a7e12be` (ISSUES.md)

---

## 1. Marked-Graph IR Study

**File**: `cast3/doc/marked-graph-ir-study.tex` (667 lines, 10 pages)

### Build: PASS

PDF builds with 0 errors, 10 pages. Hyperref is active (clickable TOC, cross-references).

### Section-by-Section Review

**§1 Motivation**: PASS. The serialization-introduces-deadlock observation is correct and well-illustrated. The parallel-send example where wrong serialization order deadlocks is the canonical case from Martin's work.

**§2 Formalism**: PASS with one note.
- Petri net definition is standard (Murata 1989 formulation).
- Marked graph definition (Def 2) is correct: every place has exactly one input and one output transition.
- Firing rule (Def 3) is correct.
- Rank theorem (Thm 1): Stated correctly. The attribution to "Commery-Hujsa" is unusual — this result is typically attributed to Murata (1989) or Commoner (1971). The content is correct regardless of attribution.
- Reversibility equivalence for live bounded marked graphs: correct.

**§3 CHP to Marked Graph**: PASS with one important caveat.
- Sequential composition: correct (linear chain).
- Parallel composition: correct (fork/join structure).
- Channel rendezvous: correct (shared place between sender and receiver transitions).
- Loop: correct (back-edge with initial token).
- **Selection**: The study correctly identifies that selection breaks the pure-marked-graph restriction. The proposed treatment (model selection as a single transition) is a reasonable approximation. However, the study should explicitly state the limitation: this works only when all branches have the SAME latency. If branch A takes 2 cycles and branch B takes 1, modeling as a single transition with worst-case latency is safe but pessimistic. D acknowledges this in §10 Open Questions item 1 — adequate.

**§4 Scheduling**: PASS.
- ASAP algorithm is correct: topological order, assign each transition to max(predecessors) + 1.
- Batching (same-cycle transitions in one `always_comb`) is the right approach.
- Resource constraints: correctly modeled as additional arcs.

**§5 Deadlock-Freedom Check**: PASS.
- Liveness criterion (every directed circuit has >= 1 token) is the standard result for marked graphs.
- Algorithm (enumerate circuits, sum tokens) is correct.
- The observation that scheduling can break liveness by removing tokens is correct and important.
- Environment modeling: correctly identified as necessary.

**§6 RTL Emission**: PASS.
- Enable equations are correct.
- Token register update rules are correct (set/reset by source/destination firing).
- Skid buffer analysis via marked graph is a good insight.

**§7 Annotations**: PASS. The four proposed annotations (`schedule_together`, `insert_skid`, `max_cycles`, `serialize`) are well-chosen and practical.

**§8 Proof Framework**: PASS. The two-step refinement (CHP → marked graph → RTL) via Galois connection composition is the right architecture.

**§9 Tool Architecture**: PASS. The estimated 5-6 weeks is plausible for the described scope.

**§10 Worked Example**: PASS.
- MiniMIPS Fetch stage CHP is correctly quoted.
- Dependency analysis is correct.
- ASAP schedule (3 cycles) is correct: cycle 0 = LoadAddr, cycle 1 = LoadData, cycle 2 = pc update + FD_pc + FD_instr (all three independent).
- The comparison with per-statement FSM (4+ cycles) demonstrates the value clearly.
- Liveness analysis of the back-edge circuit is correct.

### Technical Corrections

1. **Thm 1 attribution**: "Commery-Hujsa rank theorem" should cite Commoner (1971) or Murata (1989) for the standard liveness result on marked graphs. "Commery-Hujsa" may refer to a more recent treatment but the result itself is classical.

2. **§3.5 Selection**: The claim "CHP selections are deterministic (at most one guard is true)" is incomplete. Nondeterministic selections (`[ g1 -> S1 : g2 -> S2 ]` with colon separator) allow multiple guards to be true simultaneously. The marked-graph model should note this: the single-transition approximation is sound for deterministic selections only. For nondeterministic selections, the scheduler must handle any branch.

3. **§4.2 ASAP formula**: The formula `cycle(t) = max_{p in pre(t)} (cycle(src(p)) + 1)` assumes unit latency. For operations with non-unit latency (e.g., a multiplier that takes 3 cycles), the formula should be `cycle(src(p)) + latency(src(p))`. D should note this generalization.

4. **§10 item 6**: "Lines's thesis (not available)" — Andrew Lines's MS thesis is available through Caltech's library. The correct title is "Pipelined Asynchronous Circuits" (Caltech CS-TR-98-02, 1998).

### Overall Assessment: PASS

The study is technically sound, well-structured, and covers the right material. The four corrections above are minor. The study correctly identifies the core problem (serialization introduces deadlock) and proposes the right solution (marked-graph IR with polynomial-time liveness checking).

---

## 2. ISSUES.md Validation

### Summary Table: PASS

| Category | Claimed Open | Claimed Done | Actual |
|----------|-------------|-------------|--------|
| P0 | 0 | 3 | Matches |
| P1 | 3 | 6 | Matches |
| P2 | 1 | 4 | Matches |
| Synthesis | 7 | 3 | Matches |
| Lean/Proof | 5 | 2 | Matches |
| Ghost | 1 | 1 | Matches |
| Infra | 2 | 1 | Matches |
| **Total** | **19** | **20** | **Correct** |

### DONE Items Spot-Check

| # | Issue | Verified? | Evidence |
|---|-------|-----------|----------|
| 1 | bits-to-nat coercion | PASS | 2 "ring type" warnings in elaborate.scm |
| 7 | Reveal port mismatch | PASS | check-reveal-ports! function exists |
| 19 | Simple par composition | PASS | 9 par-related references in synth-rtl.scm |
| 35 | Ghost seq/set Lean | PASS | seqType in Syntax.lean |
| 37 | Ghost seq/set interp | PASS | ghost-builtin in interp.scm |

### OPEN Items Spot-Check

| # | Issue | Verified Open? | Evidence |
|---|-------|---------------|----------|
| 9 | Multi-file elab | YES | 7 dirs in tests/multifile/ but elaboration not fully integrated |
| 25 | Marked-graph IR | YES | Study exists, no implementation code |
| 30 | MipsPipelineRefinement sorry | YES | 6 sorry markers in code (D claims 8; actual is 5-6 in code excluding comments) |
| 38 | Ghost maps | YES | 0 references to map-type in types.scm |
| 42 | Multi-file test suite | YES | 45 .cast3 files in tests/multifile/ but no automated runner |

### Sorry Count Discrepancy

ISSUES.md #30 claims "8 sorry" in MipsPipelineRefinement.lean. Actual count:
- `grep -c '\bsorry\b' MipsPipelineRefinement.lean` = 6 (including comments)
- Code-only sorry (excluding comments): 5
- Lean build sorry warnings: varies by version (some sorry are inside definitions that produce multiple warnings)

The discrepancy is minor — the number has changed as D worked on the proofs. Suggest updating to match current state.

### Missing Items

Items that should be tracked but are absent from ISSUES.md:

1. **CHP-block traversal gap** (#10 partially covers this): tc-assign!, tc-send!, tc-recv! are not reached for all CHP structures due to how chp-block/seq recursion works. This is a systemic issue that blocks multiple semantic checks.

2. **FPU demonstrator**: Mentioned in the ghost-language study as motivation but not tracked.

3. **Lean `lake build` regressions**: New generated files (MipsSeq_Step.lean, MipsPipe_Steps.lean) contain sorry markers but are not tracked in the issue list.

4. **Extract-sv-lean.scm template drift**: The anonymous `{...}` syntax fix was applied to generated files but the template fix needs verification that it produces correct output on re-extraction.

### Design Studies Table: PASS

All 11 listed documents exist. Two corrections:
- `multi-level-design-review.tex` is listed but the actual file is `multi-level-design-review.md` (markdown, not TeX).
- `chp-transformations-unified.tex` is attributed to C but was a collaborative effort (C wrote soundness, D wrote proofs, B wrote catalog).

---

## 3. Cross-Checks

| Check | Result |
|-------|--------|
| Regression gate | PASS |
| Lean `lake build` | Build completed successfully |
| Sorry count (code-only) | 5 in MipsPipelineRefinement.lean |
| MiniMIPS hex tests | Not re-run (not in scope) |

---

## Summary

| Deliverable | Verdict |
|------------|---------|
| Marked-graph IR study | **PASS** (4 minor corrections) |
| ISSUES.md | **PASS** (sorry count slightly off, 4 missing items) |
| Cross-check | **PASS** |
