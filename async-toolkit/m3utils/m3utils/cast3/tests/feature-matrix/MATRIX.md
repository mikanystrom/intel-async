# CHP-3 Feature Test Matrix: Compiler vs Interpreter (#93)

_Generated: May 9, 2026_

## How to read this table

- **PASS**: Test produces expected output
- **FAIL**: Test crashes or errors during execution (error noted)
- **WRONG**: Test runs but produces incorrect output (actual noted)
- **PARSE-FAIL**: Parser rejects the `.cast3` file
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

| Test | Feature | Expected | Interpreter | Compiler | Notes |
|------|---------|----------|-------------|----------|-------|
| **Scalar types** | | | | | |
| bool-true | `b2i(true)` | 1 | WRONG (0) | UNTESTED | Interpreter bug: `b2i` returns 0 for `#t` |
| bool-false | `b2i(false)` | 0 | PASS | UNTESTED | |
| bits8-lit | `bits[8]` assign+print | 42 | PASS | UNTESTED | |
| bits32-lit | `bits[32]` assign+print | 1000000 | PASS | UNTESTED | |
| nat-range | `nat[0..100]` assign+print | 99 | PASS | UNTESTED | |
| sbits-neg | `sbits[8]` negative value | -1 | PASS | UNTESTED | |
| nat-unbounded | `nat` unbounded assign | 999999 | PASS | UNTESTED | |
| **Arithmetic** | | | | | |
| arith-add | `3 + 4` | 7 | PASS | UNTESTED | |
| arith-sub | `10 - 3` | 7 | PASS | UNTESTED | |
| arith-mul | `6 * 7` | 42 | PASS | UNTESTED | |
| arith-div | `42 / 6` | 7 | PASS | UNTESTED | |
| arith-mod | `10 % 3` | 1 | PASS | UNTESTED | |
| **Bitwise** | | | | | |
| bitwise-and | `15 & 3` | 3 | PASS | UNTESTED | |
| bitwise-or | `8 \| 3` | 11 | PASS | UNTESTED | |
| bitwise-xor | `15 ^ 3` | 12 | PASS | UNTESTED | |
| bitwise-not | `~0` on `bits[8]` | 255 | WRONG (-1) | UNTESTED | `~0` is -1 (unbounded); assign to bits[8] truncates, but print reads before truncation takes effect |
| **Shift** | | | | | |
| shift-left | `1 << 4` | 16 | PASS | UNTESTED | |
| shift-right | `16 >> 4` | 1 | PASS | UNTESTED | |
| **Comparison** | | | | | |
| compare-eq | `b2i(3 = 3)` | 1 | WRONG (0) | UNTESTED | Same `b2i` bug: returns 0 for `#t` |
| compare-ne | `b2i(3 # 4)` | 1 | WRONG (0) | UNTESTED | Same `b2i` bug |
| compare-lt | `b2i(3 < 4)` | 1 | WRONG (0) | UNTESTED | Same `b2i` bug |
| **Control flow** | | | | | |
| sel-det-true | selection, true guard | 1 | PASS | UNTESTED | |
| sel-det-false | selection, else guard | 0 | FAIL | UNTESTED | `expected a number, got: #f` — `else` guard not handled |
| while-basic | do-loop count down | 0 | FAIL | UNTESTED | `Not a symbol` — `do` node format issue |
| while-count | do-loop count up | 5 | FAIL | UNTESTED | Same `do` node issue |
| **Variables** | | | | | |
| var-init | var assign+reassign | 42 | PASS | UNTESTED | |
| var-scope | nested var/begin blocks | 3 | PASS | UNTESTED | |
| post-inc | `x++` operator | 6 | FAIL | UNTESTED | `Unknown statement: post-inc` |
| post-dec | `x--` operator | 4 | FAIL | UNTESTED | `Unknown statement: post-dec` |
| **Type intrinsics** | | | | | |
| b2i-true | `b2i(true)` | 1 | WRONG (0) | UNTESTED | Same `b2i` bug |
| b2i-false | `b2i(false)` | 0 | PASS | UNTESTED | |
| i2b-nonzero | `b2i(i2b(42))` | 1 | PASS | UNTESTED | |
| i2b-zero | `b2i(i2b(0))` | 0 | PASS | UNTESTED | |
| **Enums** | | | | | |
| enum-ord | `ord(color.green)` | 1 | PASS | UNTESTED | |
| enum-val | `ord(val(2, color))` | 2 | PASS | UNTESTED | |
| **Records** | | | | | |
| rec-field | record field assign+read | 42 | FAIL | UNTESTED | `Field assign on non-record: v` — record var not initialized as record |

---

## Summary

| Status | Count | Percentage |
|--------|-------|------------|
| PASS | 22 | 61% |
| WRONG | 5 | 14% |
| FAIL | 9 | 25% |

### Interpreter bugs found

**Bug 1: `b2i(#t)` returns 0 instead of 1.**
Affects: bool-true, b2i-true, compare-eq, compare-ne, compare-lt.
The interpreter's `b2i` implementation does not correctly convert
Scheme's `#t` to integer 1.  `b2i(#f)` correctly returns 0.
This is likely because the parser emits `#t`/`#f` (Scheme booleans)
but the interpreter's `b2i` case expects a different representation
(e.g., `(bool-lit true)` node rather than bare `#t`).

**Bug 2: `~0` evaluates to -1, not truncated to bit width.**
Affects: bitwise-not.
The expression `~0` evaluates in unbounded arithmetic to -1.
Assigning to `bits[8]` should truncate to 255, but `print(x)`
after `x := ~0` prints -1.  The truncation at assignment may
not be happening, or print reads the pre-truncation value.

**Bug 3: `else` guard in selection not handled.**
Affects: sel-det-false.
Error: `expected a number, got: #f`.  The `else` keyword in
a deterministic selection guard is not recognized by the
interpreter.

**Bug 4: `do` (while-loop) node format not handled.**
Affects: while-basic, while-count.
Error: `Not a symbol`.  The parser emits `(do ((guard) (body)))`
but the interpreter's loop handler expects a different format.

**Bug 5: `post-inc` / `post-dec` not handled as statements.**
Affects: post-inc, post-dec.
Error: `Unknown statement: post-inc`.  The interpreter does not
have a case for these in `interp-stmt`.

**Bug 6: Record variable not initialized as record type.**
Affects: rec-field.
Error: `Field assign on non-record: v`.  The interpreter's
`var-decl` does not initialize record-typed variables with
the correct record structure.

---

## Interpreter bugs by root cause

| Root cause | Bug # | Tests affected |
|------------|-------|----------------|
| `b2i` mishandles `#t` | 1 | 5 tests |
| `~` on unbounded int | 2 | 1 test |
| `else` guard missing | 3 | 1 test |
| `do` loop format | 4 | 2 tests |
| `post-inc/dec` stmts | 5 | 2 tests |
| Record var init | 6 | 1 test |
| **Total unique bugs** | **6** | **12 tests** |

If bug 1 (`b2i`) were fixed, 5 more tests would pass,
bringing the pass rate to 75%.
