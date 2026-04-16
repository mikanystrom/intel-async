# Task 4 — meta-language comparative study

**Status:** brief written, example stubs exist, LaTeX document
not yet started. Clean hand-off to a fresh agent.

## What's there

- `doc/csp/metalang-study-brief.md` — detailed research brief
  (374 lines) for a follow-up Claude to produce the study.
  Everything an agent needs: the four candidates, required
  reading per candidate, evaluation criteria C1–C8, document
  outline (~30 pages, 8 sections), deliverables, scope
  boundaries, process notes.
- `doc/csp/metalang-examples/` — stub examples of a 2-stage
  pipeline in all four candidate languages:
  - `pipeline.cast` (Caltech Asynchronous Tools)
  - `pipeline.act` (Manohar/Yale ACT)
  - `pipeline.joyce` (Brinch Hansen's Joyce)
  - `Pipeline.lean` (Lean-native deep embedding)

  These were started but haven't been verified against grammars
  or compilers — the brief explicitly says examples should be
  "verifiably copied from runnable files (at least syntactically)."

## What's not there

- `doc/csp/metalang-study.tex` — the 30-page deliverable.
- Update to `decomposition-plan.tex` §12.4 pointing at the
  completed study and the chosen recommendation.

## The four candidates

1. **CAST** — existing Fulcrum meta-language (walled garden)
2. **ACT** — Manohar's Yale language (external community)
3. **Joyce-inspired new language** — design from scratch
4. **Lean-native** — CHP programs as Lean terms

## How to resume

This is designed as a clean agent hand-off. To kick it off:

```
Agent: general-purpose (or a fresh Explore → write → simplify chain)
Prompt: read doc/csp/metalang-study-brief.md and execute it.
        Do the required reading before writing. Build the PDF
        frequently. Don't exceed ~35 pages.
```

Before launching, decide:

- **Scope budget.** The brief says "take the time to read the
  sources properly" — realistically this is many hours of agent
  work. If you want a faster draft, tell the agent to skip the
  deeper reading for ACT/Joyce and rely on secondary sources.
- **Opinions to share up front.** Brief §"Known unknowns" asks
  whether you have a preferred candidate. The parent plan
  "leans toward CAST"; the brief asks if that's your view or
  just the author's initial reaction. Answering this before the
  agent starts saves a round-trip.
- **CAST Java sources.** The brief says to search for them and
  ask if not found. You may already know where they live
  (Caltech archives, Fulcrum internal, archive.org…).

## Interaction with Task 3

If Task 3's new "Additional Research Topics" section renumbers
things, the brief's reference to "`decomposition-plan.pdf`
Section 12.4" may be wrong when the agent reads it. Consider
updating the brief's section reference before launching Task 4.
