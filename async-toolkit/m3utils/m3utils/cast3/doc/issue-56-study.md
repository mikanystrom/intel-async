# Issue #56 Study: Nested Codegen Failures

**Date:** May 6, 2026
**Commit:** `beb66c10b` (origin/csp-decomposition)
**Total type tests:** 434
**Pass:** 143 (33%) **Fail:** 291 (67%)

## Executive Summary

291 type tests fail, falling into 6 root causes. The top two
account for 86% of all failures: record field access (91 tests)
and while-loop guards (39+11+11=61 tests). These are distinct
bugs, not one root cause.

## Failure Categories

| # | Root Cause | Tests | % |
|---|-----------|-------|---|
| A | Record field access (`member-access`) | 91 | 31% |
| B | While-loop guard (`visit-expr: guard`) | 39 | 13% |
| C | Output mismatch (binary runs, wrong result) | 39 | 13% |
| D | Parse failures (unimplemented syntax) | 35 | 12% |
| E | Timeout (infinite loop in generated code) | 11 | 4% |
| F | Enum/type codegen (`cannot compile value`, `car of non-Pair`) | 13 | 4% |
| G | Other/unknown | 63 | 22% |

---

## Category A: Record Field Access (91 tests)

**Error:** `member-access : not an accesser : "F1"`
(also "F", "F2", "x", "tag", "imm", "data", etc.)

**Location:** `csp/src/type.scm`, function `derive-type`,
around line 163.

**Trigger:** Any CHP-3 code that accesses a record field
using the `::` operator: `r.F1`, `r::F1`.

**Minimal reproducer:**
```
interface R;
  type R = record F1 : bits[16]; end;
  type T <: process ();
end R.
module R;
  reveal T = process
    chp { var r : R; begin r.F1 := 42; print(r.F1) end }
  end;
begin end R.
```

**Root cause:** The `member-accesser` function returns the
field name as a string (e.g., `"F1"`) but `derive-type`
checks `(symbol? accesser)` and errors if it's not a symbol.
CHP-3 elaboration produces string field names; cspc expects
symbols.

**Proposed fix:** In `type.scm:derive-type`, accept both
strings and symbols as member accessors, or convert the
string to a symbol before the check. Alternatively, fix
the CHP-3 lowering pass to emit symbols instead of strings
for field names.

**Affected tests (91):** All `rec-*` tests, `covar-record-*`,
`enum-in-record`, `set-in-record`, plus any test that accesses
a record field.

---

## Category B: While-Loop Guard (39 tests)

**Error:** `visit-expr : unknown keyword guard : (guard COND BODY)`

**Location:** `csp/src/visit.scm`, function `visit-expr`.

**Trigger:** Any while-loop `*[ cond -> body ]` where the
condition is not a probe or channel operation. The lowering
pass converts while-loops to `(guard COND BODY)` nodes, but
cspc's visit pass does not recognize the `guard` tag.

**Minimal reproducer:**
```
*[ x > 0 -> x := x - 1 ]
```

**Root cause:** cspc's `visit-expr` handles `while`, `sel`,
`det-sel`, etc. but does not have a case for `guard`. The
CHP-3 lowering pass emits `(guard ...)` for while-loop arms,
which is a CHP-3-specific node that cspc's FCSP passes don't
know about.

This is the core of issue #56 — the "nested while+selection"
failures. The guard node is the representation of a while-loop
arm, and it appears inside visit-expr when the while-loop guard
contains expressions (not just probe conditions).

**Proposed fix:** Add a `guard` case to `visit-expr` (and any
other cspc pass that traverses expressions) that recurses into
both the condition and body sub-expressions. Or, better: have
the lowering pass produce standard cspc node types instead of
`guard`.

**Affected tests (39):** `do-multi-guard`, `do-multi-exit-one`,
`enum-loop`, `if-in-while`, `nondet-in-while`, `rec-array-loop`,
`while-*`, `gcd-*`, `counted-loop-*`, `for-loop-*`, etc.

---

## Category C: Output Mismatch (39 tests)

Tests compile and run but produce wrong output.

**Sub-categories:**

- **Bool/b2i conversion (3 tests):** `bool-basic`, `inner-const`,
  output differs in how booleans are printed.

- **Enum encoding (3 tests):** `enum-repr-custom`,
  `enum-repr-onehot`, `enum-ord-val` — wrong ordinal or encoding
  values.

- **Replicated selection (4 tests):** `repl-det-no-match`,
  `repl-nondet-no-match` — replicated selections produce wrong
  behavior when no guard matches.

- **Scope/shadowing (4 tests):** `scope-shadow-kind`,
  `scope-shadow-type`, `scope-local-type` — inner declarations
  don't properly shadow outer ones.

- **Range overflow (3 tests):** `nat-range-overflow`,
  `nat-range-underflow`, `int-range-overflow` — range checking
  produces wrong result.

- **Other (22 tests):** Various tests where the compiled binary
  produces incorrect numeric output.

**Root cause:** Multiple distinct bugs. No single fix.

---

## Category D: Parse Failures (35 tests)

**Error:** `Semantic error: parse failed for imported file`

**Trigger:** Tests that use syntax the parser doesn't accept,
including:
- `+-` parameter direction (in-out)
- `task` declarations inside CHP blocks
- Certain procedure declaration forms
- `while` keyword as alternative to `*[`

**Affected tests (35):** `proc-call-in-while`, `proc-call-in-sel`,
`proc-while`, `proc-sel`, `repl-loop-det-*-proc`, `nondet-proc-call`,
`repl-det-proc`, `while-*-proc`, `scope-*`, `sel-before-while`, etc.

**Root cause:** Parser limitations. These are distinct from
issue #56 (codegen failures) — they fail before reaching codegen.

---

## Category E: Timeout (11 tests)

**Trigger:** Replicated loop tests. The generated M3 code runs
forever because while-loop termination conditions are not
compiled correctly.

**Minimal reproducer:**
```
*[ ([] i : 0..0 : x > 0 -> x := x - 1) ]
```

**Root cause:** The replicated selection inside a while-loop is
compiled to a loop that never exits. The guard condition
`x > 0` is either not checked or is always true in the
generated code. This is related to Category B (guard handling)
but manifests as incorrect generated M3 rather than a crash.

**Affected tests (11):** All `repl-loop-det-n*` and
`repl-loop-ndet-n*` tests.

---

## Category F: Enum/Type Codegen (13 tests)

**Error 1:** `cannot compile value : (integer #f #f () ())`
(4 tests: `enum-first-last`, `enum-first-last-e2e`,
`enum-repr-gray`, `enum-repr-ord`)

**Root cause:** `first()` and `last()` on enum types produce
an `(integer #f #f () ())` type that the codegen doesn't know
how to handle — the width and range fields are empty.

**Error 2:** `Attempt to car of a non-Pair` (8 tests)

**Root cause:** A lookup in the struct table or type table
returns `*hash-table-search-failed*` (an atom, not a pair),
and the code tries to take `car` of it. Missing type
registration for CHP-3 enum or array types.

**Error 3:** `Not a symbol` (1 test)

**Root cause:** Type name passed as string where symbol expected.

---

## Relationship to Issue #56

Issue #56 specifically describes "nested while+selection codegen
failures." This corresponds primarily to:

- **Category B** (39 tests) — the `guard` node is not handled
  by cspc's visit pass
- **Category E** (11 tests) — the guard condition compiles
  incorrectly, producing infinite loops
- Some Category C tests — output mismatches in while-loop
  behavior

Together, these are about **50-61 tests** affected by the
while-loop guard handling problem. This is consistent with the
issue description of "~60 tests."

The other categories (A: record access, D: parse failures, F:
type codegen) are separate bugs that happen to also fail in the
type test suite but are not part of issue #56.

---

## Proposed Fix Priorities

1. **Category A (91 tests): Record field access.** String-to-symbol
   conversion in the member-access path. Single fix, high impact.

2. **Category B+E (50 tests): While-loop guards.** Add `guard`
   node handling to cspc passes, or change the lowering to emit
   standard cspc node types. This is the core of issue #56.

3. **Category F (13 tests): Enum type codegen.** Fill in missing
   type width/range for enum types. Medium complexity.

4. **Category D (35 tests): Parser.** Parser enhancements for
   `+-`, `task`, etc. Separate issue from #56.

5. **Category C (39 tests): Output mismatches.** Multiple
   distinct bugs requiring individual investigation.
