# Bugs found during type test development

## P1: Parser rejects `new(Mod.T())` with empty argument list

**Date:** 2026-04-30

**Symptom:** `new(Bits8Wrap.T())` produces parse error:
```
Bits8WrapTest.cast3:10:30: syntax error near ')'
```

**Workaround:** `new(Bits8Wrap.T)` without parentheses parses and works.

**Expected:** Both forms should be accepted, or at least one should be
documented as canonical. A no-port process instantiation with empty
argument list is the common case for test harnesses.

**File:** `cast3/parse/src/cast3.y` — the `new(...)` production likely
requires at least one argument in the parenthesized form.
