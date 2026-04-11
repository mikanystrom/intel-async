# CAST-3 Status Report Review (April 10 Edition)

**Document**: `cast3/doc/cast3-status-20260410.tex`
**Reviewer**: Agent C
**Review date**: 2026-04-11

---

## Executive Summary

The report is well-structured and mostly accurate. Of ~30
verifiable claims, 22 are correct, 3 are slightly off, and 6
documents listed in the inventory do not exist under the given
filenames. The most significant error is the test count: the
report claims 300 parser/elaborator tests but only 240 `.cast3`
files exist in `cast3/tests/`. The hex file count (7) also
understates reality (13 hex files exist, though only 7 are the
original hand-written tests — the others are compiled C programs
and data segments added later).

The writing is clean and direct. No overselling. The closing
paragraph is honest about remaining work.

---

## Fact-Check

### Section 2: Component Status Table

| Claim | Actual | Status |
|-------|--------|--------|
| "300 test inputs, full grammar accepted" | 240 `.cast3` in `tests/` | **INCORRECT** — 240, not 300 |
| "31 interp tests" | 31 `.cast3` in `tests/interp/` | CORRECT |
| "27 ops tests" | 27 `.cast3` in `tests/ops/` | CORRECT |
| "7 MIPS hex tests" | 13 `.hex` in `tests/interp/hex/` | **INCORRECT** — 13 hex files, though 6 are data segments or compiled-C additions; the 7 hand-written tests that "pass" are correct |
| "19 proof modules" | 20 `.lean` in `Proofs/` | **INCORRECT** — 20 files (CounterRefinement.lean, GCDRefinement.lean, SHA256Refinement.lean, SHA256Spec.lean not listed) |
| "sorry markers in 8" | 8 files contain sorry in code | CORRECT (see below) |
| "58 design files" | 58 `.cast3` in `designs/` | CORRECT |
| "14 generated Lean files" | 14 `.lean` in `Generated/` | CORRECT |

### Section 3: MiniMIPS Milestone

| Claim | Status |
|-------|--------|
| 8 pipeline files listed | All 8 FOUND | CORRECT |
| "1168 instructions in 120 seconds" | Matches commit `80e9d889d` message | CORRECT (plausible, not re-run) |
| "seven-process pipelined MiniMIPS" | 8 files = 5 pipeline stages + regfile + datamem + top = 7 processes + 1 top | CORRECT |
| "count10 trace through the seven-process composition" | Consistent with commit history | UNVERIFIABLE (not re-run) |

### Section 5: Lean Proof Library

The report lists 13 modules. Actual Proofs/ has 20 `.lean` files.
Seven are not listed:

- `CounterRefinement.lean` — exists, clean
- `GCDRefinement.lean` — exists, clean
- `SHA256Refinement.lean` — exists, clean
- `SHA256Spec.lean` — exists, clean
- `ElasticBuffer.lean` — exists, clean
- `BufferInsertion.lean` — exists, clean
- `StageRefinement.lean` — exists, clean

Sorry marker verification (8 claimed):

| Module | Report says sorry? | Actual sorry count | Status |
|--------|-------------------|-------------------|--------|
| Compositional | yes | 1 | CORRECT |
| PipelineDecomposition | yes | 1 | CORRECT |
| SlackElasticityReal | yes | 5 | CORRECT |
| NetworkSemantics | yes | 2 | CORRECT |
| MipsPipelineRefinement | yes | 8 | CORRECT |
| FPConvertSpec | yes | 1 | CORRECT |
| BrentKungSpec | yes | 1 | CORRECT |
| Test/AbstractionDemo | yes | 1 | CORRECT |

All 8 sorry claims verified. The 12 unlisted modules are all
sorry-free.

Note: the earlier status report (April 8) claimed
NetworkSemantics and SlackElasticityReal had 0 sorry.
Something changed between April 8 and April 10 — either
those files were modified, or the earlier report was wrong.
The April 10 report is correct for the current state.

### Section 8: Document Inventory (26 listed)

| Document | Status |
|----------|--------|
| cast-redesign.tex | FOUND |
| cast3-examples.tex | FOUND |
| cast3-manual.tex | FOUND |
| cast3-tutorial.tex | FOUND |
| cast3-master.tex | FOUND |
| cast3-part1-language.tex | FOUND |
| cast3-part2-vision.tex | FOUND |
| cast3-comparison.tex | FOUND |
| cast3-formal-report.tex | FOUND |
| cast3-status-report.tex | FOUND |
| cast3-project-plan.tex | FOUND |
| cast3-synthesis.tex | **MISSING** |
| cast-implementation-plan.tex | FOUND |
| comparative-study.tex | **MISSING** (exists as `cast3-comparison.tex`) |
| multi-level-design-study.tex | FOUND |
| multi-level-representation-plan.tex | **MISSING** as .tex (exists as `.md`) |
| multiphase-clocking-research.tex | FOUND |
| channel-refinement-issue.tex | **MISSING** |
| minimips-port-report.tex | FOUND |
| transformation-literature-review.tex | FOUND |
| chp-transformation-catalog.tex | FOUND |
| chp-transformation-soundness.tex | FOUND |
| chp-transformation-proofs.tex | FOUND |
| chp-transformations-unified.tex | FOUND |
| agent-orchestration-report.tex | **MISSING** |
| rework-plan-20260409.tex | **MISSING** |

**6 of 26 documents do not exist** under the listed filenames.
Two are name mismatches (`comparative-study.tex` is actually
`cast3-comparison.tex`; `multi-level-representation-plan.tex`
is actually `.md`). Four appear to not exist at all
(`cast3-synthesis.tex`, `channel-refinement-issue.tex`,
`agent-orchestration-report.tex`, `rework-plan-20260409.tex`).

### Section 9: Source Code Metrics

| Claim | Actual | Status |
|-------|--------|--------|
| elaborate.scm: 2719 lines | 2719 | CORRECT |
| interp.scm: 2570 lines | 2567 | **INCORRECT** — 2567, not 2570 (3 lines off, likely due to the backslash-n fix) |

### Section 10: Recent Commits

All 14 listed commit hashes verified against the repository.
Every hash resolves and the commit messages match the report.
CORRECT.

---

## Consistency Issues

1. **Test count discrepancy (Section 2 vs Section 3).**
   Section 2 claims "300 test inputs." Section 3 breaks this down
   as 300 + 27 + 31 + 7 = 365 total. But only 240 `.cast3` files
   exist in `tests/`. Even counting `.expected.sexp` (107) and
   `.expected-error` (66) alongside the `.cast3` files, the
   numbers do not reach 300. The claim may count `.expected.*`
   files as separate "test inputs," in which case
   107 + 66 + 27 + 31 = 231 matched pairs — still short of 300.

2. **Proof module count.** Section 2 says 19; Section 5 lists 13.
   Actual count is 20. Neither number is right.

3. **Hex file count.** Section 2 says 7; Section 3 names 7
   specific programs. But `tests/interp/hex/` contains 13 `.hex`
   files (the 7 hand-written programs plus count10k, count10k_data,
   count100k, count100k_data, sort, sort_data). The report should
   either say "7 hand-written tests (13 hex files total)" or list
   all 13.

4. **"sorry markers in 8."** Correct for the current state, but
   the earlier status report (April 8) claimed 0 sorry in 9
   files. The April 10 report does not explain this discrepancy.
   The difference is that new proof modules were added between
   April 8 and 10 (MipsPipelineRefinement, FPConvertSpec,
   BrentKungSpec, AbstractionDemo, etc.) and these contain sorry.

---

## Language Issues

1. **Line 33-35**: "executing 1168 instructions across 74,000+
   rendezvous events in 120 seconds" — good, specific, verifiable.

2. **Line 51**: "300 test inputs, full grammar accepted" — the
   "full grammar accepted" clause is ambiguous. Does it mean the
   parser accepts the full grammar (all productions implemented)?
   Or that all 300 tests parse? The former is a stronger claim
   and should be stated clearly if intended.

3. **Lines 114-116**: The `abstraction` syntax example uses
   `\ldots` in a listing, which may render oddly depending on
   the listings package configuration. Consider using `...`
   instead.

4. **Line 188**: "the 'cache something' book" — unclear
   reference. The parenthetical "(the 'cache something' book)"
   reads as a personal note. Either give the full title or drop
   the parenthetical.

5. **Line 188**: "obtained as DjVu, converted to PDF" — this
   detail is unnecessary in a status report. Cut it.

6. **Line 313**: "The trinity (CAST-3, CHP-3, CDB-3)" —
   "trinity" has religious connotations. Use "the three
   components" or just name them.

7. **General**: US spelling used consistently. Prose is clean and
   economical. No throat-clearing. The closing paragraph is the
   right length and tone.

---

## Formatting Issues

1. **Line 239**: `multi-level-representation-plan.tex` listed but
   the file is `.md`. The table should use the correct extension.

2. **Section 10**: The commit listing uses `verbatim` environment.
   This is fine but the lines are long and may overflow the text
   width on narrower margins.

3. **Tables**: Consistent booktabs usage, no vertical rules. Good.

4. **No `\ref` or `\cite` commands** — the document is
   self-contained. No dangling references.

5. **Line 98-99**: Long filenames in the pipeline list would
   benefit from a table rather than an itemize, matching the style
   used elsewhere in the document.

---

## What Is Working Well

1. **Specific numbers.** The report gives concrete counts (1168
   instructions, 74,000 rendezvous, 120 seconds) rather than
   vague claims. This makes fact-checking possible.

2. **Honest assessment of gaps.** Section 10 (Open Priorities)
   leads with the hardest problem (discharging sorry markers in
   the MIPS pipeline proof). The list is ordered by importance,
   not by ease.

3. **Commit history.** Section 11 lists 14 recent commits with
   hashes. All verified. This grounds the report in the actual
   work product.

4. **Structure.** Each section is self-contained. A reader can
   skip to any section and get the relevant status without reading
   the rest.

5. **The closing paragraph** is honest: "pulling the formal layer
   up to the level of the implementation layer" correctly
   identifies the main remaining challenge.
