# CHP-3 Interpreter: Gap Analysis

Date: April 21, 2026.

## Status

1029 tests pass (main tree), 45/45 interpreter tests pass,
7/7 MIPS hex tests pass, 4/4 multi-process tests pass.

## Statement Dispatch Gaps

### Replicated selection

Parser emits `repl-det-sel` and `repl-nondet-sel` nodes.
The interpreter has no dispatch for either. These are new
CHP-3 constructs (ACT-style).

Implementation: expand at runtime into a FOR loop evaluating
guards into booleans, then select. Same reduction as the
compiler back-end (see compiler-backend-opens-20260421.tex §2
and Appendix A, Nyström 2025).

### recv-discard

`L?` with no target variable. Parser emits `(recv-discard chan)`.
Interpreter has no dispatch. Should read the value from the
channel and discard it.

### var-decl-infer

`var x := expr` — type inferred from initializer. Parser emits
`(var-decl-infer name init-expr)`. Interpreter has no dispatch.
Should evaluate the init expression, bind the name to the
resulting value (type is resolved by the elaborator via
`static-type-of`).

## Expression Dispatch Gaps

### cond-expr (name mismatch)

Parser emits `(cond-expr cond e1 e2)`. Interpreter checks for
`(if-expr ...)`. **Name mismatch** — the tag doesn't match.
Either the interpreter needs a `cond-expr` case or the
elaborator should rewrite `cond-expr` to `if-expr`.

### min, max, abs, log2

Documented in CHP-3 manual §13.11. Parser emits these as
regular function calls: `(call "min" e1 e2)`, etc. The
interpreter's call dispatch doesn't recognize them as builtins.

### rep, abstract, decode

Representation conversion builtins (CHP-3 manual §5.7).
Parser emits `(rep e1 e2)`, `(abstract e)`, `(decode e1 e2)`.
Interpreter has no dispatch for any of them.

`abstract` was added to the parser grammar but never wired
into the interpreter.

## Multi-Process Gaps

### Parallel replication

`elab-par-loop` is dispatched but executes sequentially.
For simulation correctness this may be acceptable (CHP
parallel composition is interleaved anyway), but it should
at minimum instantiate the loop body as concurrent processes
when used in subcells context.

### Probe in multi-process guards

`#channel` (probe) is handled in expressions but its
interaction with the multi-process scheduler — where a probe
in one process depends on the state of another process's
pending communication — is untested and likely incomplete.

### MIPS pipeline

The 7-process pipeline (MiniMipsPipeline.cast3) has not been
tested through the multi-process interpreter. Individual stages
work (MIPS sequential 7/7) and simple multi-process works
(4/4), but the full pipeline is untested.

## FFI (Foreign Function Interface)

### Current state

The interpreter has no general FFI. The MIPS interpreter
(`interp-mips.scm`) hardcodes memory and syscall handlers as
special cases. There is no mechanism to resolve `external
procedure` declarations from .cast3 files.

### Required architecture

The interpreter runs inside mscheme, which runs inside a
compiled M3 binary. For an M3 procedure to be callable from
the interpreter:

1. The M3 module must be compiled and linked into the binary.
2. `SchemeStubs` must generate a Scheme-callable wrapper.
3. The wrapper is registered in mscheme's global environment.
4. The interpreter looks up the binding by module + name.

This means the interpreter binary must be **rebuilt per-design**
(or per-set-of-external-modules):

1. Scan the design's `external procedure` declarations.
2. Determine which M3 modules are needed.
3. Generate an m3makefile that imports those modules +
   `SchemeStubs` for each.
4. Build with cm3 (incremental — just linking new stubs).
5. Run the resulting binary with the design.

The build infrastructure exists: `sstubgen` generates stubs,
cm3 does incremental builds. The missing piece is the glue
that reads `external procedure` declarations and generates the
m3makefile.

### MIPS as first FFI client

The MIPS memory model and syscall handler should be the first
M3 modules exposed through proper FFI, replacing the hardcoded
handlers in `interp-mips.scm`.

## Simulation Builtins

### Not implemented

| Builtin | Manual § | Purpose |
|---------|----------|---------|
| `random(n)` | §13.11.1 | Random integer in [0, n) |
| `simtime()` | §13.11.1 | Simulation time |
| `walltime()` | §13.11.1 | Wall-clock time |
| `time()` | §13.11.1 | Current time |

These are simulation-only — not synthesizable.

## Summary

| Category | Items |
|----------|-------|
| Statement dispatch | 3 (repl-sel, recv-discard, var-decl-infer) |
| Expression dispatch | 5 (cond-expr, min/max/abs/log2, rep/abstract/decode) |
| Multi-process | 3 (par replication, probe, MIPS pipeline) |
| FFI | 1 (general mechanism + per-design rebuild) |
| Simulation builtins | 4 (random, simtime, walltime, time) |
| **Total** | **16** |
