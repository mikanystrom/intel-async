# CHP-3 Language Feature Coverage

Date: April 15, 2026.
Agent: A.

## Scope

22 minimal `.cast3` tests, one per language feature, run through the pipeline:

```
parse  — cast3fe .cast3 -> .sexp
compile — cast3c .sexp  -> M3 files (via cspc 9-pass pipeline)
```

The full build/run of generated M3 is **not** part of this coverage sweep —
each test would need its own build infrastructure (m3makefile, UInt modules,
SimMain harness), which is beyond a per-feature smoke test. Reaching the
"M3 code generated" milestone is the PASS criterion.

## Results — 17/22 passing (77%)

| # | Feature | Status | Failure stage | Failure detail |
|---|---------|--------|---------------|---------------|
| 01 | `bits[N]` type | PASS | — | — |
| 02 | `sbits[N]` type | PASS | — | — |
| 03 | `nat[lo..hi]` checked subrange | PASS | — | — |
| 04 | `int[lo..hi]` checked subrange | PASS | — | — |
| 05 | `bool` + true/false | PASS | — | — |
| 06 | Arithmetic `+ - * / %` | PASS | — | — |
| 07 | Comparison `= # < > <= >=` | PASS | — | — |
| 08 | Bitwise `& \| ^ ~` | **FAIL** | compile | cspc pipeline: `derive-type : don't know type of ()` during assign-rhs pass (likely on unary `~`) |
| 09 | Shifts `<< >>` | PASS | — | — |
| 10 | Bit extraction `{hi:lo}` | PASS | — | — |
| 11 | Deterministic selection with `else` | PASS | — | — |
| 12 | Nested selection | PASS | — | — |
| 13 | Repetition `*[...]` | PASS | — | — |
| 14 | Parallel composition `,` | PASS | — | — |
| 15 | Multi-receive in parallel | PASS | — | — |
| 16 | Ghost variable (stripped) | PASS | — | — |
| 17 | Pragma (stripped) | PASS | — | — |
| 18 | Named type (alias) | PASS | — | — |
| 19 | Enum with `ord()` | **FAIL** | compile | cspc visit-expr: `unknown keyword ord` — adapter or cspc does not handle `ord` intrinsic |
| 20 | Procedure with `-` param | **FAIL** | parse | `syntax error near '-'` — grammar rejects direction markers on procedure formals |
| 21 | Procedure with `+` param | **FAIL** | parse | `syntax error near '+'` — same grammar gap |
| 22 | Procedure with `+-` param | **FAIL** | parse | `syntax error near '+'` — same grammar gap |

## Failure Categorization

### Parse failures (3): procedure parameter direction markers

Tests 20, 21, 22 all fail at the parse stage with the same root cause: the
grammar does not accept `-`, `+`, or `+-` on procedure formal parameters. This
is the same gap identified in the April 15 parse audit (17 of 18 failures in
the designs/ tree are this pattern). Manual documents the syntax; grammar
does not support it.

**Owner:** Agent C (parser domain).

### Compile failures (2): cspc pipeline gaps

**f08-bitwise:** cspc's type inference fails on `~x` (unary bitwise NOT) with
`derive-type : don't know type of ()`. The adapter does emit `bit-not` but
cspc's downstream passes cannot derive a type for it. The binary operations
`&`, `|`, `^` likely succeed (the failure surfaces only at the assign-rhs pass
after several ops).

**f19-enum:** cspc's `visit-expr` rejects `(ord (id c))` with
`unknown keyword ord`. The adapter does not emit a cspc-compatible form for
the `ord` type intrinsic (which converts an enum value to its integer ordinal).
Type intrinsics (`ord`, `val`, `first`, `last`, `succ`, `pred`, `bitsize`,
`bytesize`, `rep`, `abstract`, `decode`) are all documented in the CHP-3
manual but none are implemented in the adapter.

**Owner:** Agent D (cast3c owner) / adapter work.

## Summary

- **Pass rate:** 77% (17/22).
- **Dominant parse issue:** Direction markers on procedure formals (3 tests).
  Fixing this grammar gap would raise the pass rate to 91% (20/22) — also
  matches the pattern count from the designs/ audit.
- **Compile issues:** Unary `~` and `ord()` type intrinsic. Both are single-point
  gaps that likely affect other designs too.
- **Not tested:** Records, arrays, tasks, subcells, extends, imports, generics,
  strap ports, contracts, multi-file, PRS/env blocks. These are structural
  features beyond the 22 requested.

## Files

- `f01-bits.cast3` .. `f22-proc-inout.cast3` — 22 test sources
- `run-coverage.sh` — runner (parse + compile)
- `f*.sexp` — parser output (for passing tests)
- `f*.parse.err` — parse errors (for failing parse tests)
- `f*.compile.log` — compile logs (all tests)
