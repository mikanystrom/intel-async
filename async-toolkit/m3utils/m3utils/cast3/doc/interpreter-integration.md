# Interpreter Integration Investigation (#29)

_Investigation date: 2026-05-06_

## 1. Build Status

### cast3runtime (library dependency)

**Status: BUILDS CLEAN** (warnings only)

The `cast3runtime` library (`cast3/cast3runtime/src/`) builds
successfully with `cm3 -override`. It provides the M3 runtime
type hierarchy for the interpreter: `CastObject`, `CastOrdinal`,
`CastNumeric`, `CastInt`, `CastNat`, `CastBits`, `CastSbits`,
`CastBool`, `CastString`, `CastNil`, `CastEnum`, `CastRecord`,
`CastArray`, `CastSet`, `CastRepresentation`, etc.

The m3overrides maps `"cast3runtime"` to `TOP & "/cast3"`, which
resolves to `cast3/cast3runtime/`.

**Note:** `run-all-tests.sh` references `cast3/runtime/src/` (line
431), which does not exist. The actual path is
`cast3/cast3runtime/src/`. This is a stale reference.

### cast3interp (binary)

**Status: BUILDS CLEAN** (26 warnings, all in auto-generated SchemeStubs code)

Dependency chain: `cast3runtime` must be built first (the
`ARM64_DARWIN/.M3EXPORTS` file must exist). Then:

```sh
cd cast3/cast3runtime/src && cm3 -override   # build library first
cd cast3/interp/src && cm3 -override         # then build binary
```

Binary lands at `cast3/interp/ARM64_DARWIN/cast3interp`.

The m3makefile imports: `libm3`, `cit_util`, `mscheme`,
`modula3scheme`, `sstubgen`, `parseparams`, `cast3runtime`.
It uses `SchemeStubs` to expose `Time`, `Fmt`, and all Cast*
types to Scheme.

### Not in top-level build

Neither `cast3runtime` nor `cast3interp` appear in the top-level
`Makefile` or `Make.defs`. They must be built manually.

## 2. How to Invoke

### Subcommands

```
cast3interp eval '<scheme-expr>'    # evaluate Scheme expression
cast3interp repl                    # interactive Scheme REPL
cast3interp run <file>              # load a Scheme file
```

The `run` command loads a Scheme `.scm` file, NOT a `.cast3` file.
There is no `cast3interp run foo.cast3` support — it would need
a driver script that orchestrates parse → elaborate → interpret.

### Basic usage

```sh
# Evaluate Scheme with M3 FFI:
cast3interp eval '(display (Fmt.Int 42)) (newline)'

# Load the elaboration infrastructure:
cd $M3UTILS
cast3interp eval '(load "cast3/elaborate/src/elaborate.scm")'
```

### Difference from mscheme

`cast3interp` is a compiled M3 binary with mscheme embedded and
Cast* runtime types available via SchemeStubs. The standalone
`mscheme` binary does NOT have these types. Currently:

- `run-interp.sh` uses standalone `mscheme`, NOT `cast3interp`
- This means Cast* runtime types are **not available** to the
  interpreter tests

When CHP-3 interpretation needs to call M3 code (e.g., external
procedures implemented in M3), `cast3interp` will be required.

## 3. Multi-Process Design Execution

### Architecture

The interpreter (`interp.scm`, 4908 lines) implements:

- **Channels**: Mutable cells with rendezvous semantics
  (empty → pending-send/recv → transfer)
- **Processes**: Coroutines with environment, continuation,
  and status (ready/blocked/done)
- **Scheduling**: Round-robin interleaving of ready processes
- **Environment**: Stack of Scheme hash tables

### Pipeline (run-interp.sh)

1. Parse `.cast3` with `cast3fe` → S-expression
2. Load Scheme infrastructure:
   `types.scm → env.scm → generics.scm → elab-util.scm →
    elab-const.scm → elab-resolve.scm → elab-typecheck.scm →
    elaborate.scm`
3. Set parser path, search path, reset caches
4. Call `(elaborate-file sexp)` → `(flat-design ...)`
5. Load `interp.scm`
6. Register represents types, foreign procs, imported procs
7. Optionally load `-ffi.scm` file (extra Scheme definitions)
8. Optionally read `.inputs` file (channel inputs)
9. Call `(interp-design *flat* channel-inputs max-steps)`

### Multi-module resolution

For multi-process designs (e.g., HelloChannel with Source + Sink):

- All interfaces and modules must be in a **single** `.cast3` file
- The elaborator flattens to `(flat-design ...)` with multiple
  `(process ...)` entries and subcell instances
- `find-leaf-proc` matches instances to process definitions by
  `(source-intf "ModName")` tag or port signature fallback
- Channel renaming maps formal ports to actual channels

Multi-file designs (like MiniMIPS with separate MipsTypes.cast3)
require the elaborator's `resolve-file-import!` to find and parse
imported files. The search path is set via `elab-set-search-path!`.

## 4. Current Blockers

### Blocker 1: `(eval ...)` statement tag not handled

**Severity: HIGH — breaks virtually all tests**

The parser emits `(eval (apply (id print) (id x)))` for
procedure calls used as statements (e.g., `print(x);`). The
interpreter's `interp-stmt` does NOT handle the `eval` tag and
crashes with `"Unknown statement: eval"`.

This affects every test that calls a procedure (print, user
procedures, etc.) — which is essentially all 165 test files.

**Fix:** Add an `eval` case to `interp-stmt` that unwraps the
inner expression and evaluates it as a statement, or modify
the elaborator to not emit the `eval` wrapper.

### Blocker 2: Multi-module process resolution

**Severity: MEDIUM — breaks multi-process tests**

When a topology instantiates `Source.T` and `Sink.T`, the
`find-leaf-proc` function looks for a `(process ...)` entry with
a matching `(source-intf "Source")` tag. If the elaborator doesn't
emit this tag (because the processes are in the same file but
different modules), it falls back to port-signature matching,
which can fail.

Tests like HelloChannel and PingPong fail with:
`"No leaf process for instance: src"`

### Blocker 3: No cast3interp integration in test runner

The `run-interp.sh` script uses standalone `mscheme` — it never
invokes `cast3interp`. To use Cast* runtime types (needed for
proper typed value handling, external M3 procedures), the script
would need to use `cast3interp eval` instead of `mscheme -e`.

### Blocker 4: cast3interp `run` doesn't parse .cast3

The `run` subcommand loads a Scheme `.scm` file, not a `.cast3`
file. There is no driver that does parse→elaborate→interpret in
one step from a `.cast3` input. This could be:

- A driver `.scm` file that casts3interp loads, or
- A new subcommand `cast3interp interpret file.cast3`

## 5. What's Needed for verify-packages.sh Integration

There is no `verify-packages.sh` script currently. The existing
verification scripts are:

| Script | Purpose |
|--------|---------|
| `verify-minimips.sh` | Clean rebuild + MiniMIPS golden test (compiled path) |
| `verify-types.sh` | Rebuild + all type tests (compiled path) |
| `verify-design.sh` | Verify a specific design |
| `verify-port-keyword-regression.sh` | Quality gate against baseline |

To run MiniMIPS through the interpreter instead of cast3c → M3 →
cm3, the following would be needed:

1. **Fix the `eval` statement blocker** — without this, no test
   can run.

2. **Fix multi-process resolution** — MiniMIPS has multiple
   modules (MipsTypes, MipsSeq, etc.) that must all be resolved.

3. **Create a verify-interp.sh** script that:
   - Builds cast3fe (parser)
   - Builds cast3runtime + cast3interp
   - Runs `run-interp-tests.sh` for unit tests
   - Runs MiniMIPS through the interpreter (like
     `run-minimips-test.sh` does for the MIPS-specific path)

4. **Add cast3runtime and cast3interp to the rebuild chain**
   in verify-minimips.sh (between step 9 "cast3 templates" and
   step 10 "MiniMIPS"), or to a new verify-packages.sh.

5. **Switch run-interp.sh to use cast3interp** instead of
   standalone mscheme, so Cast* runtime types are available.

### Estimated effort

| Item | Difficulty |
|------|-----------|
| Fix `eval` wrapper (one case in interp-stmt) | Small |
| Fix multi-process `find-leaf-proc` | Medium |
| Switch run-interp.sh to cast3interp | Small |
| Create verify-interp.sh script | Small |
| Add cast3runtime+interp to rebuild chain | Small |
| Add `cast3interp interpret` subcommand | Medium |

The `eval` statement fix is the gating item — everything else
is infrastructure work that can proceed once the interpreter
can actually execute tests.

## 6. Test Infrastructure

165 interpreter tests exist in `cast3/tests/interp/`:

- Each test: `Foo.cast3` + `Foo.expected-output`
- Some tests have `.run` scripts (custom invocation)
- Some have `-ffi.scm` files (pre-interpretation Scheme)
- Some have `.inputs` files (channel input data)
- Runner: `cast3/scripts/run-interp-tests.sh`
  (supports `--update` to regenerate expected outputs)

The expected outputs include interpreter trace lines like
`Out!42` (channel sends) alongside `print` output. The test
runner strips the flat-design S-expression prefix and normalizes
process/step-limit lines.
