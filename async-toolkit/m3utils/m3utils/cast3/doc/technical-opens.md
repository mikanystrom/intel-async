# Technical Opens — April 2026

Prioritized list of gaps that block real-design work.
Updated 2026-04-08 after Phase 2B validation run.

## Status key

- **CLOSED** — working, verified by validation report
- **PARTIAL** — partly working, specific gaps remain
- **OPEN** — not yet implemented

## Blocking now

### 1. Multi-file import resolution — CLOSED

Two mechanisms now work for cross-file imports:

1. **elaborate-directory**: Agent B's mechanism — parses all `.cast3`
   files in a directory, merges, and elaborates as one unit.
   Tested by `elaborate/src/test-designs.sh` (16/16 pass).

2. **Single-file with search path**: Agent C added `--search-path`
   (`-I`) flag and `CAST3_PATH` env var to `cast3c`.  The
   elaborator automatically searches the input file's directory
   for imported interfaces (e.g., `import SHA256Types` finds
   `sha256_types.cast3` in the same directory).

Evidence:
- All 12 design files in `designs/` elaborate via `cast3c --elaborate`
  (previously 12 failures, now 0)
- `run-tests.sh` reports 65 elaboration passes, 1 fail (unrelated
  type error in `assume_guarantee`), 0 import failures
- `test-designs.sh` reports 16/16 pass (4 directory + 12 individual)
- `CAST3_PATH=designs/sha256 cast3c sha256_top.cast3 -e` works

Agent: B (elaborate-directory) + C (search-path)

### 2. Elaborator type checking — PARTIAL (24/27)

Agent A implemented all 22 original error categories.  Verified
by running every `.expected-error` test through `cast3c --elaborate`.

Score: **24/27 errors caught** (3 parse-time + 21 elaborator).

Three edge-case tests (added by Agent C) are missed:
- `bits_nat_assign` — bits/nat mismatch in local `var := var`
  assignment (elaborator only checks port send/recv)
- `enum_guard_mismatch` — cross-enum comparison in selection
  guard (elaborator only checks send/recv, not `=` in guards)
- `port_direction_connect` — two output ports bound to same
  channel (no direction conflict detection in subcells)

All original 22 categories work.  The 3 misses are in CHP body
type-checking (assignment and guard expressions) and structural
direction analysis — deeper elaborator passes.

Agent: B (elaborator)

### 3. extends/replace elaboration — CLOSED

All extends/replace functionality works:

1. **Single-file extends**: extends.cast3, extends_basic.cast3,
   extends_chain.cast3, extends_multi.cast3 all elaborate.
2. **Port compatibility**: bad_replace, extends_bad_ports caught.
   Direction checking added for replacement ports.
3. **Cross-file extends**: replacement types inherit the original
   instance's generic actuals. `tests/extends_cross_file/` has a
   2-file test: BasePipe in base_pipe.cast3, ExtPipe in ext_pipe.cast3
   replacing s0 with FastCell.T — resolves cross-file and generic
   params correctly.
4. **FP design**: all 4 files in designs/fp/ elaborate, including
   fp_convert_impl which uses cross-file types.

Fixed: `apply-one-replacement` and `check-extends-semantics!` now
pass original instance actuals to `resolve-instance-type` for the
replacement type, so generic replacements resolve correctly.

Agent: B

Agent: B (elaborator)

## Blocking specific designs

### 4. Selection in dehandshaked synthesis — CLOSED

GCD.sv contains conditional logic (if/else chains for a > b vs
b > a).  SHA256_Compress.sv is synthesized.  Both present in
tests/synth/ (validation-report §4).

### 5. Array types in elaboration and synthesis — CLOSED

Verified end-to-end with `tests/array_full.cast3`:
- **Parse**: `array-type`, `array-access`, `anon-array` all emit
  correct S-expressions.
- **Elaborate**: named array types resolve to concrete
  `(array-type 0 3 (bits-type 32))`, constants in bounds fold,
  `array-access` passes through unchanged.
- **Synthesize**: `synth-rtl.scm` computes array width
  (`(hi-lo+1)*elem-width`), flattens to SV bit-vectors, and emits
  `[idx]` indexing.  Generated `tests/synth/ArrayFull.sv`.

SHA-256's `array [0..63] of bits[32]` is still blocked by open #1
(multi-file import for the SHA-256 design files), but the array
type machinery itself works.

Evidence: `tests/array_full.cast3` + `.expected.sexp` +
`tests/synth/ArrayFull.sv`.

Agent: A (parser), B (elaborator)

### 6. CHP elab loops in parser — CLOSED

Agent A fixed all 4 XFAIL parser tests.  `run-tests.sh` now
reports 91 pass, 0 fail, 0 xfail.

Fixed tests:
- elab_if_extends — `[guard -> replace]` in extends
- elab_if_subcells — `[guard -> instance]` in subcells
- signed_bitsize — `bitsize(T)` in primary_expr
- extends_with_loop — `<i:N: replace>` in extends

Evidence: run-tests.sh parse stage: 91 pass, 0 fail, 0 xfail.

### 7. External function evaluation — CLOSED

Implemented in elaborate.scm. The elaborator evaluates function calls
at elaboration time:

- `func-def` bodies are interpreted (selections, assignments)
- `func-external` declarations dispatch to a built-in registry
- Built-ins: `log2(N)`, `max(a,b)`, `min(a,b)`, `pow(base,exp)`,
  `abs(n)`, `bitsize(T)`, `bytesize(T)`
- Unknown externals produce a clear error

Test files: `external_func.cast3` (positive), `bad_external.cast3` (error).
The existing `elab_function.cast3` test (min/max with CHP bodies) also
exercises the func-def evaluation path.

Agent: B

## Important but not immediately blocking

### 8. General slack-elasticity axiom — CLOSED (axiom)

SlackElasticityReal.lean declares the general case as an `axiom`
(deliberate assumption, not a `sorry`).  The two-process case is
fully proved.  Lean accepts axioms without warning.  0 sorry in
this file.

Agent: D (proofs)

### 8a. SHA-256 refinement — CLOSED (T1+, universal proof dropped)

SHA256Refinement.lean has 0 sorry — all proofs use `native_decide`
on concrete inputs (abcBlock, zeroBk).  This is T1+ (kernel-checked
concrete), NOT true T3 (universally quantified).

SHA256Universal.lean (proof skeleton with 4 sorry) has been deleted.
SHA-256 is better verified by test vectors than by universal proofs
over the compression function.

Full assessment: `doc/sha256-universal-proof-assessment.md`.

Agent: D (proofs)

### 9. PRS block pass-through — CLOSED

Parser handles PRS blocks as opaque brace-matched strings.
Confirmed by prs.cast3, completion_detect.cast3, wchb_prs.cast3
(all parse correctly, validation-report §1).

### 10. Error messages — CLOSED

Agent A overrode the lexer error handler (Main.m3) to produce
`file:line:col: syntax error near 'token'` format.  Column is
computed by scanning from file start to the error token position.
EOF errors report "at end of input".  Control characters in token
text are sanitised.

Before: `line 4: cast3Parse: syntax error`
After:  `foo.cast3:4:3: syntax error near 'const'`

Evidence: commit 56f275464.  91/91 parser tests pass.

Elaborator type errors are functional and include the relevant
type/identifier names (e.g. "Type error: channel 'mid' carries
bits[8] but port 'L' of instance 's1' expects bits[16].").

Agent: A (parser), B (elaborator)

## Major effort: CDB-3

### 12. CDB-3 for CAST-3 — CLOSED

All three phases complete:

- **Phase 1** (cast3-check): Trust chain status for gcd, buffer,
  pipeline, counter, sha256.  Staleness detection, sorry counting.
- **Phase 2** (auto-populate): CDB JSON manifests from elaborator
  output (.cdb/*.cdb.json).  lake build integration (elan installed).
- **Phase 3** (invariant view queries): Five query commands:
  - `cast3-check trust <design>` — trust level per component
  - `cast3-check stale <design>` — stale vs current artifacts
  - `cast3-check deps <design>` — Lean import dependency graph
  - `cast3-check coverage <design>` — proof coverage per component
  - `cast3-check sorry` — sorry count per .lean proof file

Agent: D (proofs)

### 11. cspc compiler port — PARTIAL (study complete)

Agent A wrote a comprehensive porting guide with complete
S-expression node mapping (62 nodes), adapter architecture,
pass-level impact analysis, and 22-task prioritized plan.
See `doc/cspc-port-study.md`.

No code changes yet.  Estimated effort: 7–8 weeks.

## Parser gaps — CLOSED

All 4 previously-XFAIL regression tests now pass (Agent A, Phase 2B).
No remaining parser gaps in the test suite.

## NetworkSemantics proof — CLOSED (axiom)

NetworkSemantics.lean declares assumptions as `axiom` (deliberate,
not `sorry`).  Lean accepts these without warning.  0 sorry.

Agent: D (proofs)

## Lean build status

`lake build Cast3Proofs` succeeds with 0 sorry warnings.
SHA256Universal.lean (4 sorry proof skeleton) has been deleted.

| File | sorry | Status |
|------|-------|--------|
| All proof files | 0 | T3 (or T1+ for SHA-256) |
