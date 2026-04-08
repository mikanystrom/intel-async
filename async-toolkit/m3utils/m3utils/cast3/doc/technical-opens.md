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

## Resolved

- [x] Parser: all 48 positive tests pass (Agent A)
- [x] Lean build: BufferRefinement + StageRefinement compile (Agent D)
- [x] Dehandshaked synthesis: GCD works (Agent B)
- [x] S-expression schema: lshift/rshift added (Agent C)
- [x] Parser: 13 review findings fixed (Agent A)
- [x] Elaborator: signed bitsize bug fixed (Agent B)
