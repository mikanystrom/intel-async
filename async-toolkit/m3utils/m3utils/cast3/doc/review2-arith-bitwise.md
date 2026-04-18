# Review 2: Arithmetic and Bitwise Operators — CHP-3 vs FCSP

Date: April 17, 2026.
Agent: C.

Narrow review of arithmetic and bitwise operators only.
Source: FCSP manual `csp/doc/csp/csp.tex` §Expressions (lines 1500–1860),
CHP-3 manual `cast3/doc/cast3-manual.tex` §Operators (lines 2090–2160),
and `cast3/doc/review-triage-findings.md` items 4–6.

---

## 1. Precedence table

**FCSP** (lines 1600–1616): Lists 14 levels from structure field (highest)
to `||` (lowest).  Uses `==` and `!=` for equality/inequality.

**CHP-3** (lines 2090–2110): Lists 12 levels.  Uses `=` and `#` for
equality/inequality (CHP-3 intentional delta from FCSP).  Adds `div`
`mod` at the multiplicative level, `in` at the relational level, and
`?` `#?` at the postfix level.

**Gap**: None.  CHP-3's table is consistent with FCSP's ordering.
The `=`/`#` vs `==`/`!=` difference is documented.  `div`/`mod`/`in`
are CHP-3 extensions at the correct precedence levels.

## 2. Associativity

**FCSP** (lines 1618–1619): "All infix operators are left associative
except exponentiation `**`, which is right associative."

**CHP-3** (line 2113): "All binary operators at the same level are
left-associative, except `**` (right-associative)."

**Gap**: None.  Exact match.

## 3. Evaluation order

**FCSP** (lines 1507–1510): "The order of argument operation is
left-to-right for every subexpression at equal precedence, and
subexpressions are evaluated exactly once, except for subexpressions
of `&&` and `||`."

**CHP-3** (lines 614–617): "The order of evaluation is left-to-right
at equal precedence, and every subexpression is evaluated exactly
once, except the second operand of `&&`/`||` which may be skipped
(short-circuit evaluation)."

**Gap**: None.  Exact match.

## 4. Expression type rule (unbounded integer)

**FCSP** (lines 1592–1593): "Every integer expression has type `int`
regardless of the types of its operands."

**CHP-3** (lines 598–607): "All integer subexpressions evaluate in
unbounded integer arithmetic.  No intermediate result overflows or
truncates.  The operand types (`nat`, `int`, `bits`, `sbits`) do not
affect expression evaluation — only assignment to a storage location
applies the target type's semantics."

**Gap**: None.  CHP-3 is MORE detailed (explains the storage-type
assignment rule explicitly).

## 5. Arithmetic operators: +, -, *

**FCSP** (lines 1712–1731):
- `+ (Integer -x, -y) : int` — addition
- `+ (string -x, -y) : string` — concatenation
- `+ (Integer -x, string -y) : string` — int→string conversion
- `- (Integer -x) : int` — prefix negation
- `- (Integer -x, -y) : int` — subtraction
- `* (Integer -x, -y) : int` — multiplication

**CHP-3** (lines 2116–2118): Lists `+`, `-`, `*` with brief
descriptions.  String concatenation documented separately.

**Gap**: Minor.  CHP-3 doesn't list the explicit type signatures for
each overload (integer vs string + mixed).  FCSP is more explicit.
**Proposed fix**: Add FCSP-style type signatures for `+`.

## 6. Division: / and %

**FCSP** (lines 1739–1745): "For `x` and `y` both positive or both
negative, `x / y` is the floor of the quotient.  For one negative and
the other positive, `x / y` is the ceiling of the quotient.  For `y`
equal to zero, `x / y` is zero.  `x % y` is defined as `x - y*(x/y)`."

**CHP-3** (lines 2120–2124): "`/` (truncated integer quotient), `%`
(truncated integer remainder).  Follow FCSP semantics: truncated
toward zero, with division by zero returning 0."

**Gap**: None.  CHP-3 correctly summarizes FCSP's `/` and `%`
semantics (truncated toward zero = ceiling for mixed signs).

## 7. Floored division: div and mod

**FCSP**: Not present.  FCSP only has `/` and `%`.

**CHP-3** (lines 2126–2153): `div` (floored quotient) and `mod`
(floored remainder) follow Modula-3 (SRC-RR-52 §6).  Includes a
comparison table showing all 8 sign combinations.  Division by zero
is a checked runtime error (distinct from `/` which returns 0).

**Gap**: None.  This is a CHP-3 extension, well-documented.

## 8. Exponentiation: **

**FCSP** (lines 1762–1768): "`**` denotes exponentiation: `x ** y` is
equal to `x` raised to the `y`th power.  Unlike all the other
operators, `**` is right-associative."

**CHP-3** (line 2090): Listed in precedence table with
"right-assoc." note.  No separate prose.

**Gap**: Minor.  CHP-3 doesn't repeat the definition.
**Proposed fix**: Add: "`**` denotes exponentiation (`x` raised to
`y`th power).  Right-associative: `a ** b ** c = a ** (b ** c)`."

## 9. Shift operators: << >>

**FCSP** (lines 1748–1760): Detailed: "interpret the first operand as
being a two's-complement representation.  `x << y` denotes left shift.
`x >> y` with positive `y` denotes right shift; if `x` is negative, it
is sign extended.  If `y` is negative, `x >> y` is defined as `x << -y`."

**CHP-3**: Listed in precedence table.  No separate prose beyond the
operator listing.

**Gap**: **YES**.  CHP-3 doesn't document: (a) two's-complement
interpretation, (b) sign extension on right shift of negative values,
(c) negative shift amounts.
**Proposed fix**: Add a Shift Operators section matching FCSP's text.

## 10. Relational operators: = # < > <= >=

**FCSP** (lines 1770–1796):
- `< <= > >= (Integer -x, -y) : bool` — "compute a boolean according
  to the normal rules.  Operands are interpreted as `int` regardless
  of type."
- `== != (Integer -x, -y) : bool` and `== != (bool -x, -y) : bool`
  — work on both integers and booleans.

**CHP-3**: Uses `=` (not `==`) for equality and `#` (not `!=`) for
inequality.  Listed in precedence table but no type signatures.

**Gap**: Minor.  CHP-3 should state that `=` and `#` accept both
integer and boolean operands (matching FCSP's `==`/`!=` dual
signature).
**Proposed fix**: Add: "`=` and `#` accept two integers or two
booleans.  Comparing an integer to a boolean is a type error."

## 11. Bitwise operators: & | ^ ~

**FCSP** (lines 1800–1834): Explicit dual signatures for each:
- `& (Integer -x, -y) : int` — bitwise AND
- `& (bool -x, -y) : bool` — logical AND
- Same dual pattern for `|`, `^`, `~`.
- Two's-complement interpretation stated for integer operands.

**CHP-3** (line 565): "Operators: `&` (and), `|` (or), `^` (xor),
`~` (not)."  Listed in precedence table.

**Gap**: **YES** (per triage finding #4).  CHP-3 doesn't list the
dual signatures (integer vs boolean overloads).
**Proposed fix**: Add FCSP-style type signatures (already decided in
review-triage-findings.md item 4).

## 12. Short-circuit operators: && ||

**FCSP** (lines 1836–1856): Detailed:
- `&& (bool -x, -y) : bool` — if `x` is false, `y` is not evaluated.
- `&& (Integer -x, -y) : bool` — equivalent to `(x != 0) && (y != 0)`.
- Same pattern for `||`.

**CHP-3** (line 615): "the second operand of `&&`/`||` may be skipped
(short-circuit evaluation)."

**Gap**: **YES**.  CHP-3 doesn't document: (a) the integer overload
(`x && y` where x,y are integers means `(x != 0) && (y != 0)`), (b)
which operand is skipped (second, not first).
**Proposed fix**: Add: "`&&` and `||` accept booleans or integers.
For integer operands, `x && y` is equivalent to `(x # 0) && (y # 0)`.
If the first operand determines the result (`false` for `&&`, `true`
for `||`), the second is not evaluated."

## 13. Bit-range access: x{hi:lo}

**FCSP** (lines 1646–1662): "e{Range} where Range is Hi:Lo.  The
type of e{Range} is uint(Hi-Lo+1).  If the range is empty (Hi < Lo),
the value is zero.  Writable designator if e is writable.  The value
is the referenced bits of the two's-complement representation."

**CHP-3** (lines 2107, 1782): Listed as postfix operator `{}` in the
precedence table and as an lvalue form.  No separate prose.

**Gap**: **YES** (per triage finding #5).  CHP-3 doesn't state:
result type, empty-range semantics, two's-complement interpretation,
writability rule.
**Proposed fix**: Add (already decided in review-triage-findings.md
item 5): result type `bits[Hi-Lo+1]`, empty range → 0, writable
if base is writable, two's-complement interpretation.

## Summary

| # | Operator(s) | Gap? | Severity |
|---|-------------|------|----------|
| 1 | Precedence | No | — |
| 2 | Associativity | No | — |
| 3 | Eval order | No | — |
| 4 | Unbounded int | No | — |
| 5 | + - * | Minor | Low |
| 6 | / % | No | — |
| 7 | div mod | No (CHP-3 ext) | — |
| 8 | ** | Minor | Low |
| 9 | << >> | **Yes** | Medium |
| 10 | = # < > <= >= | Minor | Low |
| 11 | & \| ^ ~ | **Yes** | Medium |
| 12 | && \|\| | **Yes** | Medium |
| 13 | x{hi:lo} | **Yes** | Medium |

**4 substantive gaps** (shift semantics, bitwise dual signatures,
short-circuit integer overloads, bit-range semantics).
**3 minor gaps** (+ overload signatures, ** definition, = # boolean
acceptance).
**6 areas** with no gap or where CHP-3 is more detailed.

All 4 substantive gaps were previously identified in
review-triage-findings.md and have decided fixes.
