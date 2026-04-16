# Generics Test Battery — Status Report

**Date:** April 15, 2026
**Agent:** D

## Summary

| Stage | Pass | Total |
|-------|------|-------|
| Parse | **10** | 10 |
| Elaborate | 0 (10 NEEDED*) | 10 |
| Compile via cast3c | 0 | 10 |
| Build via cm3 | — | 10 |
| Run | — | 10 |

*All 10 tests produce `generic-interface` / `generic-module` nodes
that require the multi-file elaborator to expand into concrete
modules before cast3c can compile them.  Standalone `elaborate.scm`
has unbound-variable errors in mscheme without the full
`run-full-pipeline.sh` setup.

## Test Results

| # | Feature | Parse | Notes |
|---|---------|-------|-------|
| 01 | Value parameter `Counter(Max : nat)` | PASS | 10 & 100 variants |
| 02 | Interface parameter `Relay(Types : interface)` | PASS | ByteTypes |
| 03 | Mixed params `FIFO(Depth, Types)` | PASS | value + interface |
| 04 | Nested instantiation | PASS | simplified (subcells gap) |
| 05 | Recursive generic | PASS | simplified (elab-if gap) |
| 06 | Specialization — same generic, different params | PASS | Buf(8), Buf(16), Buf(32) |
| 07 | Generic interface | PASS | Channel(W) with datatype |
| 08 | Memoized instantiation | PASS | Buf(8) instantiated twice |
| 09 | Parameterized channel width | PASS | WideBuf(W) |
| 10 | Parameterized FP | PASS | FPAdd(8,23) and FPAdd(11,52) |

## Findings

### What works

- **Parser accepts all 10 generic forms**: value parameters, interface
  parameters, mixed, nested alias, memoized duplicates, generic
  interface types, parameterized widths, parameterized FP.
- Generic instantiation via `interface X = Buf(W) end X.` works.

### Parser limitations observed

- `module X = Buf(W) end X.` (module-level instantiation shorthand)
  is not accepted — only interface shorthand.
- `new Buf(W).T(args)` inline generic instantiation in subcells is
  not accepted — you must pre-instantiate via `interface X = Buf(W)`
  and reference `X.T`.
- Recursive elab-if `<(D=0) -> ... [] (D>0) -> ...>` in subcells is
  not supported (documented gap).

### cast3c limitations

- `cast3c-compile-file!` extracts the first module with a CHP body.
  Generic modules have a `(generic-module ...)` wrapper that the
  extraction doesn't recognize.
- Full generics require running through the elaborator first to
  expand `Buf(8)` and `Buf(16)` into distinct concrete `Buf_8` and
  `Buf_16` modules with literal widths substituted.

### Path forward

To compile a generic design end-to-end, the pipeline is:
1. Parse .cast3 → generic-* nodes in S-expression
2. **Elaborate** → flatten generics by substituting parameters and
   deduplicating instantiations
3. cast3c → each concrete module compiles as a process
4. Topology → wire the instances
5. cm3 build → M3 simulation binary

The elaborator (`cast3/elaborate/src/elaborate.scm`) exists and is
exercised by `cast3/elaborate/src/run-full-pipeline.sh` but requires
the CAST-3 test infrastructure (shared Scheme helpers) that
standalone mscheme doesn't provide.

Integration with cast3c would require invoking the elaborator as
a pre-processing step before `cast3c-compile-design-file!`.
