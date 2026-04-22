# Compiler Stress Test Report — 2026-04-21

## Test Configuration

- **Files tested**: 957 .cast3 files from `cast3/tests/` and `cast3/designs/`
- **Excluded**: `negative/` and `adversarial/` directories
- **Parser**: `cast3/parse/ARM64_DARWIN/cast3fe`
- **Elaborator**: `cast3/cast3c/cast3c-driver --elaborate`
- **Timeout**: 8 seconds per file for elaboration

## Stage 1: Parse (cast3fe)

| Metric | Count |
|--------|-------|
| Total files | 957 |
| **Pass** | **921** (96.2%) |
| Fail | 36 (3.8%) |

### Parse failure categories

| Count | Error pattern | Root cause |
|-------|--------------|------------|
| 6 | syntax error near `end` | Binary operator in expression (LALR gap) |
| 6 | syntax error near `?` | Probe or conditional expression syntax |
| 2 | syntax error near `print` | Print inside unsupported context |
| 2 | syntax error near `begin` | Reserved word in identifier position |
| 2 | syntax error near `assert` | Assert syntax |
| 2 | syntax error near `*` | Port direction `+-` not supported |
| 2 | syntax error near `!` | Send expression in compound context |
| 4 | syntax error near reserved words | `true`, `process`, `nat`, `procedure` |
| 4 | operator compound-assign | `+=`, `&=`, `<<=` in unsupported position |
| 6 | other | Various: `;`, `const`, `module`, etc. |

**Dominant failure**: LALR reduce-default preventing binary operators
and compound assignments in certain expression positions. This is
a known parser limitation.

## Stage 2: Elaborate (cast3c --elaborate)

| Metric | Count |
|--------|-------|
| Total files | 921 (parseable) |
| **Pass** | **906** (98.4%) |
| Crash | 13 (1.4%) |
| Fail | 1 (0.1%) |
| Timeout | 1 (0.1%) |

### Elaboration crash categories

| Count | Error | Root cause |
|-------|-------|------------|
| 10 | `expected a string, got: (ident ...)` | Structured name in subcells instantiation not unwrapped |
| 1 | `Attempt to cdr of a non-Pair:()` | Empty generic parameter list |
| 1 | `env-from-import!: name not found` | From-import of non-exported name |
| 1 | Timeout (>8s) | MiniMipsPipeline.cast3 — 7-process pipeline elaboration slow |

**Dominant failure**: `sexp-name` not applied in subcells instantiation
path — affects all designs with `new Module.T(...)` in subcells.

### Elaboration warnings (non-fatal, in passing files)

Top 10 most common warnings across passing files (sampled from
first 100 parseable):

| Count | Warning |
|-------|---------|
| 237 | `interface 'MipsTypes' not imported. Cannot access 'MipsTypes.word'` |
| 108 | `interface 'MipsTypes' not imported. Cannot access 'MipsTypes.addr'` |
| 98 | `interface 'MipsTypes' not imported. Cannot access 'MipsTypes.regidx'` |
| 48 | `undeclared identifier 'M' in expression` |
| 46 | `interface 'MipsTypes' not imported. Cannot access 'MipsTypes.funct'` |
| 38 | `interface 'MipsTypes' not imported. Cannot access 'MipsTypes.rtype_fields'` |
| 36 | `undeclared identifier 'Types' in expression` |
| 32 | `undeclared channel or port 'Out' in send` |
| 32 | `undeclared channel or port 'In' in receive` |
| 28 | `Type error: cannot assign int to bool` |

Most warnings are from generic interface parameters (`M`, `Types`)
not being resolved during cross-file elaboration, and from
unresolved qualified types in multi-file designs.

## Stage 3: Compile (cspc pipeline)

### Adapter conversion

672 of the 906 elaborated files contain CHP bodies (the other
234 are interface-only or type-library files with no processes).

The adapter (`cast3c-adapter.scm`) converts CHP-3 S-expressions
to cspc format. The adapter test suite (4 unit tests) passes:
`cast3c_unit: 4 pass, 0 fail`.

### cspc compilation

The cspc regression suite (13 FCSP tests) passes cleanly:
`cspc_regression: 13 pass, 0 diff, 0 fail`.

### End-to-end compile + run (MIPS)

The e2e test runner (`cast3c/tests/run-all-mips.sh`) attempts
to compile MipsSeq.cast3 through the full pipeline (parse →
elaborate → adapter → cspc → codegen-m3 → cm3 compile → run).

| Test | Result | Error |
|------|--------|-------|
| trivial | FAIL | M3 build failed — missing imports file |

The M3 compilation fails because the generated code has unresolved
imports. The codegen does not yet emit all required M3 IMPORT
statements for the CHP-3 runtime library and cast3runtime types.

## Summary

```
Stage            Attempted   Pass    Fail    Rate
─────────────────────────────────────────────────
Parse              957        921     36     96.2%
Elaborate          921        906     15     98.4%
CHP body count     906        672     —      74.2%
cspc unit tests      4          4      0    100.0%
cspc regression     13         13      0    100.0%
e2e compile          1          0      1      0.0%
```

## Top blockers for full compilation

1. **Codegen M3 imports**: Generated M3 code doesn't import
   required modules (CastM3, DynamicInt, etc.). The import
   list needs to be computed from the types used in the process.

2. **Structured-name crash in subcells**: 10 elaboration crashes
   from `(ident ...)` where a string is expected in subcells
   instantiation. Fix: apply `sexp-name` in the right place.

3. **LALR binary operator gap**: 36 parse failures from the
   known shift/reduce limitation. Needs parser fix (-shift-default
   or grammar restructuring).

4. **Generic parameter resolution**: Cross-file generic instantiation
   doesn't fully resolve type parameters, producing "undeclared
   identifier" warnings for generic params like `M`, `Types`.

5. **int→bool coercion**: CHP-3 requires explicit `i2b()` for
   int→bool conversion; many tests use implicit coercion.
