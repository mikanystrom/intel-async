# Triage: Scope/Shadowing Build Errors

Date: 2026-05-16

## Summary

| Test | Result | Error Type |
|------|--------|-----------|
| scope-forward-type | PASS | — |
| scope-parallel-same | FAIL | Test setup bug (missing file) |
| scope-proc-local-type | FAIL | Parse error (type in proc) |
| scope-shadow-deep | FAIL | Parse error (reserved word) |
| scope-shadow-record | FAIL | Codegen failure |
| scope-shadow-same-type | FAIL | Symbol resolution failure |

## Root Causes

### 1. Missing source file (scope-parallel-same)

```
elaborate: expected (cast3-file ...)
```

The m3makefile references `cast3_process("ScopeParallelSameSource")` but
no such `.cast3` file exists. The test setup is broken — the source is
embedded in the Test wrapper instead of being a separate file.

### 2. Parser: type declarations in procedure bodies (scope-proc-local-type)

```
syntax error near [reserved word: type]
```

Uses `type narrow = bits[4];` inside a procedure body. The parser
grammar does not include local type declarations between `=` and
`var`/`begin` in a procedure.

### 3. Parser: reserved word used as identifier (scope-shadow-deep)

```
syntax error near [reserved word: val]
```

Uses `val` as a type name (`type val = bits[32]`). The identifier
`val` is reserved by the parser (parameter passing mode keyword).
This is a naming conflict, not a scoping bug.

### 4. Codegen failure on type shadowing (scope-shadow-record)

The parser succeeds, but code generation produces an empty `.i3` file
(0 bytes) and broken M3 code. The `-gen-types` phase reports
"wrote 0 type(s)". The type shadow (redefining `pair` with different
fields in an inner scope) confuses the back-end.

### 5. Symbol resolution after variable shadowing (scope-shadow-same-type)

```
cast3c -c: ("retrieve-defn : sym not found : " x_s1)
```

The parser emits correct AST with two distinct `x` variables. The
scope-renaming pass renames the inner `x` to `x_s1`, but the
`retrieve-defn` function in the fold-constants pass cannot find `x_s1`
in the symbol table. Renamed shadow variables are not properly
registered in the definition environment.
