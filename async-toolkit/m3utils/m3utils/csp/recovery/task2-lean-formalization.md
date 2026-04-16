# Task 2 — Lean 4 formalization of Fulcrum CSP

**Status:** scaffolding in place, untracked, not yet committed.
**Location:** `formal/` (new Lake project).

## What exists

Fresh Lake project — `lakefile.lean`, `lean-toolchain`,
`lake-manifest.json`, `.lake/`. Core library under
`formal/FulcrumCSP/`:

- `Syntax.lean` — Abstract syntax, parameterized by value type
  `V`. Core constructs: channel ids, send/receive/probe,
  sequential/parallel composition, guarded selection,
  repetition. Mirrors `cspgrammar/src/`. The `V` parameter lets
  us instantiate concretely for `native_decide` on control
  skeletons AND run parametric proofs over arbitrary data widths.
- `Semantics.lean` — operational semantics.
- `Trace.lean` — trace semantics.
- `LTS.lean` — labelled transition systems (per-process).
- `Simulation.lean` — forward simulation (the refinement
  relation used by the decomposition framework).
- `Transform/Project.lean` — projection transformation.
- `Transform/Reorder.lean` — reordering transformation.

## Context

This implements Approach 2 from the formal-verification plan
(native LTS explorer, not CSPM translation, not SAT/BDD). See
`doc/csp/decomposition-plan.tex` §3 (Semantic Model), §7 (Proof
Architecture), §8 (Martin Flow). The MEMORY notes "4 phases —
(1) per-process LTS extraction, (2) product composition +
deadlock checking, (3) state-space reduction (POR, symmetry,
data abstraction), (4) livelock + refinement checking."

The two `Transform/` files are the first concrete transformation
proofs in the DAG.

## TODO to find out where we actually were

1. `cd formal && lake build` — see what compiles, what has
   `sorry`s, what's broken. This tells you the true state
   better than reading the files.
2. Skim each file in dependency order: `Syntax → Semantics →
   Trace → LTS → Simulation → Transform/{Project,Reorder}`.
   Note the `sorry` locations.
3. Decide whether the immediate next step is:
   - Closing `sorry`s in one of the Transform files, or
   - Filling out more of the core (e.g., `LTS.lean` likely
     needs product composition), or
   - Adding a new transformation.

## Housekeeping

- Nothing in `formal/` is committed yet. `.lake/` must be
  gitignored. Add a `.gitignore` entry when committing.
- Copyright header in `Syntax.lean` says "Copyright (c) 2026
  Intel Corporation. All rights reserved. SPDX-License-Identifier:
  Apache-2.0" — matches repo license, good.
- First commit should probably land the lakefile, toolchain,
  manifest, and all `.lean` files in one go so the build is
  reproducible from history.
