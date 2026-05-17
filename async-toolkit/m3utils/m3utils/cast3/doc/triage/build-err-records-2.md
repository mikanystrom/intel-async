# Triage: Record Type Build Errors (Batch 2)

Date: 2026-05-16

## Summary

6 tests investigated. Two root causes:

| Root Cause | Tests Affected | Category |
|-----------|---------------|----------|
| Compiler: record type name as string vs Atom.T | 5 | String/symbol mismatch |
| Elaborator: import not registered before qualified access | 1 | Import resolution |

## Individual Test Results

### rec-import-scope

**Source:** Imports `RecImportDefs` (exports record type `R`), uses qualified access
`RecImportDefs.R` inside CHP block.

**Error:**
```
ERROR: Semantic error: interface 'RecImportDefs' not imported. Cannot access 'RecImportDefs.R'.
```

**Root cause:** The `import RecImportDefs` declaration in the module body is not
registered in the elaborator's import table before qualified type references are
resolved. This is a distinct import-timing bug.

---

### rec-module-level

**Source:** Record type `R` declared in interface (full definition, not opaque),
used as local variable inside CHP block.

**Error:** `ERROR: cast3c -c: Not of type Atom.T : "R"`

**Root cause:** Record type name from interface stored as string, not interned atom.

---

### rec-nest-unbounded

**Source:** Nested records: `payload` (nat + bits[8]) inside `wrapper` (bits[4] + payload).
Tests nested field access including unbounded nat with large shift.

**Error:** `ERROR: cast3c -c: Not of type Atom.T : "payload"`

**Root cause:** Same — first record type name fails Atom.T check.

---

### rec-represents-onehot

**Source:** Enum with `represents ... as onehot`, record `R` holding a `phase_oh` field.
Tests `rep`/`abstract`/`ord` on record fields.

**Error:** `ERROR: cast3c -c: Not of type Atom.T : "R"`

**Root cause:** Same — record type fails before represents logic is reached.

---

### rec-set-field

**Source:** Record `R` with a `set of color` field and a `bits[8]` tag. Tests set
membership on record field.

**Error:** `ERROR: cast3c -c: Not of type Atom.T : "R"`

**Root cause:** Same — record type name as string.

---

### rec-task-var-param

**Source:** Record `pair`, CHP task `fill` with `+-pair` VAR parameter and two inputs.
Tests task with record-typed parameter.

**Error:** `ERROR: cast3c -c: Not of type Atom.T : "pair"`

**Root cause:** Same — record type name as string.

---

## Root Cause Classification

### 1. Record type name Atom.T mismatch (5 tests)

ALL tests with named record types fail identically. The type name flows as a string
through `symtab-all-record-types` → `cast3c-register-structs-with-cspc!` → `atom-hash`.
Same root cause as records batch 1.

### 2. Import timing (1 test)

`rec-import-scope`: module-level `import` declaration not registered before qualified
type lookup occurs. The import exists syntactically but the elaborator hasn't processed
it by the time `RecImportDefs.R` is accessed.
