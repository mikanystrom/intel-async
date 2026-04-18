# Review: CHP-3 Manual Expressions vs FCSP Manual

**Date:** April 17, 2026
**Author:** Agent B
**Sources:**
- FCSP manual: `csp/doc/csp/csp.tex` (§2 on expressions)
- CHP-3 manual: `cast3/doc/cast3-manual.tex`

---

## Gap 1: Operator precedence table — minor differences

**FCSP says**: Precedence table (§"Operation syntax", ~line 1595)
lists 15 levels from `x::a` (tightest) to `||` (loosest).  Uses
`==` and `!=` for equality/inequality.  Postfix `++ --` between
prefix unary and exponentiation.  No `div`/`mod`, `in`, `?`, `#?`
operators.

**CHP-3 says**: Precedence table (§"Operator Precedence", line 1893)
lists 12 levels from `||` (loosest, level 1) to postfix (level 12).
Uses `=` and `#` for equality/inequality.  Includes `div`/`mod` at
multiplicative level, `in` at relational level, `?` and `#?` at
postfix level.  The bracketed conditional `<? ... >` is noted as a
primary (not infix).

**Proposed fix**: Add a note to CHP-3 manual explaining the
differences from FCSP:
- `=`/`#` replace FCSP's `==`/`!=`
- `div`/`mod`, `in`, `?`, `#?` are CHP-3 additions
- CHP-3 lists levels from loosest to tightest (opposite of FCSP)

---

## Gap 2: Division semantics — CHP-3 has two operators where FCSP has one

**FCSP says** (line 1730): `/` is floor for same-sign, ceiling for
mixed-sign (i.e., truncation toward zero).  Division by zero returns
zero.  `%` defined as `x - y * (x / y)`.

**CHP-3 says**: `/` and `%` are truncated (matching FCSP).  `div`
and `mod` are floored (Modula-3 convention).  Division by zero for
`div`/`mod` is a checked runtime error (unlike FCSP's `/` which
returns 0).

**Proposed fix**: Document that CHP-3's `/` matches FCSP's `/`
exactly, including the division-by-zero-returns-zero behavior.
Currently the manual says "truncated toward zero" but doesn't
address division by zero.

---

## Gap 3: Bitwise operators — CHP-3 lacks type-rule narrative

**FCSP says** (lines 1798-1835): Detailed per-operator documentation
with type signatures.  `&`, `|`, `^` work on both `Integer` and
`bool`.  `~` works on both `Integer` (bitwise inversion as two's
complement) and `bool` (logical inversion).  All have explicit type
signatures like `& (Integer -x, -y) : int` and `& (bool -x, -y) : bool`.

**CHP-3 says**: Only the precedence table and the brief mention
"Bitwise: `&`, `|`, `^`, `~`" with no type rules, no dual
integer/boolean semantics, no two's-complement note.

**Proposed fix**: Add a section "Bitwise Operators" with:
- Type signatures for integer and boolean operands
- Two's-complement interpretation for `~` on integers
- Boolean semantics for `&` (and), `|` (or), `^` (xor/neq), `~` (not)

---

## Gap 4: Relational operators — result type not stated

**FCSP says** (lines 1770-1797): "Relations are operators that have
`bool` as their range."  `<`, `<=`, `>`, `>=` operate on integers.
`==` and `!=` operate on integers or booleans.

**CHP-3 says**: Listed in precedence table as "Relational" but no
explicit statement that they return `bool`.  No type combinations
documented.

**Proposed fix**: Add: "All relational operators return `bool`.
`=` and `#` accept integer or boolean operands.  `<`, `>`, `<=`,
`>=` accept only integer operands."

---

## Gap 5: String operators — mostly documented

**FCSP says** (lines 1707-1720): `+` on strings is concatenation.
`+` with one string and one integer converts the integer to decimal.
`string(x, y)` converts integer `x` to base `y` (2..36).

**CHP-3 says**: Documents `+` for concatenation, integer+string
conversion, and `string(x, base)`.  Also notes integer-to-string
assignment.

**Proposed fix**: None needed.  CHP-3 matches FCSP.

---

## Gap 6: Bit-range — CHP-3 lacks result type and writability

**FCSP says** (lines 1646-1663): `e{Hi:Lo}` has type `uint(Hi-Lo+1)`.
Is a writable designator if `e` is.  Empty range → 0.  Operates on
two's-complement representation.

**CHP-3 says**: Only syntax shown (`x{hi:lo}`).  No type, writability,
empty-range, or two's-complement semantics documented.

**Proposed fix**: Add a "Bit-Range Access" section matching FCSP:
result type `bits[hi-lo+1]`, writable if base is writable, empty
range evaluates to 0, operates on two's-complement representation.

---

## Gap 7: Field access — adequate but uses different syntax

**FCSP says** (lines 1696-1705): `e :: Field`.  Writable if `e` is
writable.  Type is the field's declared type.

**CHP-3 says**: `x.field`.  Documented with examples.  No explicit
"writable designator" language.

**Proposed fix**: Add: "A field access is a writable designator if
the base expression is a writable designator.  The type of
`e.field` is the declared type of the field."

---

## Gap 8: Array indexing — CHP-3 lacks bounds-check semantics

**FCSP says** (lines 1665-1695): "It is a checked runtime error for
any of the indexes to overrun the length."  Not a static error.
Subarrays via partial indexing.  No range accessors (partial slices
not available).

**CHP-3 says**: Syntax documented.  No mention of bounds checking,
runtime error on overrun, or subarray semantics.

**Proposed fix**: Add: "Accessing an array element outside the
declared bounds is a checked runtime error.  Partial indexing
(subarray access) is not supported."

---

## Gap 9: Receive expression — documented

**FCSP says** (lines 1905-1933): `IPort?` blocks until value
available, receives into anonymous location, returns value.
Examples: `C!(A? * B?)`.

**CHP-3 says**: `L?` with same semantics.  Examples: `R!L?`,
`R!(A? + B?)`, `x := L?`.

**Proposed fix**: None needed.  CHP-3 matches FCSP.

---

## Gap 10: Peek — syntax differs, semantics match

**FCSP says** (lines 1934-1949): `# IPort ?` (space between `#` and
port, then `?`).  Does not increment cR.

**CHP-3 says**: `L#?` (merged token `#?` after port name, to avoid
LALR conflict with probe `#L`).  Same semantics.

**Proposed fix**: None needed.  Syntactic difference documented.

---

## Gap 11: Probe — documented

**FCSP says** (lines 1894-1904): `#X` for input or output ports.
True if the corresponding send/receive would execute without
blocking.

**CHP-3 says**: Same semantics, documented for both input and output
ports.  Includes output-probe semantics (true when slack available).

**Proposed fix**: None needed.

---

## Gap 12: Conditional expression — documented (CHP-3 only)

**FCSP says**: Not documented.  FCSP has `choose(bool, x, y)` as a
function call (lines 2171-2178), not a syntactic conditional
expression.

**CHP-3 says**: `<? guard -> e1 : else -> e2 >` documented as a
primary (bracketed) expression.

**Proposed fix**: Note that this is a CHP-3 addition.  FCSP uses
`choose(cond, then, else)` instead.  Mention the FCSP equivalent
for porting reference.

---

## Gap 13: Pack/unpack — CHP-3 differs from FCSP on unpack syntax

**FCSP says** (lines 1976-2047): `pack(Structure -x) : int` and
`unpack(Structure +x, Integer -y)`.  Unpack takes the struct as
an out-parameter, not a return value.

**CHP-3 says**: `pack(record)` returns int (same).  `unpack(word,
RecordType)` returns the struct (different — explicit type parameter,
value-return style).

**Proposed fix**: Document the difference explicitly: "CHP-3's
`unpack` uses value-return with explicit type parameter, unlike
FCSP's out-parameter form.  This is an intentional delta."

---

## Gap 14: Reduction loops — mostly documented

**FCSP says** (lines 1858-1893): Five operators (+, *, &, |, ^).
Identity elements for empty ranges (0 for +, 1 for *, -1 for &/int,
true for &/bool, 0 for |/int, false for |/bool, 0 for ^/int, false
for ^/bool).  Index is a readonly designator.

**CHP-3 says**: Five operators + sequential form (`<; i:N: body>`).
No identity-element table.  No "readonly designator" note.

**Proposed fix**: Add the identity-element table from FCSP.  Add
note that the loop index is a readonly designator.

---

## Gap 15: Print — CHP-3 differs on bool output

**FCSP says** (lines 1954-1975): `print(false)` → `0x0`,
`print(true)` → `-0x1` (note: negative, because FCSP true = -1).

**CHP-3 says**: `print(false)` → `0x0`, `print(true)` → `0x1`
(positive, because CHP-3 true = 1).

**Proposed fix**: Document this as an intentional delta from FCSP,
consistent with `b2i(true) = 1`.

---

## Gap 16: Assert — documented

**FCSP says** (lines 2048-2064): One-arg `assert(bool)` and two-arg
`assert(bool, string)`.  When false, checked runtime error.  String
argument may not be evaluated if bool is true.

**CHP-3 says**: Same.  Grammar shows `assert(expr [, expr])`.

**Proposed fix**: None needed.

---

## Gap 17: Special functions — CHP-3 has more than FCSP

**FCSP says** (lines 2147-2207): `min`, `max`, `b2i`, `abs`,
`choose`, `log2`, `log4`, `random`, `simtime`, `walltime`, `time`,
`string`.  Does NOT have: `first`, `last`, `succ`, `pred`, `ord`,
`val`, `bitsize`, `bytesize` (these are CHP-3 additions for
enumerations and type introspection).

**CHP-3 says**: Documents `bitsize`, `bytesize`, `first`, `last`,
`succ`, `pred`, `ord`, `val`, `rep`, `abstract`, `decode` as type
operations.  Also documents `b2i`, `i2b`.

**Proposed fix**: Add a note: "The type operations (`first`, `last`,
`succ`, `pred`, `ord`, `val`, `bitsize`, `bytesize`, `rep`,
`abstract`, `decode`) are CHP-3 additions for enumeration types and
type introspection.  FCSP does not have these."

Also: CHP-3 should document `min`, `max`, `abs`, `log2` as
inherited from FCSP (currently not in the CHP-3 manual).

---

## Gap 18: Short-circuit evaluation — CHP-3 lacks detail

**FCSP says** (lines 1836-1857): `&&` and `||` work on both `bool`
and `Integer` operands.  For integers: `x && y` is equivalent to
`(x != 0) && (y != 0)`.  If first operand determines result, second
is not evaluated.  Return type is `bool`.

**CHP-3 says**: Listed as "Short-circuit logical and/or" in
precedence table.  No operand-type rules, no integer semantics,
no evaluation order documented.

**Proposed fix**: Add: "`&&` and `||` accept `bool` or integer
operands.  For integers, nonzero is treated as true.  The second
operand is not evaluated if the first determines the result.  Return
type is `bool`."

---

## Gap 19: Integer expression type rule

**FCSP says** (line 1590): "Every integer expression has type `int`
regardless of the types of its operands."

**CHP-3 says**: Not mentioned.  CHP-3 has four storage types
(`nat`, `int`, `bits`, `sbits`) with different overflow semantics,
so this rule doesn't apply directly — expressions compute in
unbounded integer, truncation/checking happens at assignment.

**Proposed fix**: Add: "All expressions are evaluated in unbounded
integer arithmetic.  Assignment to a storage location applies range
checking (`nat`, `int`) or truncation (`bits`, `sbits`) as
determined by the target type.  This supersedes FCSP's 'every
expression has type int' rule."

---

## Gap 20: Anonymous arrays — not documented

**FCSP says**: Not documented.

**CHP-3 says**: Grammar has `{ expr_list }` as a primary expression
but no narrative documentation.

**Proposed fix**: Either add a section documenting anonymous array
literals or note that they are not implemented (the manual-walk test
`e14-anon-array` fails to parse).

---

## Gap 21: Evaluation order

**FCSP says** (line 1507): "The order of argument operation is
left-to-right for every subexpression at equal precedence, and
subexpressions are evaluated exactly once, except for subexpressions
of `&&` and `||`."

**CHP-3 says**: Not mentioned.

**Proposed fix**: Add: "All operators at equal precedence evaluate
left-to-right.  All subexpressions are evaluated exactly once,
except the second operand of `&&` and `||` (which may be skipped)."

---

## Gap 22: FCSP built-in functions not in CHP-3 manual

**FCSP says**: Documents `min`, `max`, `abs`, `choose`, `log2`,
`log4`, `random`, `simtime`, `walltime`, `time`, `ord`, `chr`,
`string`, `fread`, `fwrite`.

**CHP-3 says**: Does not document `min`, `max`, `abs`, `log2`,
`choose`, `random`, `simtime`, `walltime`, `time`, `ord` (char),
`chr`, `fread`, `fwrite`.

**Proposed fix**: Add a "Built-in Procedures" section listing the
FCSP-inherited functions that CHP-3 also provides.  At minimum:
`min`, `max`, `abs`, `log2`.  Mark simulation-only functions
(`random`, `simtime`, `walltime`, `time`) as available in
simulation context only.

---

## Gap 23: `b2i` return type

**FCSP says** (line 2159): `b2i(bool -x) : int(1)` — returns
`int(1)`, i.e., 1-bit unsigned integer.  `b2i(true)` returns 1.

**CHP-3 says**: `b2i(flag)` returns `true -> 1, false -> 0`.  No
explicit return type annotation.

**Proposed fix**: Add return type: `b2i(b : bool) : nat[1]` (or
`nat[0..1]`).

---

## Gap 24: Boolean-to-integer implicit conversion

**FCSP says** (line 715): "In cases where a boolean variable is
implicitly converted to `int`, `false` is interpreted as 0 and
`true` is interpreted as -1."

**CHP-3 says** (b2i section): "Implicit conversion is intentionally
absent: guards require `bool`, arithmetic requires integers."  CHP-3
uses `true = 1` (documented as intentional delta from FCSP's -1).

**Proposed fix**: None needed — already documented as intentional
delta.

---

## Summary

| # | Area | Status |
|---|------|--------|
| 1 | Precedence table | Minor ordering/naming diffs — document |
| 2 | Division semantics | div-by-zero behavior undocumented |
| 3 | Bitwise type rules | **Missing** — add section |
| 4 | Relational result type | **Missing** — add note |
| 5 | String operators | OK |
| 6 | Bit-range semantics | **Missing** — add section |
| 7 | Field writability | **Missing** — add note |
| 8 | Array bounds check | **Missing** — add note |
| 9 | Receive expression | OK |
| 10 | Peek | OK (syntax diff documented) |
| 11 | Probe | OK |
| 12 | Conditional expression | OK (note FCSP uses `choose`) |
| 13 | Pack/unpack | Document delta from FCSP |
| 14 | Reduction identity elems | **Missing** — add table |
| 15 | Print bool value | Document delta (1 vs -1) |
| 16 | Assert | OK |
| 17 | Type intrinsics | Note CHP-3-only; add FCSP builtins |
| 18 | Short-circuit detail | **Missing** — add type rules |
| 19 | Expression type rule | **Missing** — add unbounded-arith note |
| 20 | Anonymous arrays | Not implemented; document or remove |
| 21 | Evaluation order | **Missing** — add left-to-right rule |
| 22 | FCSP builtins | **Missing** — add min/max/abs/log2 |
| 23 | b2i return type | Add type annotation |
| 24 | Bool conversion | OK (delta documented) |

**8 items OK, 10 items need new content, 6 items need small notes.**
