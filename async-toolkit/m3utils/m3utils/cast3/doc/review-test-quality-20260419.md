# Test Quality Review — April 19, 2026

All 74 files in `cast3/tests/manual-walk/` reviewed.

## Overall Status

| Metric | Count |
|--------|-------|
| Total .cast3 files | 74 |
| With .expected.sexp | 73 |
| With .expected-error | 1 |
| Parse PASS | 73 |
| XFAIL (expected error) | 1 |
| Expected-sexp mismatches | **0** |
| Unexpected failures | **0** |

All 73 .expected.sexp files match current parser output exactly.

## 1. Does Each Test Actually Test What Its Filename Says?

### Naming issues found

**ch06-name-mismatch-err.cast3** — Named with `-err` suffix
suggesting it should fail, but it has `.expected.sexp` (not
`.expected-error`) and the parser ACCEPTS it.  The file is:
```
interface Foo;
end Bar.
```
The parser accepts mismatched begin/end names (emits `(interface "Foo")`
using the first name).  This tests that the parser is LENIENT about
name mismatches, not that it rejects them.  **Misleading name.**
Should be `ch06-name-mismatch-lenient.cast3` or should have an
`.expected-error` file if mismatches should be rejected.

**ch07-multi-exports.cast3** — Claims to test multiple exports but
the module has NO `exports` clause:
```
module Multi;
  reveal T = process ...
  end;
begin
end Multi.
```
The parser produces `(exports "Multi")` (implicit self-export).
The file declares `IfA` and `IfB` interfaces but doesn't use
`exports IfA, IfB`.  **Does not test multi-exports.**  Should be
`module Multi exports IfA, IfB;`.

**ch07-task-impl.cast3** — Named for task implementation but
contains no task.  It's a plain buffer process (`*[ var x; L?x;
R!x ]`) identical in structure to `ch07-basic-module.cast3`.
**Does not test task implementation.**

**ch09-from-import-multi.cast3** — Named for multi-name from-import
(`from Lib import A, B;`) but only imports one name:
```
from Lib import A;
```
**Does not test multi-name from-import.**

### Tests that correctly match their names

All other 70 tests accurately describe what they test.  Examples
of well-named tests:
- `ch06-empty-intf` — empty interface (zero decls)
- `ch06-reveal-partial` — partial reveal `T <: Base.T`
- `ch08-bounded-param` — `W : nat[1..64]`
- `ch08-nested-inst` — `Outer(8, Inner(8))`
- `ch17-module-before-intf` — module declared before its interface
- `ch19-record-trailing-semi` — trailing semicolon in record

## 2. CLAUDE.md Syntax Conventions

All 74 files follow CLAUDE.md conventions:
- `-L : port nat[N]` — port as type constructor (correct)
- Direction before ident: `-L`, `+R`, `+-` (correct)
- `:=` for assignment (correct, where used)
- `record ... end` (correct)
- `&` `|` `^` `~` for bitwise (not `and`/`or`/`xor`/`not`)
- No old-style `port -L` syntax
- No old-style `::` for field access

**No convention violations found.**

## 3. Duplicate Tests

### Near-duplicates found

**ch07-task-impl.cast3 ≈ ch07-basic-module.cast3** — Both are
buffer processes with identical structure (`*[ var x; L?x; R!x ]`).
Only the interface/module names differ.  ch07-task-impl doesn't
test tasks.  **Effective duplicate.**

**ch06-intf-no-params.cast3 ≈ ch06-type-opaque-process.cast3** —
Both declare a simple interface with one opaque process type:
```
type T <: process (-L : port nat[8]; +R : port nat[8]);
```
Same structure, different names.  **Effective duplicate.**

**ch06-intf-empty-parens.cast3 ≈ ch19-empty-param-list.cast3** —
Both test `interface Name();` (empty parameter list).  The ch06
version has an `(int-lit 8)` port; the ch19 version has `nat[8]`.
**Near-duplicate** (same parser feature tested in two chapters).

**ch17-single-module.cast3 ≈ ch17-intf-plus-module.cast3** — Both
declare an interface + module with `chp { R!0 }`.  The only
difference is ch17-intf-plus-module explicitly names itself "IP".
**Near-duplicate.**

### Separate but similar (not duplicates)

- `ch07-module-no-begin` vs `ch07-module-with-begin` — deliberately
  testing the two forms (with and without `begin...end`).  Correct.
- `ch08-inst-positional` vs `ch08-inst-named` — deliberately
  testing positional vs named parameter instantiation.  Correct.

## 4. Test Minimality

**All tests are minimal.**  Each test is 3-19 lines, tests one
specific feature, and contains no unnecessary complexity.

The test design philosophy is clear: each file contains the MINIMUM
code needed to exercise one parser feature.  No test combines
multiple unrelated features.

One exception: `ch07-reveal-process-body.cast3` (16 lines) has a
`var ... begin ... end` block inside `chp {}` which tests both
reveal and M3 block structure.  This is borderline — the block
structure could be a separate test — but acceptable since the block
IS the process body being revealed.

## 5. Syntax Correctness (No Removed Features)

**All 74 tests use current syntax.**  No tests use:
- `strap` keyword (removed, now `shared`)
- `extends` / `replace` (removed)
- `abstraction` (removed)
- `=` for assignment (old FCSP, now `:=`)
- `++` / `--` as expressions (now statement-level only)
- `procedure` / `task` as type-bound methods (removed)
- `=>` for port mapping in reveal (removed from grammar)

## 6. Expected-Sexp Correctness

**All 73 .expected.sexp files are correct** — verified by running
the parser on every test file and diffing against the expected
output.  Zero mismatches.

The one `.expected-error` test (`ch06-missing-period-err.cast3`)
correctly fails at parse time (missing period after interface end).

## 7. References to Removed Features

**None found.**  All 74 tests use the current grammar only.

## Missing Coverage

Tests exist for manual chapters 6, 7, 8, 9, 17, and 19.
**No tests for chapters:**

| Chapter | Topic | Coverage |
|---------|-------|----------|
| 1 | Introduction | N/A (no testable features) |
| 2 | Elaboration and Execution | N/A (conceptual) |
| 3 | Lexical Structure | Partial (see ch03-lexical/ in tests/) |
| 4 | Types | **MISSING** — no manual-walk tests for nat, int, bits, sbits, bool, string, nil, array, set, represents, option, map, seq, shared |
| 5 | The Subtype Relationship | **MISSING** |
| 10 | Procedures and Tasks | **MISSING** — only ch07 tests procedure/task impl |
| 11 | Process Bodies | **MISSING** — only ch07 tests reveal-process-body |
| 12 | Statements | **MISSING** — no tests for assignment, selection, repetition, counted loops, reduce, skip, abort, assert, print, pragma |
| 13 | Expressions | **MISSING** — no tests for operators, conditional expr, bitwise, shift, pack/unpack, type operations |
| 14 | Channel Operations | **MISSING** — no tests for send, receive, probe, peek |
| 15 | Subcells | Minimal (ch07-subcells only) |
| 16 | Ghost State and Contracts | Minimal (ch06-assume-guarantee, ch06-ghost-var only) |
| 20 | Modula-3 Interoperability | **MISSING** |

**The manual-walk tests cover structural declarations (interfaces,
modules, generics, imports) well but have NO coverage of behavioral
features (CHP statements, expressions, channel operations).**

## Summary

| Check | Result |
|-------|--------|
| 1. Filename accuracy | 4 misleading names |
| 2. CLAUDE.md conventions | **All correct** |
| 3. Duplicates | 4 near-duplicates |
| 4. Minimality | **All minimal** |
| 5. Current syntax | **All correct** |
| 6. Expected-sexp correctness | **All match** (0 mismatches) |
| 7. Removed features | **None found** |

### Issues to fix

1. `ch07-multi-exports` — add `exports IfA, IfB` to module
2. `ch07-task-impl` — add an actual task declaration
3. `ch09-from-import-multi` — use `from Lib import A, B`
4. `ch06-name-mismatch-err` — rename or add .expected-error

### Coverage gaps

Major: no manual-walk tests for Types (ch4), Statements (ch12),
Expressions (ch13), Channel Operations (ch14).  Behavioral CHP
features are only tested in the broader `cast3/tests/` directory,
not in the manual-walk suite.
