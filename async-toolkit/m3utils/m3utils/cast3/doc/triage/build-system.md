# Triage: Build System Investigation

Date: 2026-05-16

## Pipeline Overview

```
.cast3 → cast3fe (parser) → S-expression AST → cast3c (compiler) → .i3/.m3 → cm3 → binary
```

## Components

| Component | Location | Role |
|-----------|----------|------|
| `cast3fe` | `cast3/parse/ARM64_DARWIN/cast3fe` | Parser: .cast3 → S-expression |
| `cast3c` | `cast3/cast3c/ARM64_DARWIN/cast3c` | Compiler: parse+elaborate+codegen |
| `cast3.tmpl` | `cast3/src/cast3.tmpl` | Quake template integrating into cm3 |

## cast3c Architecture

A Modula-3 binary with embedded mscheme. On startup:
1. Loads cspc (FCSP compiler) infrastructure (40+ passes)
2. Sets `*language-mode*` to `'chp3`
3. Loads cast3c-specific modules (lower, rangecheck, generics, topology)

Commands:
- `cast3c -c file.cast3` — compile one process to M3
- `cast3c -topology file.cast3` — generate wiring module
- `cast3c -gen-types file.imports...` — generate integer type modules

## cast3.tmpl Procedures

### `cast3_process(name)`
Runs `cast3c -c src/Name.cast3 -o .`
Outputs: `m3__Name.i3`, `m3__Name.m3`, `m3__Name.imports`, `m3__Name.csp`

### `cast3_topology(name)`
Runs `cast3c -topology src/Name.cast3 -o .`
Outputs: `Name.m3` (EXPORTS Main), `Name.imports`

### `cast3_simulation(name)`
Orchestrates full simulation binary:
1. Generate `CspDebug.i3`
2. Instantiate generics (CspChannelOps1, CspCompiledScheduler1)
3. Call `cast3_int_types()` — generate UIntN modules from .imports
4. Register all process modules
5. Declare `program(name)`

## Full Build Sequence (bool-basic example)

| Step | Action | Output |
|------|--------|--------|
| 1 | `cast3c -c BoolBasic.cast3` | m3__BoolBasic.{i3,m3,imports,csp} |
| 2 | `cast3c -topology BoolBasicTest.cast3` | BoolBasicTest.{m3,imports} |
| 3 | Generate CspDebug.i3 | CspDebug.i3 |
| 4 | `cast3c -gen-types *.imports` | UInt1.{i3,m3}, UInt8.{i3,m3}, etc. |
| 5 | cm3 compiles all .m3 sources | .o files |
| 6 | cm3 links | `test` binary |

## Environment Variables

| Variable | Purpose |
|----------|---------|
| `M3UTILS` | Root of m3utils tree (set automatically by cast3.tmpl) |
| `TARGET` | Platform: ARM64_DARWIN or AMD64_LINUX |
| `PATH` | Must include cm3 bin directory |

## Common Build Failure Causes

1. **Parser failure** — cast3fe rejects syntax → "parse failed for imported file"
2. **Elaboration error** — type/import issues → "Semantic error: ..."
3. **Lowering crash** — cspc pass failures → scheme error messages
4. **M3 compile error** — generated code invalid → cm3 reports line/col error
5. **Stale cache** — /tmp/cast3-elab-*.sexp from previous parser version
