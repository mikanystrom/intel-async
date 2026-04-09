# Technical Opens — April 2026

Prioritized list of gaps that block real-design work.
Updated 2026-04-08 from validation-report.md and verification-status-2026-04-08.md.

## Status key

- **CLOSED** — working, verified by validation report
- **PARTIAL** — partly working, specific gaps remain
- **OPEN** — not yet implemented

## Blocking now

### 1. Multi-file import resolution — OPEN

The elaborator processes one file at a time.  `import SHA256Types`
does not find `sha256_types.cast3`.  Every design with multiple
files is blocked: SHA-256 (3 files), FP converter (4 files),
UART (3 files).

Evidence: verification-status §3 — FP converter elaborates to
empty `(flat-design)` because cross-file imports are not resolved.

Agent: B (elaborator)

### 2. Elaborator type checking — PARTIAL

Seven error categories now work (validation-report §1, verification-status §1):
- bits vs nat family mismatch ✓
- branded type distinction ✓
- distinct enum cross-assign ✓
- range overflow (nat[0..99] := 100) ✓
- subrange containment (nat[0..999] to nat[0..255]) ✓

Twelve error categories remain uncaught (verification-status §1):
- bad_enum_encoding (injective check)
- bad_generic_kind (param kind mismatch)
- bad_replace (replacement port incompatibility)
- bad_reveal (missing port in reveal)
- dup_ident (duplicate name in scope)
- extends_bad_ports (replace adds unknown port)
- import_cycle (circular import)
- missing_exports (reveal not in exported interface)
- non_pure_const (impure function in const)
- port_type_mismatch (channel nat vs port bits in subcells)
- type_mismatch (channel width mismatch)
- undeclared (unknown identifier)

Agent: B (elaborator)

### 3. extends/replace elaboration — PARTIAL

Basic extends/replace works for single-file cases
(verification-status §3: extends.cast3 elaborates correctly).
Port compatibility checking at replacement sites is not implemented.
Cross-file extends (fp_convert_impl extends fp_convert) fails
because of open #1.

Agent: B (elaborator)

## Blocking specific designs

### 4. Selection in dehandshaked synthesis — CLOSED

GCD.sv contains conditional logic (if/else chains for a > b vs
b > a).  SHA256_Compress.sv is synthesized.  Both present in
tests/synth/ (validation-report §4).

### 5. Array types in elaboration and synthesis — OPEN

SHA-256 uses `array [0..63] of bits[32]`.  Not verified whether
the elaborator and synthesizer handle this end-to-end.  Blocked
by open #1 (multi-file import).

Agent: B

### 6. CHP elab loops in parser — OPEN

`<i : N : body>` inside chp blocks is not in the parser's
`chp_atomic` production.  Four regression tests confirm this
gap: elab_if_extends, elab_if_subcells, signed_bitsize,
extends_with_loop (validation-report §1, XFAIL list).

Agent: A (parser)

### 7. External function evaluation — OPEN

Not verified.  Blocked by open #1.

Agent: B

## Important but not immediately blocking

### 8. General slack-elasticity axiom — OPEN

SlackElasticityReal.lean has 4 sorry markers (validation-report §3).
The two-process case is proved; the general n-process case is stated
but not discharged.

Agent: D (proofs)

### 8a. SHA-256 universal proof — OPEN (assessed 2026-04-08)

SHA256Refinement.lean has 0 sorry but all proofs use `native_decide`
on concrete inputs (abcBlock, zeroBk).  This is T1+ (kernel-checked
concrete), NOT true T3 (universally quantified).

The universal theorem `∀ st blk, blk.size = 16 → rtlCompress st blk =
compress st blk` is mathematically straightforward (induction on the
64-round loop with a shift-register invariant) but requires significant
Lean 4 engineering: Fin-indexed arrays, recursive reformulation of
loops, and array-index reasoning.

SHA256Universal.lean contains the proof skeleton (4 sorry markers)
and additional T1+ test vectors (all-ones, counting, alt-state).

Full assessment: `doc/sha256-universal-proof-assessment.md`.

Agent: D (proofs)

### 9. PRS block pass-through — CLOSED

Parser handles PRS blocks as opaque brace-matched strings.
Confirmed by prs.cast3, completion_detect.cast3, wchb_prs.cast3
(all parse correctly, validation-report §1).

### 10. Error messages — OPEN

Parser produces "line N: syntax error" with no column, no
expected-token hint.  Elaborator type errors are functional but
terse.

Agent: A + B

## Major effort: CDB-3

### 12. CDB-3 for CAST-3 — PARTIAL

cast3-check tool exists and runs (Phase 1 done).  Reports trust
chain status for buffer, pipeline, gcd, counter.  Staleness
detection and sorry counting work.

Still missing:
- Automatic DB population from elaborator (Phase 2)
- lake build integration on the build machine (elan not installed
  for cast3dev user; works under mika's account)
- Invariant view queries (Phase 3)

### 11. cspc compiler port — OPEN

No progress.  The existing cspc (22K lines of Scheme) has not
been adapted for CAST-3 S-expression format.

## Parser gaps (4 XFAIL regression tests)

| Test file | Missing feature | Grammar section |
|-----------|----------------|-----------------|
| elab_if_extends | `[guard -> replace]` in extends | §5, §12 |
| elab_if_subcells | `[guard -> instance]` in subcells | §12 |
| signed_bitsize | `bitsize(T)` in primary_expr | §14 |
| extends_with_loop | `<i:N: replace>` in extends | §5, §12 |

Note: `import X as Y` was previously XFAIL but Agent A fixed it.
The import_as test now passes (validation-report §1).

## NetworkSemantics proof — OPEN

NetworkSemantics.lean has 2 sorry markers (validation-report §3).
This is the compositional network semantics framework.  Needed for
multi-process system proofs.

Agent: D (proofs)
