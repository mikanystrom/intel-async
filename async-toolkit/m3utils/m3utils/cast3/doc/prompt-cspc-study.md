# Prompt: cspc Compiler Study (Phase 0)

Use when an agent is free. This is a STUDY task — no code
changes, just analysis and a report.

---

```
You are studying the cspc compiler for a port to CHP-3.

Your repo is at /Users/cast3dev/repo/.

First: git fetch origin && git merge origin/csp-decomposition

Read the ENTIRE cspc codebase:
  /Users/cast3dev/repo/async-toolkit/m3utils/m3utils/csp/src/

Key files to study (in approximate execution order):
  setup.scm — initialization, module loading
  driver.scm — high-level driver (loaddata!, compile!, do-m3!)
  cspc.scm — main compiler orchestrator
  convert.scm — S-expression to CspAst conversion
  clarify.scm — AST normalization
  functions.scm — function analysis
  structs.scm — structure handling
  type.scm — type inference and checking
  inline.scm — function inlining
  handle-assign.scm — assignment handling
  vars.scm — variable liveness
  symtab.scm — symbol table
  loops.scm — loop transformations
  blocking.scm — blocking analysis
  comms.scm — communication patterns
  fold-constants.scm — constant folding
  simplify.scm — simplification
  dead.scm — dead code elimination
  selection.scm — selection optimization
  codegen.scm — code generation framework
  codegen-m3.scm — Modula-3 code generator (~127K, largest file)
  ports.scm — port analysis
  pack.scm — data packing
  visit.scm — AST visitor pattern

Also read:
  /Users/cast3dev/repo/async-toolkit/m3utils/m3utils/csp/cspgrammar/src/ — the CspAst types
  /Users/cast3dev/repo/async-toolkit/m3utils/m3utils/csp/cspsimlib/src/ — the simulation runtime

And understand the CHP-3 deltas:
  /Users/cast3dev/repo/async-toolkit/m3utils/m3utils/cast3/doc/cast3-grammar.md
  /Users/cast3dev/repo/async-toolkit/m3utils/m3utils/cast3/contracts/sexp-schema.md

Write your report at:
  /Users/cast3dev/repo/async-toolkit/m3utils/m3utils/cast3/doc/cspc-port-study.tex

Structure:

1. Executive summary — is the port feasible? How big is it?

2. Pass inventory — for each of the 53 .scm files:
   - What it does (one sentence)
   - Input format dependencies (does it care about S-expr shape?)
   - Type-system assumptions (int(W) unsigned? structure vs record?)
   - Assignment-operator assumptions (= vs :=?)
   - Verdict: unchanged / minor edits / major rework / rewrite

3. S-expression format gap analysis
   - Old format: ("procname" (csp FUNCS STRUCTS REFPARENTS DECLPARENTS INITS TEXT) (cellinfo ...))
   - New format: the cast3 elaborator output per sexp-schema.md
   - What matches, what doesn't, how hard is the adapter

4. CspAst type gap analysis
   - CspExpression, CspStatement, CspType — which types need new constructors for CHP-3?
   - Qualified names, ghost variables, subranges, bits vs nat

5. Code generation impact
   - codegen-m3.scm is 127K — how much of it is affected?
   - Does the runtime (cspsimlib) need changes?

6. Recommendation
   - Adapt cspc vs write translator vs fork and modify?
   - Estimated effort per approach
   - Suggested phasing

Be thorough. Read every file. This report determines the
architecture of a multi-week effort.

Copyright Mika Nystrom 2026.

Commit on your branch.
```
