# Generics Test Battery — Status Report

**Date:** April 16, 2026
**Agent:** D

## Summary

| Stage | Pass | Total |
|-------|------|-------|
| Parse | **10** | 10 |
| Elaborate | n/a* | 10 |
| Compile via cast3c | **10** | 10 |
| Build via cm3 | — | 10 |
| Run | — | 10 |

*All 10 tests carry `generic-module` / `generic-interface` / `interface-inst`
declarations that cast3c now expands internally via
`cast3c-generics.scm`.  The external elaborator is no longer needed for
the battery.

## Test Results

| # | Feature | Compile | Concrete modules emitted |
|---|---------|---------|--------------------------|
| 01 | Value parameter `Counter(Max : nat)`  | PASS | `Counter10`, `Counter100` |
| 02 | Interface parameter `Relay(Types)`    | PASS | `ByteRelay` |
| 03 | Mixed params `FIFO(Depth, Types)`     | PASS | `WordFIFO8` |
| 04 | Nested instantiation                  | PASS | `Buf8` |
| 05 | Recursive generic (multi-specialize)  | PASS | `Buf8`, `Buf16`, `Buf32`, `Buf64` |
| 06 | Specialization — different params     | PASS | `Buf8`, `Buf16`, `Buf32` |
| 07 | Generic interface (`type-def` inside) | PASS | `Ch8`, `Ch32` |
| 08 | Memoized instantiation                | PASS | `Buf8`, `AnotherBuf8` |
| 09 | Parameterized channel width           | PASS | `WideBuf16` |
| 10 | Parameterized FP `FPAdd(E, M)`        | PASS | `FPAddSingle` (UInt32), `FPAddDouble` (UInt64) |

FPAdd exercises constant folding in types: the body declares ports as
`(bits-type (add (add (ident "E") (ident "M")) (int-lit 1)))`.  After
substitution with E=8, M=23 the expander folds the arithmetic to
`(bits-type (int-lit 32))`, which cast3c-adapter compiles to `UInt32`.

## How it works

`cast3c-generics.scm` adds a pre-pass before `cast3c-compile-sexp!`:

1. **Register** every `(generic-interface "G" ...)` and
   `(generic-module "G" ...)` declaration in per-kind tables, plus
   every concrete `(interface "I" ...)` (used as interface-param
   actuals).
2. **Expand** every `(interface-inst "N" "G" (actuals ...))` by
   substituting formals with actuals through the generic body.
   Value params use `(int-lit V)` substitution; interface params
   resolve `(qualified-type "I" "t")` / `(qualified "I" "c")` via the
   actual interface record.
3. **Fold constants** in arithmetic subexpressions (`add`, `sub`,
   `mul`, `lshift`, etc.) so that type parameters reduce to literal
   widths.
4. **Memoize** on `(generic-name, evaluated-actuals)`.  Two
   instance names with identical actuals (`Buf8` and `AnotherBuf8`
   in test 08) get separate concrete modules; identical actuals on
   the same instance name would be cached.
5. The driver's `cast3c-compile-file!` routes the sexp through
   `cast3c-expand-generics` when it detects any generic/inst
   declaration, then compiles each resulting concrete module.

## Mode isolation

No shared cspc file was modified.  cspc regression
(`cast3/scripts/check-cspc-no-regression.sh`) passes 6/6 byte-
identical vs baseline.

## Known gaps (for follow-up work)

- Build + run stages still marked N/A.  Each concrete module
  generates `.m3` + `.i3` but the tests do not yet wire up a
  top-level simulator harness that instantiates them.
- `module X = G(...) end X.` shorthand (module-level inline
  instantiation) not accepted by the parser (documented).
- Inline `new G(W).T(args)` in subcells not accepted by the
  parser (documented).  Subcell wiring currently requires
  pre-instantiation via `interface X = G(W) end X.`.
