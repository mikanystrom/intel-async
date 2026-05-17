# Set Operations Status

Date: 2026-05-16

## Runtime Representation

Sets are **bitmasks over enum ordinals**. The nth member (0-indexed) sets bit n:

- `{red}` → `1`, `{green}` → `2`, `{blue}` → `4`
- `{red, blue}` → `5` (bits 0 and 2)
- `{}` → `0` (empty set)

| Set operation | Bitmask operation |
|---|---|
| union (`+`) | `\|` (bitwise OR) |
| intersect (`*`) | `&` (bitwise AND) |
| diff (`-`) | `& ~` (AND NOT) |
| member (`in`) | `(s >> elem) & 1 != 0` |
| equality (`=`) | `==` |
| inequality (`#`) | `!=` |

## Feature Matrix

| Operation | Interpreter | Lowerer | Type-checker | End-to-end |
|-----------|:-----------:|:-------:|:------------:|:----------:|
| Set literal (non-empty) | OK | OK | OK | **PASS** |
| Set literal (empty `{}`) | OK | OK | OK | **FAIL** (parser) |
| Variable assignment `s2 := s1` | OK | OK | OK | **PASS** |
| Membership `x in s` | OK | OK | OK | **PASS** |
| Subset `a <= b` | OK | OK | OK | untested* |
| Union `a + b` | OK | OK | **FAIL** | **FAIL** |
| Intersection `a * b` | OK | OK | **FAIL** | **FAIL** |
| Difference `a - b` | OK | OK | **FAIL** | **FAIL** |
| Equality `a = b` | OK | OK | OK | untested* |
| Inequality `a # b` | OK | OK | OK | untested* |

*\*Test source bugs (undeclared port `R`) prevent testing.*

## Three Independent Bugs

### Bug 1: `static-type-of` returns `int` for set binary ops

**Location:** `cast3/elaborate/src/elab-typecheck.scm` lines 1774–1776

```scheme
((+ * / % ** << >>
  add mul div mod exp lshift rshift)
 '(integer #f #t () ()))
```

The `static-type-of` function returns `(integer ...)` for ALL `+`/`-`/`*` expressions,
regardless of operand types. When the assignment type-checker sees `c := a + b` where
`a` and `b` are sets, it infers the RHS as `int` and rejects assignment to a `set` var.

**The lowerer already handles this correctly.** `cast3c-lower.scm` lines 650–662 detect
set-typed operands via `chp3-is-set-expr?` and lower `+`/`*`/`-` to `|`/`&`/`& ~`.
But the type-checker runs BEFORE the lowerer and rejects the program.

**Fix:** In `static-type-of`, check if operands resolve to `set-type` in the type
environment. If so, return the set type instead of `(integer ...)`.

### Bug 2: Parser rejects empty set literal

**Location:** `cast3/parse/src/cast3.y` lines 267–271

The `enum_list` production requires at least one element. `set of color {}` causes
`syntax error near '}'`.

**Fix:** Add `empty` alternative to `enum_list` (or create `set_member_list` with
empty case).

### Bug 3: Test source bugs (2 tests)

`set-rt-equality` and `set-rt-inequality` use `R!0` but declare `process ()` with
no ports. These are test authoring errors.

**Fix:** Add `+R : port nat[8]` to the process type, or replace `R!0` with `print(0)`.

## Impact

- **Bug 1 blocks 12 tests** — all set binary operation tests
- **Bug 2 blocks 2 tests** — empty set literal tests
- **Bug 3 blocks 2 tests** — test source bugs, trivial fix

## What Works

The interpreter (`interp.scm` lines 2211–2251) and the lowerer (`cast3c-lower.scm`
lines 585–662) both implement set operations correctly. The ONLY blocker is the
type-checker's `static-type-of` not propagating set types through binary operators.
Once Bug 1 is fixed, all set binary op tests should pass without any other changes.
