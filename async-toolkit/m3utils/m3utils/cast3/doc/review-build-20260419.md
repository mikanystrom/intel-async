# Critical Review: Build System and Dependencies

Date: April 19, 2026.
Agent: B.

---

## 1. cast3/parse/src/m3makefile

```
import ("libm3")
import ("cit_util")
import ("parserlib")
Token("cast3")
Lexer("cast3","cast3")
Parser("cast3","cast3")
Extended("cast3LexExt")
Extended("cast3ParseExt")
implementation ("Main")
program ("cast3fe")
```

### Build test

```
$ cd cast3/parse/src && cm3 -override
kext ../src/cast3ParseExt.e
../src/cast3ParseExt.e line 422: parameter out of range: $1
Fatal Error: package build failed
```

**Finding #1 (CRITICAL)**: The parser **cannot be rebuilt from
source**. The `kext` tool (keyword extractor from parserlib)
fails on line 422 of cast3ParseExt.e because the `instantiated`
production references `$1` and `$2` but the corresponding
grammar production in cast3.y was removed when `qualified_name`
was simplified from 5 alternatives to 2. The stale semantic
actions cause a build failure.

The existing binary `cast3/parse/ARM64_DARWIN/cast3fe` was built
before the grammar was simplified and still works. But any
grammar change requires a full rebuild, which currently fails.

**Finding #2 (HIGH)**: `import("parserlib")` depends on the CM3
`parserlib` package and its `cit_util` dependency. These are
local packages (`recursiveparse` is overridden in m3overrides).
The build chain is:
```
parserlib → recursiveparse → kext (keyword extractor)
                           → kgen (parser generator)
```
All three must be built and installed for the parser to build.

**Finding #3 (LOW)**: `import ("libm3")` has a space inside
the parens. Other m3makefiles use `import("libm3")` without
the space. Inconsistent but harmless — Quake ignores whitespace
inside parens.

---

## 2. cast3/runtime/src/m3makefile

### File inventory check

Every .i3 and .m3 file in the directory is accounted for in the
m3makefile (either as Module, interface, or commented out).

| In m3makefile | On disk | Match? |
|--------------|---------|--------|
| Module("CastObject") | CastObject.{i3,m3} | OK |
| interface("CastOrdinalRep") | CastOrdinalRep.i3 | OK |
| Module("CastOrdinal") | CastOrdinal.{i3,m3} | OK |
| Module("CastNumeric") | CastNumeric.{i3,m3} | OK |
| interface("CastIntRep") | CastIntRep.i3 | OK |
| Module("CastInt") | CastInt.{i3,m3} | OK |
| Module("CastNat") | CastNat.{i3,m3} | OK |
| interface("CastBitsRep") | CastBitsRep.i3 | OK |
| Module("CastBits") | CastBits.{i3,m3} | OK |
| Module("CastSbits") | CastSbits.{i3,m3} | OK |
| interface("CastBoolRep") | CastBoolRep.i3 | OK |
| Module("CastBool") | CastBool.{i3,m3} | OK |
| interface("CastStringRep") | CastStringRep.i3 | OK |
| Module("CastString") | CastString.{i3,m3} | OK |
| Module("CastNil") | CastNil.{i3,m3} | OK |
| Module("CastEnum") | CastEnum.{i3,m3} | OK |
| Module("CastRecord") | CastRecord.{i3,m3} | OK |
| Module("CastArray") | CastArray.{i3,m3} | OK |
| Module("CastSet") | CastSet.{i3,m3} | OK |
| Module("CastRepresentation") | CastRepresentation.{i3,m3} | OK |
| Module("CastSeq") | CastSeq.{i3,m3} | OK |
| Module("CastMap") | CastMap.{i3,m3} | OK |
| Module("CastOption") | CastOption.{i3,m3} | OK |
| Module("CastM3") | CastM3.{i3,m3} | OK |
| interface("CastPort") | CastPort.i3 | OK |
| Table("AtomCastPort",...) | (generated) | OK |
| interface("CastChannel") | CastChannel.i3 | OK |
| % Module("CastProcess") | CastProcess.{i3,m3} | Commented out — OK (external deps) |
| % interface("CastProcessRep") | CastProcessRep.i3 | Commented out — OK |

### Build test

```
$ cd cast3/runtime/src && cm3 -override
 -> archiving libcast3runtime.a
```

**Builds successfully** with 0 errors, 18 warnings.

**Finding #4 (MEDIUM)**: `import("mpz")` depends on the system
Mpz package. The m3overrides file has `%override("mpz", ...)`
commented out, meaning Mpz must be installed in the CM3 package
pool. The comment says "moved to cm3 m3-libs/mpz" — this is
correct for the current CM3 install.

**Finding #5 (LOW)**: The m3makefile has no comment explaining
the Module ordering. The order matters because CM3 processes
files sequentially and later modules can reference earlier ones.
The current order is correct (CastObject before CastOrdinal
before CastNumeric, etc.).

---

## 3. cast3/cast3c/src/m3makefile

```
import("cspclib")
import("parseparams")
implementation("Main")
program("cast3c")
```

### Build test

Builds successfully (no M3 compilation errors).

**Finding #6 (MEDIUM)**: cast3c imports `cspclib` which is the
full cspc compiler library (all 53+ .scm files plus the M3
mscheme driver). This is a HEAVY dependency — the entire
cspc/csp simulation infrastructure. The m3overrides has:
```
override("cspclib", TOP & "/csp")
```
This means cspclib must be built before cast3c.

**Finding #7 (LOW)**: No `import("cast3runtime")` — cast3c does
not use the Cast* types directly. It generates M3 code that will
link against cast3runtime at a later stage. This is intentional.

**Finding #8 (MEDIUM)**: The `cast3c` program is an M3 binary
that embeds mscheme and loads Scheme files at runtime. The
Scheme files (`cast3c-adapter.scm`, `cast3c-driver.scm`, etc.)
are NOT compiled into the binary — they are loaded from the
filesystem via `(load "path")`. The paths are resolved relative
to the cast3c driver script, not the binary. This means the
binary alone is not portable — it requires the Scheme source
tree at the expected path.

---

## 4. cast3/elaborate/src/ — build files

**No m3makefile exists.** The elaborator is pure Scheme, loaded
at runtime by mscheme. There is no M3 compilation step.

Build mechanism:
- The `cast3c-driver` shell script loads the Scheme files:
  ```
  (load "types.scm")
  (load "env.scm")
  (load "generics.scm")
  (load "elaborate.scm")
  ```
- The `run-all-tests.sh` script verifies they load without
  error.
- There is a `run-full-pipeline.sh` for batch processing.

**Finding #9 (LOW)**: The elaborator's "build" is just "does it
load?" There is no type checking, no compilation, no linking.
Scheme errors are only caught at runtime. This is inherent to
the mscheme approach.

---

## 5. cast3/scripts/run-all-tests.sh — coverage

### Test suites covered

| Suite | What it tests | Parallel? |
|-------|--------------|-----------|
| parser_positive | .cast3 → .expected.sexp diff | Yes |
| parser_error | .cast3 with .expected-error | Yes |
| ops | cast3/tests/ops/ operator tests | Yes |
| manual_walk | cast3/tests/manual-walk/ | Yes |
| interactions | cast3/tests/interactions/ | Yes |
| chapter_tests | cast3/tests/ch*/ | Yes |
| mips_hex | MiniMIPS hex execution | Yes |
| design_parse | cast3/designs/ parsing | Yes |
| multifile | cast3/tests/multifile/ | Yes |
| lean_build | `lake build` (Lean proofs) | Yes |
| cast3c_unit | cast3c Scheme unit tests | Yes |
| cast3c_buffer | Buffer compilation through adapter | Yes |

**Finding #10 (HIGH)**: Missing test suites:

| Missing | Impact |
|---------|--------|
| **Elaboration tests** | No suite runs the elaborator on test files. The parser positive tests only check parsing, not elaboration. The elaborator has known semantic error tests (cast_err_*, dup_ident, etc.) but run-all-tests.sh doesn't exercise them. |
| **Interpreter tests** | `run-interp-tests.sh` exists but is not called from run-all-tests.sh. |
| **cspc regression** | `check-cspc-no-regression.sh` exists but is not called from run-all-tests.sh. |
| **Runtime build** | No suite verifies that `cast3runtime` compiles. |
| **Interop demos** | cast3/cast3c/tests/interop/ not tested. |

**Finding #11 (MEDIUM)**: The `MSCHEME` path is hardcoded:
```
MSCHEME="/Users/mika/cm3/install/bin/mscheme"
```
This breaks on any machine where mscheme is not at that exact
path. Should use `command -v mscheme` or an environment variable.

**Finding #12 (MEDIUM)**: The `CAST3FE` path is hardcoded to
`ARM64_DARWIN`:
```
CAST3FE="$CAST3_DIR/parse/ARM64_DARWIN/cast3fe"
```
This breaks on AMD64_LINUX. Should probe both targets.

**Finding #13 (LOW)**: The `cast3c_buffer` test loads
`cast3c-adapter.scm` directly without the full cspc.scm
infrastructure. This means it tests the adapter in isolation
but not the full compilation pipeline. Acceptable as a smoke
test.

---

## 6. cast3/scripts/queue-runner.sh — robustness

### Positive aspects
- `set -euo pipefail` for strict error handling
- Configurable `POLL_INTERVAL`, `COOLDOWN`, `MODE`
- Runtime mode changes via file (`/tmp/cast3-queue-mode`)
- Dependency tracking via `# DEPENDS:` headers
- Prompt archiving for post-mortem analysis
- Supervisor notification via tmux
- Clean shutdown via trap

### Issues

**Finding #14 (MEDIUM)**: The `agent_is_busy` function detects
busyness by grepping for "esc to interrupt" in the tmux pane
capture. This is fragile — it depends on the exact Claude Code
CLI prompt format. If the CLI changes its prompt text, all
agents will appear idle.

**Finding #15 (LOW)**: The `sed -i '' '1d'` (BSD sed) for
queue popping is not atomic. If the queue runner is killed
between the head read and the sed, the front item is lost.
Acceptable for the current low-throughput use case.

**Finding #16 (LOW)**: Dependencies are checked by grepping
queue files for the prompt filename. If two prompts have
similar names, `grep -Fxq` exact match prevents false positives.
Correct.

---

## 7. Top-level m3overrides

### cast3-relevant entries

```
override("cspsimlib", TOP & "/csp")
override("cspgrammar", TOP & "/csp")
override("cspparse", TOP & "/csp")
override("cspclib", TOP & "/csp")
override("mdd", TOP & "/csp")
override("cast3c", TOP & "/cast3")
override("runtime", TOP & "/cast3")
```

**Finding #17 (HIGH)**: The override for the runtime uses
the generic name `"runtime"`:
```
override("runtime", TOP & "/cast3")
```
This means ANY m3makefile that does `import("runtime")` will
resolve to `cast3/runtime/`. This is dangerously generic — if
any other package in the m3utils tree has
`import("runtime")`, it would get cast3runtime instead of what
it expects. The override should use a more specific name like
`"cast3runtime"` with a matching rename of the m3makefile's
`library("cast3runtime")`.

However, looking at the m3makefile: it declares
`library("cast3runtime")` — not `library("runtime")`. The
override name `"runtime"` maps the import name to the directory.
So `import("runtime")` resolves to `cast3/runtime/`, which
builds `libcast3runtime.a`. The import name is "runtime" but
the library name is "cast3runtime". These are different namespaces
in CM3. Still, the generic name is risky.

**Finding #18 (LOW)**: There is a symlink structure:
```
cast3/cast3runtime/ARM64_DARWIN -> ../runtime/ARM64_DARWIN
cast3/cast3runtime/src -> ../runtime/src
```
This means `override("cast3c", TOP & "/cast3")` makes the
cast3c build look for packages at `cast3/`. The cast3c
m3makefile does `import("cspclib")` which resolves via the csp
overrides, NOT via cast3. This is correct because cast3c doesn't
directly import the cast3runtime.

---

## 8. Circular dependencies

### Package dependency graph

```
mpz (external, system)
  ↑
libm3 (CM3 standard library)
  ↑
cast3runtime (cast3/runtime/src/) — imports libm3, mpz
  (no downstream M3 packages import cast3runtime yet)

parserlib, cit_util, recursiveparse (tools)
  ↑
cast3fe (cast3/parse/src/) — imports libm3, cit_util, parserlib

cspsimlib, cspgrammar, cspparse (csp libraries)
  ↑
cspclib (csp/src/) — the cspc compiler library
  ↑
cast3c (cast3/cast3c/src/) — imports cspclib, parseparams
```

**No circular dependencies found.** The dependency graph is a
clean DAG:
1. System packages (mpz, libm3)
2. csp libraries (cspsimlib, cspgrammar, cspparse → cspclib)
3. cast3runtime (independent of csp)
4. cast3fe (independent of csp and cast3runtime)
5. cast3c (depends on cspclib)

**Finding #19 (MEDIUM)**: cast3c does NOT depend on
cast3runtime at the M3 level. The Cast* types are used only
at the FFI boundary, which is established at runtime (not
compile time). This means the FFI demos can't compile through
cast3c until a linking step is added.

---

## 9. Build order

### Required build order

```
1. System packages (mpz, libm3)        — pre-installed
2. parserlib, cit_util, recursiveparse  — pre-installed
3. csp libraries in order:
   a. cspgrammar
   b. cspsimlib
   c. cspparse
   d. mdd
   e. cspclib
4. cast3/parse/src (cast3fe)            — BROKEN (see Finding #1)
5. cast3/runtime/src (cast3runtime)     — builds OK
6. cast3/cast3c/src (cast3c)            — builds OK (needs cspclib)
7. cast3/formal (Lean proofs)           — lake build
```

Steps 4-6 are independent of each other (no cross-dependencies).
Step 7 is fully independent (Lean, not M3).

**Finding #20 (LOW)**: There is no top-level Makefile or build
script that builds all cast3 packages in order. The existing
top-level `Makefile` in m3utils builds the entire m3utils tree,
which includes the csp libraries but does not list the cast3
packages. Users must build each cast3 package manually:
```
cd cast3/parse/src && cm3 -override
cd cast3/runtime/src && cm3 -override
cd cast3/cast3c/src && cm3 -override
```

---

## Summary

| # | Finding | Severity |
|---|---------|----------|
| 1 | Parser CANNOT be rebuilt from source (kext fails on stale .e) | **CRITICAL** |
| 2 | Parser build chain (parserlib → kext → kgen) is complex | HIGH |
| 10 | run-all-tests.sh missing: elaboration, interpreter, cspc regression, runtime build | HIGH |
| 17 | m3overrides uses generic name "runtime" for cast3runtime | HIGH |
| 4 | runtime depends on system Mpz package | MEDIUM |
| 6 | cast3c depends on full cspclib (heavy) | MEDIUM |
| 8 | cast3c Scheme files loaded at runtime from filesystem paths | MEDIUM |
| 11 | run-all-tests.sh: MSCHEME path hardcoded | MEDIUM |
| 12 | run-all-tests.sh: CAST3FE path hardcoded to ARM64_DARWIN | MEDIUM |
| 14 | queue-runner: agent busyness detection is fragile | MEDIUM |
| 19 | cast3c has no M3-level dependency on cast3runtime | MEDIUM |
| 3 | Whitespace in import ("libm3") | LOW |
| 5 | runtime m3makefile has no ordering comments | LOW |
| 7 | cast3c doesn't import cast3runtime (by design) | LOW |
| 9 | Elaborator has no compilation step (Scheme) | LOW |
| 13 | cast3c_buffer test is smoke test only | LOW |
| 15 | Queue pop not atomic | LOW |
| 16 | Queue dependency matching uses exact match | LOW |
| 18 | Symlink structure for cast3runtime | LOW |
| 20 | No top-level build script for all cast3 packages | LOW |

### By severity

| Severity | Count |
|----------|-------|
| CRITICAL | 1 |
| HIGH | 3 |
| MEDIUM | 7 |
| LOW | 9 |
| **Total** | **20** |

### Top 3 Actions

1. **Fix the parser build** — reconcile cast3ParseExt.e with
   cast3.y so `kext` succeeds. This is the #1 blocker for any
   grammar changes.

2. **Add elaboration and interpreter test suites** to
   run-all-tests.sh.

3. **Rename the "runtime" override** to "cast3runtime" for
   safety.
