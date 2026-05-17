# Import/Module System Investigation

Date: 2026-05-16

## Architecture

### Compilation Model

Each `.cast3` file is compiled **independently** via `cast3c -c file.cast3 -o . [-search PATH]`.
There is no batch multi-file compilation. The m3makefile uses:

- `cast3_process("Name")` — runs `cast3c -c Name.cast3` (for files with processes)
- `cast3_interface("Name")` — no-op (registers for build system only)
- `cast3_search_path(dir)` — adds to `-search` path for demand-loading

### Import Resolution

When the elaborator encounters `import Foo`:

1. `resolve-import-name!(Foo, global-env)` — if not already loaded
2. `resolve-file-import!(Foo, global-env)` — searches `*elab-search-path*` for `Foo.cast3`
3. Calls `cast3fe` to parse the file
4. Writes result to `$TMPDIR/cast3-elab-import.sexp`
5. Reads it back, calls `register-file-decls!` to bind the interface record

### What Can Be Imported

- Types (opaque and revealed)
- Constants
- Procedures (as part of interface records)
- Generic interfaces/modules

### Qualified Access

`Foo.Bar` resolves by looking up `Foo` as an imported interface, then finding
`Bar` in that interface's exported bindings.

## Test Results

| Test | Status | Notes |
|------|--------|-------|
| import-proc-formal | **PASS** | Imports enum type, uses in proc formal |
| rec-import-scope | **FAIL** | `interface 'RecImportDefs' not imported` |
| type-bound-import-const | **FAIL** | `no compilable process found` |

## Failure Analysis

### rec-import-scope — Import Not Visible During Type-Checking

**Error:** `Semantic error: interface 'RecImportDefs' not imported. Cannot access 'RecImportDefs.R'.`

**Root cause:** Design-level env architecture mismatch between elaboration and type-checking.

During **elaboration (Pass 3)**: The module is processed with a `mod-env` (child of
`global-env`). `import RecImportDefs` resolves the file and registers the interface
in `mod-env` via `env-import!`.

During **type-checking (Pass 5)**: `type-check-process!` is called with `global-env`
directly — NOT `mod-env`. It creates `type-env = make-env(global-env)`. When
`check-qualified-import!` checks if `RecImportDefs` is imported, it walks up the env
chain but `mod-env` was already discarded. The import exists in `global-env`'s imports
(via `resolve-file-import!`) but `env-unit-has-import?` stops before reaching the root.

**Fix options:**
1. Pass `mod-env` (which has the import) to `type-check-process!` instead of `global-env`
2. Record module-level imports on the process S-expression so Pass 5 can reconstruct
   the correct import context

### type-bound-import-const — Wrong m3makefile

**Error:** `cast3c-compile-design!: no compilable process found`

**Root cause:** The test's m3makefile uses `cast3_process("Defs")` which tries to compile
`Defs.cast3` as a process. But `Defs.cast3` is a pure interface file (constants only,
no module or process). Should use `cast3_interface("Defs")` instead.

Additionally, even if the m3makefile were fixed, the constant `Defs.W` used in
`bits[Defs.W]` would likely not be resolved during type elaboration (same issue
as the type-bounds tests: imported constants not folded in type expressions).

## How MiniMIPS Handles Imports

MiniMIPS (`cast3/designs/minimips/src/MipsSeq.cast3`) imports:
```
from MipsTypes import word, addr, regfile_t, ...
import MipsExecute;
import MipsArith;
```

Its m3makefile uses `cast3_interface("MipsTypes")`, `cast3_process("MipsExecute")`, etc.
with `cast3_search_path(path_of(""))`. This works because the `from X import Y`
syntax brings specific names into scope directly (no qualified access needed), and
the demand-loading finds the files via the search path.

## What Works

- `from Foo import Name` — specific name import (resolves on demand)
- `import Foo` — works for elaboration, BUT qualified access (`Foo.Bar`) may fail
  during type-checking due to the env architecture mismatch
- Demand-loading via `-search` path
- Interface records with types, constants, procedure signatures

## What's Broken

- Qualified access (`Foo.Bar`) during type-checking — env discarded between passes
- Constants from imported interfaces in type bound expressions — not folded
- Tests using `cast3_process` for interface-only files — incorrect m3makefile

## Multi-File Test Structure

Tests that need imports typically have:
```
src/
  FooDefs.cast3       # interface with types/constants
  FooTest.cast3       # module that imports FooDefs
  m3makefile          # cast3_interface("FooDefs"), cast3_process("FooTest")
  m3overrides         # include("../../m3overrides")
```

The search path is set to the src directory so demand-loading can find sibling files.
