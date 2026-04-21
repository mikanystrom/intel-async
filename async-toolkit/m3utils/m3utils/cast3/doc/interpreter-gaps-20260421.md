# CHP-3 Interpreter: Gap Analysis

Date: April 21, 2026 (revised).

## Status

894+ parse tests pass, 56 single-process interpreter tests pass,
7/7 MIPS hex tests pass, 4/4 multi-process tests pass.
cast3interp binary built with Time and Fmt stubs.

## Implemented (closed earlier today)

These gaps were listed in the initial version of this document
and have since been closed:

- **cond-expr**: dispatcher handles both `cond-expr` and `if-expr` tags.
- **min, max, abs, log2**: dispatched as builtin function calls.
- **recv-discard**: reads channel value and discards it.
- **var-decl-infer**: evaluates init expression, binds name.
- **repl-det-sel, repl-nondet-sel**: expanded at runtime via
  `repl-sel-expand`, evaluating guards over the replicated range.
- **rep, abstract, decode**: representation conversion builtins
  using the `*rep-type-tables*` registry.
- **random(n)**: Scheme-level PRNG (adequate for simulation).

## Open Gaps

### Simulation builtins

| Builtin | Manual § | Status |
|---------|----------|--------|
| `walltime()` | §13.11.1 | `Time.Now` available via cast3interp; needs call dispatch wiring |
| `simtime()` | §13.11.1 | Not implemented (needs simulation clock concept) |
| `time()` | §13.11.1 | Not implemented (alias for simtime) |

`walltime()` is now trivial: the cast3interp binary has
`SchemeStubs("Time")`, so `(Time.Now)` returns epoch seconds.
The interpreter just needs to recognize `walltime` as a builtin
call and invoke `(Time.Now)`.

`simtime()` and `time()` require a simulation clock that
advances on channel operations.  The multi-process scheduler
tracks step counts but does not maintain a logical clock.

### Multi-process

| Gap | Description |
|-----|-------------|
| Parallel replication | `elab-par-loop` executes loop body sequentially.  Should instantiate concurrent processes in subcells context. |
| Probe interaction | `#channel` (probe) works in expressions but its semantics in multi-process guards — where a probe depends on another process's pending communication — is untested and likely incomplete. |
| MIPS pipeline | The 7-process pipeline (MiniMipsPipeline.cast3) has not been tested through the multi-process interpreter.  Individual stages pass (7/7 sequential), simple multi-process passes (4/4), but the full pipeline is untested. |

### FFI (Foreign Function Interface)

The interpreter has no general FFI.  The MIPS interpreter
(`interp-mips.scm`) hardcodes memory and syscall handlers.
There is no mechanism to resolve `external procedure`
declarations from .cast3 files.

Now that cast3interp exists as a compiled M3 binary, the
architecture is clear:

1. Scan the design's `external procedure` declarations.
2. Add `SchemeStubs("ModuleName")` to the m3makefile.
3. Rebuild cast3interp (supervisor only).
4. The interpreter dispatches `external procedure` calls to
   the M3 stubs via `(ModuleName.ProcName args...)`.

The missing piece is step 4: the interpreter's call dispatcher
does not look up external procedure bindings in the mscheme
global environment.

### Intra-process parallelism

The `,` (parallel composition) operator and `(, i:N:body)`
(parallel replication) execute their branches sequentially.
For single-process interpretation this is semantically correct
(CHP parallel composition is interleaved), but it means the
interpreter cannot detect conflicts between parallel branches
(e.g., two branches writing the same variable).

## Summary

| Category | Open items |
|----------|-----------|
| Simulation builtins | 3 (walltime wiring, simtime, time) |
| Multi-process | 3 (par replication, probe, MIPS pipeline) |
| FFI | 1 (external procedure dispatch) |
| Intra-process parallelism | 1 (sequential execution of `,`) |
| **Total** | **8** |
