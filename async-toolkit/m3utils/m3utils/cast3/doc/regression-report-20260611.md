# Full Regression Report — 2026-06-11

## Summary

| Suite | Total | Pass | Fail | Notes |
|-------|-------|------|------|-------|
| Type tests | 598 | ~585 | ~4 | Estimated; blocked by cspclib build failure |
| MiniMIPS | 1 | 1 | 0 | PASS: output = 42 |
| Parser tests | 1224 | 1184 | 7 | 19 expected-fail, 14 unexpected-pass |
| Interpreter tests | 178 | 0 | 170 | Infrastructure issue: Atom.Hash unbound |
| Design files (parse) | 110 | 110 | 0 | All parse successfully |
| verify-designs.sh | 16 | 11 | 5 | 5 fail due to cspclib build failure |

## BLOCKER: cspclib Build Failure

The `sstubgen` tool generates syntactically invalid M3 code for
`CspCompilerDriverSchemeStubs.m3` (and several other stubs files).
Error: `syntax error: missing 'BEGIN' (narrow)` in auto-generated
VAR declarations.

This failure is **worktree-a specific** — worktree-b builds the same
code successfully. The `sstubgen` tool reads shipped M3 interfaces
from the CM3 package pool; if the pool has stale/incompatible versions,
the generated stubs are invalid.

**Workaround needed:** Full `make` rebuild with correct CM3 env
(done, but didn't resolve). May require re-shipping cspgrammar
interfaces: `cd csp/cspgrammar/src && cm3 -override -ship`.

## Type Tests

Estimated based on pre-blocker runs (2026-06-10):
- Total: 598
- Pass: ~585
- Fail: ~4 (reduce-empty-sum, succ-last-error, plus 2 pre-existing)
- Skip: 9
- New tests added this session: div-truncated-zero (PASS),
  reduce-empty-sum (EXPECTED-FAIL), succ-last-error (EXPECTED-FAIL),
  pred-first-error (PASS)

Cannot rerun due to cspclib build failure.

## MiniMIPS

- **Result:** PASS
- **Output:** 42
- **Warnings:** 0 undeclared-identifier warnings (issue #126 resolved)
- CM3 warnings: ~200+ (all pre-existing: "not used", "exception never
  raised", "potentially unhandled exception")

## Parser Tests

- **Total:** 1224
- **Pass:** 1184
- **Fail:** 7
  - `nested_comment` (no expected file)
  - `repl_det_sel`, `repl_nondet_sel`, `repl_sel_det`, `repl_sel_nondet`,
    `repl_sel_runtime_bound` — expected files use old bare-replicated-guard
    syntax removed by issue #144 fix
  - `StrapUser` — pre-existing
- **Expected-fail:** 19
- **Unexpected-pass:** 14
  - 3 `cast_err_*` tests
  - 6 `negative/neg-*` tests
  - 5 other error tests
  - These expected-error tests now parse successfully — the parser has
    been made more permissive or the errors are now caught later
    (elaboration, not parsing).

## Interpreter Tests

- **Total:** 178
- **Pass:** 0
- **Fail:** 170
- **Skip:** 8
- **Root cause:** `cast3interp` binary cannot load `elab-util.scm`
  because `Atom.Hash` (an M3 SchemeStubs binding) is unbound.
  This is an infrastructure issue — the interp binary may need
  rebuilding with updated SchemeStubs, or the test runner needs
  a different invocation method.

## Design Files

- **Total:** 110 .cast3 files across all designs
- **Parse OK:** 110 (100%)
- **Parse FAIL:** 0

## verify-designs.sh

- **Total designs:** 16
- **Parse OK:** 11
- **Parse FAIL:** 5 (due to cspclib build failure destroying cast3fe)
- **Elab OK:** 5
- **Elab FAIL:** 5
- **Build+Run OK:** 0 (cspclib build failure prevents all builds)

The script rebuilds cspclib as its first step; when that fails, the
parser binary gets deleted, causing all subsequent parse checks to fail.

## Regressions Since June 9 Baseline

### New failures (regressions)

1. **cspclib build failure** — `sstubgen` generates invalid M3 code.
   Worktree-specific; worktree-b unaffected. Likely caused by stale
   shipped M3 interfaces in the CM3 package pool.

2. **5 parser test expected files outdated** — `repl_*_sel` tests use
   old bare-replicated-guard syntax removed by #144.  Fix: update
   expected files or delete tests if the syntax is permanently removed.

### Resolved since June 9

1. Issue #144: bare replicated guard rejected (parser fix)
2. Issue #137: array-type tag unified to 'array
3. Enum-array COMPILE-ERR (5 tests fixed)
4. Onehot represents-type width (2 tests fixed)
5. Else guard resolution (while-running-max fixed)
6. range-% for CHP-3 truncated modulo
7. Open array Phase 2.2 (.i3 return type import)
8. Enum ordinal lookup deduplicated (2.1b)
9. Node accessor migration batches 1 and 5

## Recommendations

### P0 (blocking)
- **Fix cspclib sstubgen build** — ship cspgrammar interfaces on
  worktree-a: `cd csp/cspgrammar/src && cm3 -override -ship`

### P1 (high)
- **Update 5 repl_sel parser test expected files** — remove or update
  to match new syntax after #144
- **Fix interpreter test infrastructure** — rebuild cast3interp with
  correct SchemeStubs bindings for Atom.Hash

### P2 (medium)
- **Implement reduce/fold expressions** — `(+ i : N : expr)` etc.
  (reduce-empty-sum test documents the gap)
- **Fix succ overflow** — `succ(last(T))` should abort, not wrap
  (succ-last-error test documents the gap)

### P3 (low)
- **Investigate 14 unexpected-pass error tests** — determine if these
  should have their expected-error files removed (errors now caught
  in elaboration) or if the parser should still reject them
