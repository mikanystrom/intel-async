# CHP-3 Feature Test Matrix: Compiler vs Interpreter (#93)

_Generated: May 9, 2026.  Updated: May 9, 2026 (all 6 bugs fixed)._

## How to read this table

- **PASS**: Test produces expected output
- **UNTESTED**: Path not exercised (build infrastructure not available)

## Interpreter path

```
cast3fe (parser) → S-expression → elaborate.scm → flat-design → interp.scm → output
```

Run via: `bash cast3/scripts/run-interp.sh <file>.cast3`

## Compiler path

```
cast3fe → S-expression → elaborate.scm → flat-design → cast3c-adapter → cspc → M3 → cm3 → binary
```

Not available in this worktree (cast3c driver has path issues;
full M3 build chain required).  All compiler results marked UNTESTED.

---

## Test Results

| Test | Feature | Expected | Interpreter | Compiler |
|------|---------|----------|-------------|----------|
| **Scalar types** | | | | |
| bool-true | `b2i(true)` | 1 | PASS | UNTESTED |
| bool-false | `b2i(false)` | 0 | PASS | UNTESTED |
| bits8-lit | `bits[8]` assign+print | 42 | PASS | UNTESTED |
| bits32-lit | `bits[32]` assign+print | 1000000 | PASS | UNTESTED |
| nat-range | `nat[0..100]` assign+print | 99 | PASS | UNTESTED |
| sbits-neg | `sbits[8]` negative value | -1 | PASS | UNTESTED |
| nat-unbounded | `nat` unbounded assign | 999999 | PASS | UNTESTED |
| **Arithmetic** | | | | |
| arith-add | `3 + 4` | 7 | PASS | UNTESTED |
| arith-sub | `10 - 3` | 7 | PASS | UNTESTED |
| arith-mul | `6 * 7` | 42 | PASS | UNTESTED |
| arith-div | `42 / 6` | 7 | PASS | UNTESTED |
| arith-mod | `10 % 3` | 1 | PASS | UNTESTED |
| **Bitwise** | | | | |
| bitwise-and | `15 & 3` | 3 | PASS | UNTESTED |
| bitwise-or | `8 \| 3` | 11 | PASS | UNTESTED |
| bitwise-xor | `15 ^ 3` | 12 | PASS | UNTESTED |
| bitwise-not | `~0` on `bits[8]` | 255 | PASS | UNTESTED |
| **Shift** | | | | |
| shift-left | `1 << 4` | 16 | PASS | UNTESTED |
| shift-right | `16 >> 4` | 1 | PASS | UNTESTED |
| **Comparison** | | | | |
| compare-eq | `b2i(3 = 3)` | 1 | PASS | UNTESTED |
| compare-ne | `b2i(3 # 4)` | 1 | PASS | UNTESTED |
| compare-lt | `b2i(3 < 4)` | 1 | PASS | UNTESTED |
| **Control flow** | | | | |
| sel-det-true | selection, true guard | 1 | PASS | UNTESTED |
| sel-det-false | selection, else guard | 0 | PASS | UNTESTED |
| while-basic | do-loop count down | 0 | PASS | UNTESTED |
| while-count | do-loop count up | 5 | PASS | UNTESTED |
| **Variables** | | | | |
| var-init | var assign+reassign | 42 | PASS | UNTESTED |
| var-scope | nested var/begin blocks | 3 | PASS | UNTESTED |
| post-inc | `x++` operator | 6 | PASS | UNTESTED |
| post-dec | `x--` operator | 4 | PASS | UNTESTED |
| **Type intrinsics** | | | | |
| b2i-true | `b2i(true)` | 1 | PASS | UNTESTED |
| b2i-false | `b2i(false)` | 0 | PASS | UNTESTED |
| i2b-nonzero | `b2i(i2b(42))` | 1 | PASS | UNTESTED |
| i2b-zero | `b2i(i2b(0))` | 0 | PASS | UNTESTED |
| **Enums** | | | | |
| enum-ord | `ord(color.green)` | 1 | PASS | UNTESTED |
| enum-val | `ord(val(2, color))` | 2 | PASS | UNTESTED |
| **Records** | | | | |
| rec-field | record field assign+read | 42 | PASS | UNTESTED |

---

## Summary

| Status | Count | Percentage |
|--------|-------|------------|
| PASS | 36 | 100% |

All 36 feature-matrix tests pass on the interpreter path.

---

## Bugs fixed (May 9, 2026)

**Bug 1: `b2i(#t)` returned 0 instead of 1.**
Fix: `b2i` now checks for Scheme booleans `#t`/`#f` explicitly,
not just `(number? v)`.

**Bug 2: Assignment did not truncate for bounded types.**
Fix: `assign` handler now calls `type-check-assign` using the
variable's declared type from `var-type-lookup`.

**Bug 3: `else` guard in selection crashed with `expected a number`.**
Fix: Added `guard-val->number` coercion that converts Scheme
booleans to integers before guard comparison.

**Bug 4: `do` (while-loop) node format not handled.**
Fix: Unwraps the elaborator's `(do (if (#t (guard body))))` format
and handles bare-pair guards from the parser.

**Bug 5: `post-inc`/`post-dec` not handled as statements.**
Fix: Added `post-inc` and `post-dec` cases to `interp-stmt`.

**Bug 6: Record variable not initialized as record type.**
Fix: Normalized type names and field names to strings in
`register-record-from-type-def` and `type-default`.
