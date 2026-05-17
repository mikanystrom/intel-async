# Process/Module Level Record Declarations

Date: 2026-05-16

## Question: Where Can Records Be Declared?

| Scope Level | Example | Status |
|-------------|---------|--------|
| Interface level | `type R = record ... end` in `interface Foo` | FAIL (Atom.T bug) |
| Module level | Same, inside `module Foo` | FAIL (Atom.T bug) |
| Process/CHP level | `type local = record ... end` inside `chp {}` | FAIL (wrong-output + deeper issues) |

**No record tests currently pass.** All are blocked by the universal `Not of type Atom.T`
bug in `cast3c-register-structs-with-cspc!`.

## rec-module-level (FAIL build-error)

**Source:** Record `R` (two `bits[8]` fields) declared in interface, used in CHP block.

**Error:**
```
ERROR: cast3c -c: Not of type Atom.T : "R"
```

**Root cause:** Universal record bug — `symtab-all-record-types` returns name as string
`"R"`, passed to `*the-struct-tbl* 'add-entry!` which uses `atom-hash` → `Atom.Hash`.
Strings rejected.

## rec-process-level (FAIL wrong-output)

**Source:** `type local = record x : bits[8]; y : bits[8]; end` declared INSIDE the
`chp {}` block (process-local scope). Assigns fields and prints.

**Expected:** `3\n7`
**Actual:** (empty — no output)

**Root cause — THREE bugs stacked:**

### Bug 1: chp-body extraction drops code

In `cast3c-extract-process` (`cast3c-driver.scm` line 347):
```scheme
((eq? (car node) 'chp)
 (set! chp-body (cadr node)))
```

This takes only the FIRST child of `chp`. When the chp block is
`(chp (type-def local ...) (sequence ...))`, `chp-body` becomes `(type-def ...)` —
the actual code sequence is silently dropped.

**Fix:** `(set! chp-body (cdr node))` to capture ALL chp children.

### Bug 2: type-def lowered to skip

Even if Bug 1 were fixed, `chp3-lower-stmt` at line 982–984 maps `type-def` → `skip`.
The type definition would be discarded during lowering.

### Bug 3: process-local types never reach symtab

Process-local `type-def` is bound to a transient `type-env` in `type-check-process!`
but never stored in `*elab-module-envs*`. So it never reaches the serialized symbol
table and `cast3c-register-structs-with-cspc!` never registers it with cspc.

Even after fixing Bugs 1 and 2, `var r : local` would fail because `local` is unknown
to the struct table.

## Comparison with Named Records at Interface Level

The reference test `rec-1f-nat8` declares `type R = record F : nat[8]; end` at interface
level. It ALSO fails with the same `Not of type Atom.T : "R"` error. There are NO
currently passing record tests — the Atom.T bug is universal.

## Summary of Fixes Needed

| Bug | Location | Impact | Fix |
|-----|----------|--------|-----|
| Atom.T string rejection | `cast3c-driver.scm` / `cspc.scm atom-hash` | ALL ~90 record tests | Convert name to symbol before hash |
| chp-body extraction | `cast3c-driver.scm:347` | Process-level declarations dropped | Use `(cdr node)` not `(cadr node)` |
| Process-local type-def not serialized | `elaborate.scm` / symtab | Process-local records invisible to codegen | Store in `*elab-module-envs*` or serialize |
