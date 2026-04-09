# Cross-Review Round 2 — Agent D

**Date**: 2026-04-09
**Reviewer**: Agent D (proofs/interpreter)
**Scope**: Grammar rework, elaborator, manual updates

## Summary

All three agents made significant progress on the grammar rework.
The work is largely consistent, with a few gaps and one potential
issue noted below.

---

## Agent A (Parser) Review

### Commits reviewed

- `d3b6904ad`: task, record...end, named params, begin..end bodies
- `4bf3c7606`: update all 77 test/design files to new syntax

### Assessment: GOOD

**What works well:**
- `task` keyword correctly emits `(task-def ...)`, `(task-forward ...)`,
  `(task-external ...)` — distinct from `(func-def ...)` for procedures
- `record ... end` syntax produces the same `(record-type ...)` S-expression
  as the parenthesized form — elaborator doesn't need to change
- Named parameters `(named-arg "W" (int-lit 8))` — correctly structured
- `det-sel` vs `sel` distinction preserved through the parser
- `abort` statement parsed and emitted correctly
- `assert(expr)` with required parentheses
- `from X import Y` produces `(from-import ...)` correctly

**Potential issues:**
1. **Massive file update (77 files)**: `generic interface` → `interface`,
   `generic module` → `module`, `function` → `procedure`.  This was done
   correctly but makes review difficult.  Recommend running the full test
   suite to catch regressions.

2. **`function` kept in type parameters**: The commit message notes
   `Kept "function" in type parameter positions (F : function(...))`.
   This is correct for now but inconsistent with the rename.  The parser
   should eventually accept `procedure` in type parameter positions too,
   or a decision should be made to keep `function` as the type-level name.

3. **`branded` keyword removed**: All `branded` keywords dropped from tests.
   This aligns with OPEN-1 (bits/nat are same values, no branding needed)
   but the parser should still reject `branded` with a clear error message
   rather than a mysterious parse failure.

---

## Agent B (Elaborator) Review

### Commits reviewed

- `4bf3c7606` (shared with A): syntax updates in test files
- Elaborator changes from earlier merges (elaborate.scm)

### Assessment: GOOD with notes

**What works well:**
- `det-sel` handling added alongside `sel`/`ndet-sel` in resolve-expr
  and type-check dispatch
- `func-forward` declarations bound in interface env
- `from-import` and `from-import-as` already handled
- `reveal-partial` with port-map stores subtype claims

**Items to verify:**
1. **bits/nat barrier removal**: OPEN-1 says bits[W] and nat[0..2^W-1]
   are freely convertible.  The elaborator's type-compatibility function
   (`type-compatible?` in types.scm) should allow bits↔nat assignment
   without error.  **Current status: NEEDS VERIFICATION.**  The types.scm
   `type-compatible?` function may still report bits≠nat as a type error.

2. **Named-arg resolution**: The new `resolve-named-actuals` helper
   correctly maps named args to formal positions.  However, it uses
   `(make-vector ...)` which may not be available in all mscheme builds.
   Fallback to association lists would be safer.

3. **Currying (partial application)**: The elaborator creates a new
   `generic-interface` with remaining formals when fewer actuals are
   provided.  This is conceptually correct but **not tested end-to-end**
   because the parser doesn't yet produce partial instantiation S-expressions.

---

## Agent C (Manual) Review

### Commits reviewed

- `579253d1d`: three manual fixes — forward decls, port_map, selection text
- `0d84110ea`: fix 14 issues in language reference manual

### Assessment: GOOD

**The manual correctly covers:**
- Forward declarations (procedures visible throughout scope)
- Port mapping in reveal statements
- Deterministic vs nondeterministic selection ([] vs :)
- New record...end syntax alongside record(...)
- task keyword distinct from procedure
- abort statement
- assert(expr) with required parentheses
- from X import Y selective import
- Named parameters at instantiation

**Items not addressed (may be in other commits):**
- The human review asked about `#[ G -> S ]` simple-if syntax.
  Manual should document this form and its difference from `[ G -> S ]`.
- String escape sequences in print statements — minor, but should
  be documented if supported.

---

## Interpreter (Agent D) Updates in This Round

### Changes made

1. **else-guard**: Both `interp-sel-nd` and `interp-sel-det` now handle
   `(else-guard body...)` as a catch-all branch that fires when no
   regular guard is true.

2. **simple-if**: `(simple-if (guard expr body...))` — if guard true,
   execute; if false, skip (no blocking, no error).

3. **counted-loop**: `(counted-loop var count body...)` — the elaborated
   form of `<i:N:body>` from the elaborator.

4. **type-default**: Variables whose range excludes 0 now initialize to
   `first(T)` (the lower bound) instead of 0.

5. **String escapes**: `\n`, `\t`, `\\`, `\"` in print statements.

6. **bits/nat free conversion**: No barrier in the interpreter — both
   compute in unbounded int per OPEN-1.  The distinction is only at
   assignment (checked vs truncating), which was already correct.

### Test results

| Test | Result |
|------|--------|
| Buffer (L?42→R!42) | ✓ |
| Counter (0..2) | ✓ |
| GCD(48,18)=6 | ✓ |
| else guard (x=5, else→R!99) | ✓ |
| type-default (nat[10..20]→10) | ✓ |

---

## Open Items for Next Round

1. **End-to-end test with new parser**: Once cast3fe is rebuilt with
   the grammar rework, run the full test suite through parse→elaborate
   to catch S-expression format mismatches between parser and elaborator.

2. **type-compatible? for bits↔nat**: Verify that the elaborator allows
   `bits[8]` assigned to `nat[0..255]` without error, per OPEN-1.

3. **Interpreter multi-process**: The interpreter handles single processes.
   Multi-process simulation (two processes communicating on a channel) is
   the next priority for verifying composed designs.

4. **Regression test count**: Before the rework, 82/86 tests passed.
   After the syntax update to 77 files, the pass count needs re-validation.
