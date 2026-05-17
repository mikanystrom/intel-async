# Triage: Record Type Build Errors (Batch 1)

Date: 2026-05-16

## Summary

11 tests investigated. Two distinct root causes:

| Root Cause | Tests Affected | Category |
|-----------|---------------|----------|
| Codegen: named record type as string vs Atom.T | 9 | String/symbol mismatch |
| Codegen: anonymous record field name type mismatch | 2 | Anonymous records |

## Individual Test Results

### rec-1f-bits4

**Source:** `type R = record F : bits[4]; end`. Assigns `r::F := 15`, prints.

**Error:** `ERROR: cast3c -c: Not of type Atom.T : "R"`

---

### rec-2f-bits1-bool-t

**Source:** `type R = record F1 : bits[1]; F2 : bool; end`. Two fields.

**Error:** `ERROR: cast3c -c: Not of type Atom.T : "R"`

---

### rec-2f-bits16-nat-unb

**Source:** `type R = record F1 : bits[16]; F2 : nat; end`.

**Error:** `ERROR: cast3c -c: Not of type Atom.T : "R"`

---

### rec-2f-bits32-bits8

**Source:** `type R = record F1 : bits[32]; F2 : bits[8]; end`.

**Error:** `ERROR: cast3c -c: Not of type Atom.T : "R"`

---

### rec-2f-bits8-bool-t

**Source:** `type R = record F1 : bits[8]; F2 : bool; end`.

**Error:** `ERROR: cast3c -c: Not of type Atom.T : "R"`

---

### rec-2f-bool-f-bits8

**Source:** `type R = record F1 : bool; F2 : bits[8]; end`.

**Error:** `ERROR: cast3c -c: Not of type Atom.T : "R"`

---

### rec-2f-int-rng-nat-unb

**Source:** `type R = record F1 : int[-50..50]; F2 : nat; end`.

**Error:** `ERROR: cast3c -c: Not of type Atom.T : "R"`

---

### rec-2f-nat-rng-nat-unb

**Source:** `type R = record F1 : nat[0..100]; F2 : nat; end`.

**Error:** `ERROR: cast3c -c: Not of type Atom.T : "R"`

---

### rec-2f-nat8-bool-t

**Source:** `type R = record F1 : nat[8]; F2 : bool; end`.

**Error:** `ERROR: cast3c -c: Not of type Atom.T : "R"`

---

### rec-anon-multi

**Source:** Two anonymous inline records: `var x : record a : bits[8]; b : bits[8]; end`
and `var y : record p : bits[16]; q : bool; end`.

**Error:** `ERROR: cast3c -c: expected a string, got: a`

**Root cause:** Anonymous record has no type name. Field name symbol `a` reaches a
code path expecting a string.

---

### rec-anon-var

**Source:** Single anonymous inline record: `var x : record a : bits[8]; b : bool; end`.

**Error:** `ERROR: cast3c -c: expected a string, got: a`

**Root cause:** Same — anonymous record field name as symbol where string expected.

---

## Root Cause Classification

### 1. Named record type name as string (9 tests)

ALL named record tests (`type R = record ... end`) fail with the same error:
`Not of type Atom.T : "R"`. The record type name flows through
`symtab-all-record-types` (which converts to string via `keep->string`) and reaches
`cast3c-register-structs-with-cspc!` → `*the-struct-tbl* 'add-entry!` → `atom-hash`
→ `Atom.Hash` which rejects strings.

**Fix:** Convert type name to symbol before passing to cspc:
`(if (string? name) (string->symbol name) name)` in `cast3c-register-structs-with-cspc!`
or make `atom-hash` handle strings.

**Note:** This is the SINGLE MOST IMPACTFUL bug — it blocks ALL record type tests
(~90 tests). Fixing `atom-hash` to accept strings would unblock them all.

### 2. Anonymous record representation (2 tests)

Anonymous records don't have a type name. The codegen path expects a string for
the struct name but receives a symbol (the field name `a`). This is a different
code path from named records.

**Fix:** Generate a synthetic name for anonymous record types, or handle the
nameless case in the struct registration path.
