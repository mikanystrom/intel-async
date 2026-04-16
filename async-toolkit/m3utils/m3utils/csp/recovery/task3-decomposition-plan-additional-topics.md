# Task 3 — decomposition-plan.tex: "Additional Research Topics"

**Status:** ~329 lines added, uncommitted.
**File:** `doc/csp/decomposition-plan.tex`.

## What's new

A new `\section{Additional Research Topics}` appended after the
existing body (around line 2059 of the working tree). Four
subsections for open questions that the plan must address but
doesn't yet commit on.

Subsections visible so far:

1. **§ Observable vs. Non-Observable Side Effects (print)** —
   distinguishes "ghost prints" (debug, non-observable, generate
   τ actions) from "observable prints" (part of spec, writes to
   a distinguished `stdout` channel). Proposes a syntactic
   marker (`print_debug` / `@ghost print`). Open question: how
   to classify prints in the *existing* codebase, since CAST may
   not distinguish simulation-only vs. synthesizable contexts.

2. **§ Ghost Variables and Ghost State** — header read, body
   not yet reviewed. This is the classic ghost-state treatment
   (variables that exist for proofs but have no runtime effect).

3. + 4. — two more subsections in the 329 added lines, not yet
   read. Probably among the candidates hinted at elsewhere:
   shared-variable semantics, probe semantics, compound
   statement ordering, time/delay semantics, or fairness.

## TODO

1. Read the full 329-line addition end-to-end, confirm it hangs
   together.
2. Check that `\label`s used (`sec:additional`, `sec:prints`,
   `sec:ghost`, …) don't collide with existing labels and are
   cross-referenced somewhere useful (probably §12 of the plan,
   which was where additional-topics items were supposed to
   live per the metalang brief).
3. `cd doc/csp && pdflatex decomposition-plan` (or whatever the
   existing build recipe is) — confirm it still builds cleanly
   and the page count hasn't exploded beyond reason (was 38
   pages at last commit `8d1910092`).
4. Commit. Commit message style from recent history:
   `decomposition-plan: add "additional research topics"
   section on ghost state and observable prints` or similar.

## Interaction with Task 4

The metalang-study brief (Task 4) references
`decomposition-plan.pdf` §12.4 as the motivation. Make sure the
new "Additional Research Topics" §12 (or wherever it lands)
doesn't clash with §12.4 numbering — if it's a new §13, fine;
if it replaces the old §12, the brief's section reference needs
updating.
