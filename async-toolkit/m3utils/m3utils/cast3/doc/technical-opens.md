# Technical Opens — April 2026

Prioritized list of gaps that block real-design work.
Updated as items are resolved.

## Blocking now (agents: assign next)

### 1. Multi-file import resolution
The parser handles one file. The elaborator has no file-lookup
mechanism. `import SHA256Types` doesn't find `sha256_types.cast3`.
Every design bigger than a single file is broken: SHA-256 (3 files),
FP converter (3 files), UART (3 files), any hierarchical design.

Needs: a file-resolution strategy (search path? explicit file
mapping? m3makefile-style package list?) and elaborator support
for loading + parsing imported files on demand.

Agent: B (elaborator)

### 2. Elaborator type checking
The elaborator accepts wrong programs silently. Missing:
- Channel compatibility at subcells connection points
- Subrange enforcement (nat[0..99] := 100 should error)
- Branded type distinction (branded nat[32] ≠ branded nat[32])
- <: subtype checking (nat[0..99] <: nat[0..255] should pass;
  bits[8] <: nat[8] should fail)
- Process port compatibility in extends/replace

Agent: B (elaborator)

### 3. extends/replace elaboration
Parsed but not elaborated. fp_convert_impl extends fp_convert —
doesn't work. The optimization-as-refinement pattern depends
on this. Needs:
- Copy parent's subcells graph
- Apply each replace (check port compatibility)
- Record proof obligations for CDB-3

Agent: B (elaborator)

## Blocking specific designs

### 4. Selection in dehandshaked synthesis
GCD has [ a > b -> ... : b > a -> ... ]. SHA-256 round may
have conditionals. Does synth-rtl.scm handle selection inside
the dehandshaked FSM? The internal logic needs if/else chains.

Agent: B (synthesis)

### 5. Array types in elaboration and synthesis
SHA-256 uses array [0..63] of bits[32] for round constants.
Does the elaborator handle array types? Does the synthesis
backend emit SV arrays?

Agent: B (elaboration + synthesis)

### 6. CHP elab loops in elaboration
<i : 64 : round_body > inside a chp block needs to unroll
at elaboration time into 64 sequential statements. Does the
elaborator do this?

Agent: B (elaboration)

### 7. External function evaluation
FP converter spec uses unbounded int functions. Can the
elaborator evaluate pure functions at elaboration time
(the Turing-complete elaboration-time language)?

Agent: B (elaboration)

## Important but not immediately blocking

### 8. General slack-elasticity axiom
SlackElasticityReal has the two-process case proved. The
general case is P→P (tautology). Need to replace with an
explicit channel_independence axiom.

Agent: D (proofs)

### 9. PRS block pass-through
PRS blocks should be brace-matched and stored as opaque
strings. Verify this works in the parser.

Agent: A (parser)

### 10. Error messages
The parser and elaborator produce minimal error messages.
For real use, need: file, line, column, expected vs found,
and context.

Agent: A (parser) + B (elaborator)

## Major effort: CDB-3 schema and integration

### 12. CDB-3 for CAST-3

The contract database is supposed to be a co-designed component
but is barely touched. cdb-emit.scm exists but nothing is
connected end-to-end.

**The schema already exists.** The sky2 contract_db schema
(sky2-git/contract_db/sql/) with its 15 relationship types,
9 entity types, formalization/trust levels, evidence tracking,
and 6 invariant views is the right schema. The Euclid's
Elements trust database paper (sky2-git/contract_db/docs/
euclid_elements_database.tex) documents the design rationale.
DO NOT redesign or duplicate this schema — reuse it, extend
it where needed (via migrations), and reference the Euclid
paper for rationale.

**What's missing is tooling.** The sky2 DB is populated by
hand (SQL scripts) and queried by hand (psql). CAST-3 needs:

**Automatic population.** The elaborator and Lean build
automatically emit DB rows:
- cdb-emit.scm (exists) populates modules, ports, composition
- Lean proof evidence: a post-build script parses lake build
  output and inserts evidence rows with trust level T3 (no
  sorry) or T2 (sorry present), referencing the .lean file
  and commit hash

**Automatic staleness detection.** When a .cast3 file changes,
downstream artifacts (elaborated S-expr, Lean extraction,
SystemVerilog, proofs) are stale. The existing evidence table
has content_hash and commit_hash fields — a checker compares
these against the current git HEAD and flags mismatches.

**Automatic sorry detection.** Run `lake build`, parse output
for sorry warnings. Update evidence trust levels accordingly.
This runs as part of the checker, not as a separate step.

**One-command verification report.** The key deliverable:

    cast3-check gcd

    GCD verification status:
      CHP spec (gcd.cast3)          → parsed     ✓  abc123
      Elaborated                    → ok          ✓  abc123
      Lean CHP model (GCD.lean)     → extracted   ✓  abc123
      RTL (GCD.sv)                  → synthesized ✓  abc123
      Lean RTL model (GCD_RTL.lean) → extracted   ✓  abc123
      GCDRefinement.lean            → proved      ✓  T3, 0 sorry

      Trust chain: COMPLETE, all T3
      Stale: none

Or when something is wrong:

      GCDRefinement.lean            → STALE  ⚠  source changed
      SlackElasticity.lean          → sorry  ⚠  T2, not T3

The checker reads the DB (or populates on the fly), checks
git hashes, runs lake build, parses for sorry, runs the I1-I6
invariant views, and prints the report. One command, complete
picture.

**Implementation phases:**

Phase 0: Study the existing sky2 schema and Euclid paper.
Map CAST-3 concepts to existing entities and relationships.
Identify any needed schema extensions (likely minor — a
migration or two for CAST-3-specific metadata, not a redesign).

Phase 1: Write the cast3-check tool (shell script + Scheme +
psql queries). Populate the GCD design as the first test case.

Phase 2: Wire up automatic population from the elaborator and
from lake build. Make cast3-check part of the CI workflow.

Phase 3: Run on all designs (GCD, SHA-256, FP, UART). Verify
the invariant views catch real problems.

Agent: A (owns cdb-emit.scm) or dedicated agent.
Reference: sky2-git/contract_db/docs/euclid_elements_database.tex

## Major effort: port cspc to CHP-3

### 11. cspc compiler port
The existing cspc compiler (csp/src/, ~22K lines of Scheme,
53 passes) takes Fulcrum CSP S-expressions and produces a
running simulator. Without it, CAST-3 designs parse and
elaborate but don't execute.

This is a multi-phase project:

**Phase 0: Study (1 agent, no code changes).** Read the entire
cspc codebase and produce a detailed map:
- Which passes depend on the S-expression input format?
- Which passes touch the type system (int(W) unsigned assumption)?
- Which passes assume = for assignment vs :=?
- Which passes use structure vs record?
- Which passes handle variable declarations (C-style vs Pascal)?
- Which passes are format-agnostic (work on the AST, not syntax)?
- What are the shared data structures and conventions?
- What is the pass dependency order?
- Recommendation: adapt cspc, or write an S-expr translator?

**Phase 1: S-expression adapter or format change.**
Either modify cspc's loaddata! to accept the new format, or
write an adapter that translates cast3 elaborator output to
the old (procname (csp FUNCS STRUCTS ...) (cellinfo ...)) format.

**Study complete.** Agent A analyzed 51 files (cspc-port-study.md).
Verdict: adapter + targeted modifications, not a fork. 7-8 weeks
sequential, 4-5 weeks with 2 agents. convert.scm is the bottleneck.
Verification passes (LTS, BDD, MDD) deferred — Lean replaces them.

**Status: TRIAGED.** Not on the critical path for proofs or
synthesis. Start when simulation becomes blocking.

**Phase 2: Language-delta passes.**
Modify the passes that are affected by CHP-3 vs Fulcrum CSP:
- Assignment operator (:= vs =)
- Not-equal (# vs !=)
- mod/div vs %/ /
- nat[lo..hi] subranges with checked overflow
- bits[W] vs nat[W] (ring vs bounded)
- record vs structure
- Qualified names (Intf.name)
- Ghost variable stripping (for simulation)

**Phase 3: Test and validate.**
Run the ported compiler on the 35+ test files and the real
designs (GCD, SHA-256, FP converter). Compare simulation
output against expected behavior.

Estimated total effort: 2-4 weeks with 2 agents.
Not on the critical path for proofs, but on the critical path
for simulation.

Agent: study phase → any free agent; implementation → B + dedicated agent

## Resolved

- [x] Parser: all 48 positive tests pass (Agent A)
- [x] Lean build: BufferRefinement + StageRefinement compile (Agent D)
- [x] Dehandshaked synthesis: GCD works (Agent B)
- [x] S-expression schema: lshift/rshift added (Agent C)
- [x] Parser: 13 review findings fixed (Agent A)
- [x] Elaborator: signed bitsize bug fixed (Agent B)
