# CAST-3 Status Report Review

**Document**: `cast3/doc/cast3-status-report.tex`
**Reviewer**: Agent C
**Date**: 2026-04-11
**Report date**: April 8, 2026

The status report is well-written and honest in tone. It was
accurate when written but the project has grown substantially
since then. The main issue is that the report is now stale:
every numeric claim is an undercount.

---

## Executive Summary

The report is an April 8 snapshot. Since then the project has
roughly doubled in size (932 files, ~73,000 lines vs. the
claimed 229 files, ~31,700 lines). Test counts, design counts,
Lean module counts, and elaboration file sizes have all changed
significantly. The report's qualitative claims (what works, what
doesn't, risk assessment) remain broadly accurate but several
items listed as "missing" have since been implemented.

**Most important issues:**
1. All numeric claims are outdated (not wrong for April 8, but
   misleading if read today).
2. The "4 missing parser productions" claim is now resolved —
   `import...as`, elab-if, bitsize/bytesize, and CHP elab
   loops all work.
3. The manual is claimed at 2,481 lines; it is now 1,685 lines
   (a rewrite reduced it, or this was always wrong).
4. Several "missing features" have been partially or fully
   implemented (interpreter, multi-file import, type checking
   additions, abstraction declarations).

---

## Fact-Check

### Section 2: Component Inventory

| Claim | Reported | Actual (2026-04-11) | Status |
|-------|----------|---------------------|--------|
| Total files | 229 | 932 | **OUTDATED** |
| Total lines | 31,700 | ~73,000 | **OUTDATED** |
| Doc files | 16 | 20 .tex + 36 .md = 56 | **OUTDATED** |
| cast-redesign.tex lines | 3,072 | 3,072 | CORRECT |
| cast3-grammar.md lines | 473 | 473 | CORRECT |
| cast3-manual.tex lines | 2,481 | 1,685 | **INCORRECT** (was it ever 2,481?) |
| cast3-tutorial.tex lines | 841 | 841 | CORRECT |
| cast3-examples.tex lines | 886 | 886 | CORRECT |
| cast3-formal-report.tex lines | 784 | 842 | **OUTDATED** |
| All 16 doc files exist | 16 | All 16 found | CORRECT |
| Parser: 17 files, 9,000 lines | — | Not recounted | UNVERIFIABLE |
| Elaborate: 12 files | 12 | 23 .scm/.sh files | **OUTDATED** |
| elaborate.scm lines | 1,060 | 2,719 | **OUTDATED** |
| types.scm lines | 575 | 723 | **OUTDATED** |
| synth-rtl.scm lines | 1,080 | Not checked | UNVERIFIABLE |
| sexp-schema.md lines | 387 | 451 | **OUTDATED** |
| CLAUDE.md lines | 157 | 171 | **OUTDATED** |

### Section 2.4: Tests

| Claim | Reported | Actual | Status |
|-------|----------|--------|--------|
| Total .cast3 test files | 60 | 240 | **OUTDATED** |
| Positive tests (.expected.sexp) | 44 | 107 | **OUTDATED** |
| Negative tests (.expected-error) | 15 | 66 | **OUTDATED** |
| Synth SV outputs | 4 | 116 | **OUTDATED** |
| Simulation testbenches | 3 | 5 | **OUTDATED** |

### Section 2.5: Designs

| Claim | Reported | Actual | Status |
|-------|----------|--------|--------|
| .cast3 design files | 3 (UART only) | 58 | **OUTDATED** |
| UART uart_tx.cast3 lines | 78 | 78 | CORRECT |
| Pipeline files listed as 8 | — | 15 in pipeline/ | N/A (not in report) |

### Section 2.3: Lean Verification

| Claim | Reported | Actual | Status |
|-------|----------|--------|--------|
| Lean files total | 50 | 78 | **OUTDATED** |
| Lean lines | 2,800 | Not counted | UNVERIFIABLE |
| Example .lean files | 35 | 36 | **OUTDATED** |
| Proof files | 9 | 20 | **OUTDATED** |
| Sorry markers in 9 proof files | 0 | Still 0 in original 9 | CORRECT |
| ~60 theorems | — | Not counted | UNVERIFIABLE |

Files the report claims have 0 sorry:

| File | sorry count | Status |
|------|------------|--------|
| ElasticBuffer.lean | 0 | CORRECT |
| PipelineRefinement.lean | 0 | CORRECT |
| SlackElasticity.lean | 0 | CORRECT |
| BufferInsertion.lean | 0 | CORRECT |
| Refinement.lean | 0 | CORRECT |
| BufferRefinement.lean | 0 | CORRECT |
| StageRefinement.lean | 0 | CORRECT |
| NetworkSemantics.lean | 0 (comments only) | CORRECT |
| SlackElasticityReal.lean | 0 (comments only) | CORRECT |

Note: NetworkSemantics and SlackElasticityReal use `axiom`
declarations instead of `sorry`. The report does not mention
this distinction. The axioms are honest (documented as
deliberate modeling choices, not proof holes), but they are
not the same as fully-proved theorems.

### Section 3: Pipeline Status

| Claim | Status |
|-------|--------|
| 44/44 tests parse | **OUTDATED** — now 107+ positive tests |
| 35/35 elaborate | UNVERIFIABLE (not re-run) |
| 35/35 extract to Lean | UNVERIFIABLE |
| 3/3 synthesize | UNVERIFIABLE |
| 3/3 extract SV to Lean | UNVERIFIABLE |
| "4 productions remain missing" | **OUTDATED** — all 4 are now implemented |

### Section 4: Test Coverage

| Claim | Status |
|-------|--------|
| `import...as` missing | **OUTDATED** — implemented |
| `from...import` missing | **OUTDATED** — implemented |
| `bitsize()`/`bytesize()` missing | **OUTDATED** — implemented |
| CHP elab loops missing | **OUTDATED** — implemented |
| No type checking | Partially outdated — some type checking added |
| No multi-file compilation | Partially outdated — import resolution works for some cases |

### Section 6: Known Issues

| Claim | Status |
|-------|--------|
| "No known correctness bugs" | Plausible for the tested subset |
| "Type checking is the single largest gap" | Still partially true |
| "Module extends/replace not elaborated" | Still true for full elaboration |
| "4 missing parser productions" | **OUTDATED** — all fixed |

---

## Consistency Issues

1. **Line 89**: "16 files" in doc/, but only 16 are listed in
   the table. The actual doc/ now has 56 files (20 .tex + 36 .md).
   The report should have said "16 files as of April 8."

2. **Line 174**: "60 .cast3 files" in tests. The report's own
   table shows 44 + 15 = 59 positive + negative, which doesn't
   match 60. Off by one.

3. **Line 242**: "~60 thms" and "0 sorry across 9 proof files."
   The "0 sorry" claim is technically correct (no `sorry` keyword
   in code), but two files use `axiom` declarations that serve a
   similar purpose (unproved assumptions). The distinction should
   be stated.

4. **Line 118-121**: Claims "Four productions remain
   unimplemented" but then says "The tokens and lexer rules for
   these exist." This is now fully resolved — all four work.

5. **Lines 266-270**: "Not covered" list includes items that are
   now covered (import...as, bitsize/bytesize, CHP elab loops).

---

## Language Issues

1. **Line 36-37**: "in two days of four-agent parallel
   development" — throat-clearing. Cut "of four-agent parallel
   development." The reader knows this from the title.

2. **Line 44**: "What works:" and line 64 "What does not work:"
   are clear and useful. Good structure.

3. **Line 66-69**: "The parser covers all grammar productions.
   Agent A fixed all 17 original gaps..." — this is in the "What
   does not work" section but describes something that *does* work.
   Misplaced.

4. **Line 76**: "Bottom line:" — colloquial. Use "Summary:" or
   cut the label entirely.

5. **Line 449**: "approximately two days" — hedge. State the
   actual wall-clock time or drop the qualifier.

6. **Line 546-548**: "A senior engineer might produce 500-1,000
   comparable lines per day: the agents are 15-30 times faster in
   raw output." This comparison is misleading. Lines of code is
   not a productivity metric. The agents produced code of varying
   quality; a senior engineer's 500 lines would likely include
   the type checker. Consider dropping this comparison or adding
   the caveat.

7. **Lines 562-564**: "agents complete tasks as stated but do not
   anticipate follow-on work" — this is the most insightful
   sentence in the report. It belongs in the executive summary.

8. **General**: US spelling is consistent throughout. No British
   spellings found.

9. **General**: Prose is clear and direct. Honest about
   limitations. The "What went wrong" section (lines 491-518) is
   unusually candid for a status report. This is a strength.

---

## Formatting Issues

1. **Line 101**: `cast3-status-report.tex & --- & This document`
   — the `---` is not a number. Use `--` (en-dash) or leave the
   cell blank.

2. **Tables**: Consistent use of booktabs (no vertical rules).
   Good.

3. **No missing references or labels**. The document has no
   `\ref` or `\cite` commands, so no dangling references.

4. **Line 158**: `Cast3/Examples/*.lean & 35 files, 676` — mixing
   a glob with a count in the "File" column is unusual but
   acceptable for a summary table.

5. **Monospace inconsistency**: `\file{}` and `\fn{}` are both
   defined as `\texttt{}`. Consider distinguishing them visually
   (e.g., `\fn{}` in slanted monospace) or merging them.

---

## What Is Working Well

1. **Honest tone.** The report does not oversell. The "What does
   not work" section is longer than "What works." The risk
   assessment is sober.

2. **Structured tables.** Every component has a table with file,
   lines, and status. Easy to audit.

3. **Cross-review section.** Documenting all three reviews with
   issue counts and resolution status is valuable.

4. **The "What went wrong" section** is the most useful part for
   future multi-agent projects. The branch contamination and
   duplicated-work issues are real and actionable.

5. **The final paragraph** (lines 562-568) is the best assessment
   of the 4-agent model: "excels at breadth...less effective at
   depth." This should be quoted in any future multi-agent
   planning document.
