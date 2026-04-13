# Multi-File Elaboration: Adversarial Acceptance Test Report

**Date**: 2026-04-12
**Tester**: Agent B (adversary)
**Feature under test**: Multi-file elaboration (Phases 1-5)

## Summary

| Category | Tests | Pass | Bug | Note |
|----------|-------|------|-----|------|
| Diamond import | 1 | 1 | 0 | Cache works correctly |
| Re-export | 1 | 1 | 0 | Types flow through intermediary |
| Shadowing | 1 | 1 | 0 | Local shadows import correctly |
| Deep chain (5 levels) | 1 | 1 | 0 | Transitive imports work |
| Mutual dependency | 1 | 1 | 0 | Non-cyclic mutual deps OK |
| Generic cross-file | 1 | 0 | 1 | **BUG: generic not found** |
| Strap cross-file | 1 | 0 | 1 | **BUG: strap value lost** |
| Broken import | 1 | 0 | 1 | **BUG: silent failure** |
| Module without interface | 1 | 1 | 0 | Graceful handling |
| Empty import | 1 | 1 | 0 | Correct behavior |
| **Total** | **10** | **7** | **3** | |

## Bugs Found

### BUG-1: Generic instantiation across files fails

**Severity**: High
**Category**: generic_cross_file
**Reproduction**: `cast3c tests/multifile/adversarial/generic_cross_file/user.cast3 --elaborate -I tests/multifile/adversarial/generic_cross_file`
**Error**: `elaborate: generic not found "GenBuffer"`
**Root cause**: When file B does `interface Buf8 = GenBuffer(8) end Buf8.`, it needs `GenBuffer` to be registered in the global env as a generic-interface. The import from gen_buffer.cast3 registers the interface record but apparently not the generic template.
**Impact**: Any design that uses generics across file boundaries is broken.

### BUG-2: Strap value not propagated across file boundary

**Severity**: Medium
**Category**: strap_cross_file
**Reproduction**: `cast3c tests/multifile/adversarial/strap_cross_file/user.cast3 --elaborate -I tests/multifile/adversarial/strap_cross_file`
**Symptom**: The flat-design output shows `(strap-bindings (Pos))` — the strap port name appears but the value `3` is missing. Should be `(strap-bindings ("Pos" . 3))`.
**Root cause**: When the strap-port type is resolved across a file boundary, the instance's actuals/bindings splitting may not correctly identify the strap value.
**Impact**: Strap ports work within a single file but fail across file boundaries.

### BUG-3: Import of parse-failing file is silent

**Severity**: Low
**Category**: degenerate
**Reproduction**: `cast3c tests/multifile/adversarial/degenerate/user_broken.cast3 --elaborate -I tests/multifile/adversarial/degenerate`
**Symptom**: The elaborator prints `elaborate: parse failed for .../broken.cast3` but continues without error. The `*elab-errors*` list is empty.
**Impact**: A typo in an imported file is silently ignored. The user sees a confusing "import not found" warning rather than a parse error with line number.
**Recommendation**: Parse failures in imported files should be promoted to elaboration errors.

## Tests That Passed

### Diamond import (PASS)
D is loaded once (cached). B and C both see D's types. The types unify correctly. No duplicate loading.

### Re-export (PASS)
Inner → Middle → Outer chain works. Outer can access `Middle.word` which resolves to Inner's `bits[32]`.

### Shadowing (PASS)
Local `type T = bits[16]` correctly shadows `Base.T = bits[8]`. Qualified access `Base.N` still works.

### Deep chain (PASS)
5-level chain (Level0 → Level1 → ... → Level4) elaborates correctly. Each level's const `VAL` is incremented.

### Mutual dependency (PASS)
TypeA imports TypeB, which doesn't import TypeA. Not a cycle — correctly resolved.

### Module without interface (PASS)
Importing a module-only file is accepted (the module is silently ignored since it has no interface to export).

### Empty import (PASS)
Importing a file with no declarations produces an empty flat-design. Correct behavior.

## Tests Not Written (Deferred)

- Name collision (two files with same interface name): not tested because file naming makes collision unlikely (import resolves to a specific file).
- from-import collision: depends on name collision being possible.
- Search-path priority: would need files in multiple directories; deferred.
- Large-scale stress (20+ files): deferred.
