# Manual Review Fixes Applied — 2026-04-11

**Source**: `cast3/doc/cast3-manual-review.md` (Agent A earlier review)
**Target**: `cast3/doc/cast3-manual.tex`

---

## Fixed

| ID | Issue | Fix |
|----|-------|-----|
| C1 | Reserved-word list missing `abstract`, `else` | Added both to Ch. 2 §6 and Ch. 14 |
| C2 | `++`/`--`/`&&`/`||` undocumented | Added to operator table, precedence table (renumbered 1–13), expression grammar (`lor_expr`, `land_expr`), and postfix grammar |
| C3 | `else` guard undocumented | Added prose + examples to Ch. 10 §§8–9 (both selection forms) and grammar rule in Ch. 15 |
| C4 | `FIRST`/`LAST` uppercase | Changed to `first(a)`/`last(a)` in Ch. 3 §8 |
| C5 | `IN` keyword uppercase | Changed to lowercase `in` |
| C6 | `begin`..`end` CHP block not in grammar | Added `'begin' chp_body 'end'` to CHP statement alternatives in Ch. 15 |
| C7 | `abstraction` declaration undocumented | Added new Chapter 13 (Abstraction Declarations) with interface/module syntax examples and assume/guarantee clauses |
| C8 | `branded` claim ("dropped") contradicts parser | Changed to "deferred" — parser accepts but elaborator does not enforce |

## Already fixed by Agent B

| ID | Issue | Status |
|----|-------|--------|
| C1 (partial) | `port`, `strap`, `abstraction`, `bitsize`, `bytesize`, `by`, `new`, `override` | Added by B during port-keyword work |
| C9 | String escape sequences | Reformatted by B |
| — | Port syntax throughout manual | Updated by B to `port -Name : type` convention |

## Remaining

| ID | Issue | Status |
|----|-------|--------|
| C10 | `branded` in parser | Parser still accepts `branded`; manual now says "deferred" rather than "dropped". Removing from the parser is out of scope. |
| F1 | Double backslash `\\keyword` on line 870 | Not checked this pass; may have been fixed by B's edits. |
| — | No index | Nice-to-have; deferred. |

## Build

- PDF: 43 pages, clean build (0 errors, 0 warnings)
- Regression gate: not run (docs-only change)
