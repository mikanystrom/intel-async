# Negative Semantic Tests — April 19, 2026

14 tests for semantic violations that parse correctly but MUST
fail at elaboration time.  Results below.

## Summary

| Result | Count |
|--------|-------|
| Correctly REJECTED | 3 |
| ACCEPTED (elaborator BUG) | 10 |
| CRASHED (internal error) | 1 |

**The elaborator catches only 3 of 14 violations.**

## Detailed Results

### Correctly Rejected (elaborator catches the error)

| Test | Violation | Error message |
|------|-----------|---------------|
| neg-duplicate-type | Two type decls with same name | `identifier 'word' already declared in interface 'DupType'` |
| neg-ghost-type-in-var | `var x : seq of nat` (ghost-only type) | `type 'seq of ...' may only be used in ghost declarations` |

### Crashed (internal error instead of proper diagnostic)

| Test | Violation | Crash message |
|------|-----------|---------------|
| neg-partial-application | Fewer actuals than formals | `Attempt to car of a non-Pair:()` — the elaborator tries to access an empty list instead of reporting a parameter count error |

### ACCEPTED (elaborator bugs — should be rejected)

| Test | Violation | Manual reference |
|------|-----------|-----------------|
| neg-duplicate-export | Two modules export same interface | §7.4: "Only one module may export a given interface" |
| neg-import-not-found | `import NonexistentModule` | §13.1: import resolution failure |
| neg-missing-proc-body | Interface declares proc, module has no body | §7.4: "module must provide bodies for all procedures" |
| neg-no-module | Interface with no backing module | §7.4: "If no module exports, elaboration fails" |
| neg-real-reads-ghost | Real var reads ghost var | §16.1: "Real computation may never read ghost state" |
| neg-reveal-wrong-ports | Reveal with incompatible ports | §5.3: ports must match exactly |
| neg-shadow-both | Name is both import and local binding | §13.4: dot disambiguation error |
| neg-signature-mismatch | Proc body params don't match interface | §7.4.3: "must match exactly" |
| neg-wrong-param-count | Instantiate with wrong number of params | §8.3: "every instantiation must be complete" |
| neg-wrong-param-kind | Pass nat where interface expected | §8.2: parameter kind must match |

### Notes on specific tests

**neg-import-not-found**: The elaborator prints a warning
("import not found") but does NOT record it as an error.
The warning is ignored and elaboration continues.

**neg-no-module**: The elaborator prints a completeness
warning but it's a WARNING, not an ERROR.  The manual says
this should be an elaboration failure (§7.4, line 1323).

**neg-missing-proc-body**: Pass 4.95 checks for `type-opaque`
without reveal and `func-external` without body, but does NOT
check `func-forward` (interface procedure signature) without a
matching module-level definition.

**neg-shadow-both**: The `check-dot-ambiguity!` function exists
and is called for module imports, but it checks `env-lookup-local`
which doesn't find the `const Defs = 99` because at the time
of the check, the const hasn't been processed yet (imports are
processed before body items).

**neg-wrong-param-count/kind**: These crash or silently accept
because the elaborator's generic instantiation doesn't validate
parameter counts or kinds before attempting substitution.

**neg-partial-application**: Crashes with `car of non-Pair:()`
because the code tries to process the empty remaining parameter
list without checking for count mismatch first.

## Test Files

```
cast3/tests/negative/
├── circular/
│   ├── ModA.cast3          Circular import (needs separate files)
│   └── ModB.cast3
├── neg-duplicate-export.cast3
├── neg-duplicate-type.cast3
├── neg-ghost-type-in-var.cast3
├── neg-import-not-found.cast3
├── neg-missing-proc-body.cast3
├── neg-no-module.cast3
├── neg-partial-application.cast3
├── neg-real-reads-ghost.cast3
├── neg-reveal-wrong-ports.cast3
├── neg-shadow-both.cast3
├── neg-signature-mismatch.cast3
├── neg-wrong-param-count.cast3
└── neg-wrong-param-kind.cast3
```

All 14 tests parse successfully (parse is correct — these are
semantically invalid programs, not syntactically invalid ones).
