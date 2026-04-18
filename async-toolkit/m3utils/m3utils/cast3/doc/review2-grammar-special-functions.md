# Review: Grammar Consistency — Special Functions and Built-ins

**Date:** April 17, 2026
**Author:** Agent B
**Scope:** Built-in functions/keywords in manual vs grammar
(`cast3/parse/src/cast3.y`) and lexer (`cast3.l`).

---

## Classification

CHP-3 built-ins fall into two categories:

1. **Grammar keywords** — reserved tokens with dedicated grammar
   productions (e.g., `T_PRINT`, `T_ORD`).  Cannot be used as
   identifiers.
2. **Library functions** — parsed as ordinary identifier calls
   (`lvalue '(' expr_list ')'`).  Can shadow user-defined names.

---

## Keyword built-ins (grammar productions exist)

### print

**Grammar** (cast3.y line 333): `print T_PRINT '(' expr ')'`
— CHP statement, single argument.

**Manual BNF** (line ~2744): `'print' '(' <expr> ')'` — matches.

**Manual narrative**: Three overloads (string, integer, bool).
Grammar only accepts one `expr` — the overload is semantic, not
syntactic.

**Status**: MATCH.

### assert

**Grammar** (cast3.y line 330): `assert_paren T_ASSERT '(' expr ')'`
— CHP statement, single argument.  No two-arg form.

**Manual BNF** (line ~2742):
`'assert' '(' <expr> [ ',' <expr> ] ')` — optional second argument.

**Manual narrative**: "assert(bool -x)" and "assert(bool -x,
string -y)" — both documented.

**Status**: **MISMATCH** — grammar has only one-arg form; manual
and BNF document two-arg form with optional string message.

**Proposed fix**: Add two-arg production to grammar:
`assert_msg T_ASSERT '(' expr ',' expr ')'`

### pack

**Grammar** (cast3.y line 492): `pack T_PACK '(' expr ')'`
— expression, takes record argument, returns integer.

**Manual BNF** (line ~2807): Not in BNF `<primary_expr>`.

**Manual narrative** (§Pack and Unpack): Documents `pack(record)`.

**Status**: **Missing from BNF**.  Grammar is correct.

**Proposed fix**: Add to BNF: `\alt 'pack' '(' <expr> ')'`

### unpack

**Grammar** (cast3.y lines 493-494):
```
unpack        T_UNPACK '(' expr ')'
unpack_typed  T_UNPACK '(' expr ',' type_expr ')'
```
Two forms: one-arg (type inferred) and two-arg (explicit type).

**Manual BNF**: Not in BNF.

**Manual narrative** (§Pack and Unpack): Documents two-arg form
`unpack(instr, rtype_fields)` with explicit type.

**Status**: **Missing from BNF**.  Grammar has both forms; manual
documents only the two-arg form.

**Proposed fix**: Add to BNF:
`\alt 'unpack' '(' <expr> [ ',' <type_expr> ] ')'`

### bitsize, bytesize

**Grammar** (cast3.y lines 483-484):
```
bitsize   T_BITSIZE '(' type_expr ')'
bytesize  T_BYTESIZE '(' type_expr ')'
```
Take a type expression, not a value.

**Manual BNF** (lines ~2819-2820):
```
'bitsize' '(' <type_expr> ')'
'bytesize' '(' <type_expr> ')'
```
— matches.

**Manual narrative** (Type Operations table): Documented.

**Status**: MATCH.

### first, last

**Grammar** (cast3.y lines 481-482):
```
first  T_FIRST '(' type_expr ')'
last   T_LAST '(' type_expr ')'
```
Take a type expression.

**Manual BNF** (lines ~2821-2822):
```
'first' '(' <type_expr> ')'
'last' '(' <type_expr> ')'
```
— matches.

**Status**: MATCH.

### succ, pred

**Grammar** (cast3.y lines 479-480):
```
succ  T_SUCC '(' expr ')'
pred  T_PRED '(' expr ')'
```
Take a value expression.

**Manual BNF** (lines ~2823-2824):
```
'succ' '(' <expr> ')'
'pred' '(' <expr> ')'
```
— matches.

**Status**: MATCH.

### ord

**Grammar** (cast3.y line 474):
```
ord  T_ORD '(' expr ')'
```

**Manual BNF** (line ~2825): `'ord' '(' <expr> ')'` — matches.

**Status**: MATCH.

### val

**Grammar** (cast3.y line 475):
```
val  T_VAL '(' expr ',' type_expr ')'
```

**Manual BNF** (line ~2826):
`'val' '(' <expr> ',' <type_expr> ')'` — matches.

**Status**: MATCH.

### rep

**Grammar** (cast3.y line 476):
```
rep  T_REP '(' expr ',' type_expr ')'
```

**Manual BNF** (line ~2827):
`'rep' '(' <expr> ',' <type_expr> ')'` — matches.

**Status**: MATCH.

### abstract

**Grammar** (cast3.y line 477):
```
abstract  T_ABSTRACT '(' expr ')'
```

**Manual BNF** (line ~2828):
`'abstract' '(' <expr> ')'` — matches.

**Status**: MATCH.

### decode

**Grammar** (cast3.y line 478):
```
decode  T_DECODE '(' expr ',' type_expr ')'
```

**Manual BNF** (line ~2829):
`'decode' '(' <expr> ',' <type_expr> ')'` — matches.

**Status**: MATCH.

### log2

**Grammar** (cast3.y line 495):
```
log2  T_LOG2 '(' expr ')'
```

**Manual BNF**: Not listed.

**Manual narrative**: Not documented in the expressions chapter.

**Status**: **In grammar but not in manual**.

**Proposed fix**: Add `log2` to the manual's Type Operations table
and to the BNF: `\alt 'log2' '(' <expr> ')'`.

### none, some

**Grammar** (cast3.y lines 490-491):
```
none  T_NONE
some  T_SOME '(' expr ')'
```

**Manual BNF**: Not listed.

**Manual narrative** (§Ghost Types): Documents `none` and `some(x)`
as ghost option operations.

**Status**: **Missing from BNF**.

**Proposed fix**: Add to BNF:
`\alt 'none'` and `\alt 'some' '(' <expr> ')'`

---

## Library functions (parsed as identifier calls)

These are NOT grammar keywords.  They are parsed as
`lvalue '(' expr_list ')'` (call production) and handled
semantically by the adapter or cspc's inline-evals.

### b2i, i2b

**Lexer**: Not tokens.  Parsed as identifier calls.

**Manual narrative** (§Boolean/Integer Conversion): Documents
`b2i(flag)` and `i2b(n)`.

**Manual BNF**: Not listed (correct — they are library functions).

**Status**: OK — correctly handled as function calls.

### min, max, abs

**Lexer**: Not tokens.

**Manual narrative**: Not documented.  FCSP documents them.

**Status**: **Missing from manual**.  Should be documented as
inherited FCSP library functions.

### choose

**Lexer**: Not a token.

**Manual narrative**: Not directly documented.  Mentioned in
connection with `<? ... >` (compiled to `choose` intrinsic).

**Status**: OK — users use `<? ... >` syntax; `choose` is
internal.

### string()

**Lexer**: Not a token.

**Grammar**: No dedicated production.  Parsed as identifier call.

**Manual BNF** (line ~2830):
`'string' '(' <expr> ',' <expr> ')'` — listed as a primary
expression with keyword syntax.

**Manual narrative** (§String): Documents `string(x, base)`.

**Status**: **MISMATCH** — BNF shows `string` as a keyword
production, but the grammar has no `T_STRING` token for the type
or function.  It's parsed as an identifier call `string(x, base)`.

**Proposed fix**: Either add `T_STRING` keyword to the lexer
and grammar, or remove `string` from the BNF keyword list and note
it is a library function (like `b2i`).

---

## Summary

| Built-in | Token? | Grammar | Manual BNF | Narrative | Match? |
|----------|--------|---------|-----------|-----------|--------|
| print | Yes | 1-arg stmt | 1-arg stmt | 3 overloads | OK |
| assert | Yes | **1-arg only** | 1 or 2 args | 2 forms | **NO** |
| pack | Yes | `pack(e)` | **Missing** | Documented | Add to BNF |
| unpack | Yes | 1 or 2 args | **Missing** | 2-arg only | Add to BNF |
| bitsize | Yes | `(type_expr)` | `(type_expr)` | Table | OK |
| bytesize | Yes | `(type_expr)` | `(type_expr)` | Table | OK |
| first | Yes | `(type_expr)` | `(type_expr)` | Table | OK |
| last | Yes | `(type_expr)` | `(type_expr)` | Table | OK |
| succ | Yes | `(expr)` | `(expr)` | Table | OK |
| pred | Yes | `(expr)` | `(expr)` | Table | OK |
| ord | Yes | `(expr)` | `(expr)` | Table | OK |
| val | Yes | `(e, type)` | `(e, type)` | Table | OK |
| rep | Yes | `(e, type)` | `(e, type)` | Table | OK |
| abstract | Yes | `(expr)` | `(expr)` | Table | OK |
| decode | Yes | `(e, type)` | `(e, type)` | Table | OK |
| log2 | Yes | `(expr)` | **Missing** | **Missing** | Add both |
| none | Yes | bare | **Missing** | Ghost ops | Add to BNF |
| some | Yes | `(expr)` | **Missing** | Ghost ops | Add to BNF |
| b2i | No | identifier call | Not listed | Documented | OK |
| i2b | No | identifier call | Not listed | Documented | OK |
| min | No | identifier call | Not listed | **Missing** | Add narrative |
| max | No | identifier call | Not listed | **Missing** | Add narrative |
| abs | No | identifier call | Not listed | **Missing** | Add narrative |
| choose | No | identifier call | Not listed | Internal | OK |
| string() | No | identifier call | **Listed** | Documented | **Fix BNF** |

**Counts:**
- 13 full match (grammar = BNF = narrative)
- 1 grammar/BNF mismatch: `assert` (1-arg vs 2-arg)
- 5 missing from BNF: pack, unpack, log2, none, some
- 1 BNF lists what isn't a keyword: `string()`
- 3 missing from narrative: min, max, abs
