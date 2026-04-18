# Review: Grammar Consistency — Scalar Types

**Date:** April 17, 2026
**Author:** Agent B
**Scope:** Scalar type syntax in the manual (`cast3-manual.tex`)
vs the parser grammar (`cast3/parse/src/cast3.y`), plus the
manual's BNF chapter (§Grammar, line 2554+).

---

## Gap 1: `string` — in manual BNF, not in grammar

**Manual BNF** (line 2687): `\alt 'string'`

**Grammar** (cast3.y): No `string` production in `type_expr`.
No `T_STRING` token for the type keyword (only `T_STRING_LIT`
for string literals).

**Manual narrative** (line 569): Documents `string` as a type
with operations.

**Proposed fix**: Either add `string` production to the grammar
(`string_type T_STRING`) or remove `string` from the BNF and
note that string is available only as a literal type (inferred
from usage, not declared explicitly).

---

## Gap 2: `shared` — in manual BNF, not in grammar

**Manual BNF** (line 2697): `\alt 'shared' <type_expr>`

**Grammar** (cast3.y): No `shared` production.  No `T_SHARED`
token.

**Manual narrative**: `shared` is not documented anywhere in the
manual's narrative chapters.

**Proposed fix**: Remove `'shared' <type_expr>` from the BNF.
It appears to be a placeholder for a future feature that was
never implemented.

---

## Gap 3: `channel` — BNF has no argument, grammar requires one

**Manual BNF** (line 2694): `\alt 'channel'` — bare keyword,
no parenthesized type argument.

**Grammar** (cast3.y line 236):
`channel T_CHANNEL '(' type_expr ')'` — requires `channel(T)`.

**Manual narrative** (line ~795): Shows `var c : channel(bits[8])` —
with parenthesized type.

**Proposed fix**: Change BNF to `'channel' '(' <type_expr> ')'`
to match the grammar and narrative.

---

## Gap 4: Ghost types — in grammar, not in manual BNF

**Grammar** (cast3.y lines 238-241):
```
option     T_OPTION type_expr
map        T_MAP T_FROM type_expr T_TO type_expr
seq        T_SEQ T_OF type_expr
set        T_SET T_OF type_expr
```

**Manual BNF** (line 2691): Only `'set' 'of' <type_expr>`.
Missing: `option`, `map from K to V`, `seq of T`.

**Manual narrative** (line ~1500+): Documents all four ghost types
with syntax.

**Proposed fix**: Add to BNF:
```
\alt 'option' <type_expr>
\alt 'map' 'from' <type_expr> 'to' <type_expr>
\alt 'seq' 'of' <type_expr>
```

---

## Gap 5: `strap` — in grammar, not in manual BNF

**Grammar** (cast3.y line 246): `strap_type T_STRAP type_expr`

**Manual BNF**: Not listed in `<type_expr>`.

**Manual narrative** (line ~969): Documents strap ports with
`-Pos : strap nat[0..31]`.

**Proposed fix**: Add to BNF: `\alt 'strap' <type_expr>`

---

## Gap 6: `inst_qualified` — in grammar, not in manual BNF

**Grammar** (cast3.y line 250):
`inst_qualified T_IDENT '(' actual_list ')' '.' T_IDENT`
— e.g., `Buffer(8).T`

**Manual BNF** (line 2699): Only `<ident> '.' <ident>`.
Missing the generic-instantiation-then-dot form.

**Manual narrative**: Uses this form in examples (e.g.,
REFERENCE_GENERICS: `Buffer(W).T`).

**Proposed fix**: Add to BNF:
`\alt <ident> '(' <actual_list> ')' '.' <ident>`

---

## Gap 7: `nat` — unbounded form

**Manual BNF** (line 2679): `\alt 'nat'` — bare keyword for
unbounded nat.

**Grammar** (cast3.y line 228): `nat_unb T_NAT` — matches.

**Manual narrative** (line 524): "Unbounded nat (no brackets)
is available everywhere."

**Proposed fix**: None — matches.

---

## Gap 8: `int` — unbounded form

**Manual BNF** (line 2682): `\alt 'int'` — bare keyword for
unbounded int.

**Grammar** (cast3.y line 227): `int_unb T_INT` — matches.

**Proposed fix**: None — matches.

---

## Gap 9: `bits` — unqualified form

**Manual narrative** (line 547): "Unqualified `bits` (without
brackets) is an error; the width parameter is always required."

**Grammar** (cast3.y): Only `bits T_BITS '[' expr ']'`.  No
bare `T_BITS` production.  Correct — grammar rejects bare `bits`.

**Manual BNF** (line 2683): `\alt 'bits' '[' <expr> ']'` — matches.

**Proposed fix**: None — matches.

---

## Gap 10: `sbits` — same as bits

**Manual narrative** (line 555-561): Only `sbits[W]` with brackets.

**Grammar** (cast3.y line 225): `sbits T_SBITS '[' expr ']'` —
matches.

**Manual BNF** (line 2684): `\alt 'sbits' '[' <expr> ']'` —
matches.

**Proposed fix**: None — matches.

---

## Gap 11: `bool` — no brackets form

**Manual narrative** (line 563): "Two values: true and false."

**Grammar** (cast3.y line 226): `bool T_BOOL` — bare keyword.
Matches.

**Manual BNF** (line 2685): `\alt 'bool'` — matches.

**Proposed fix**: None — matches.

---

## Gap 12: `nil` — grammar and BNF match

**Grammar** (cast3.y line 247): `nil_type T_NIL` — matches.

**Manual BNF** (line 2686): `\alt 'nil'` — matches.

**Proposed fix**: None — matches.

---

## Gap 13: `nat[W]` sugar — manual says `nat[0..2**W-1]`

**Manual narrative** (line 518): `nat[W]` is "sugar for
`nat[0..2**W - 1]`."

**Grammar** (cast3.y line 222): `nat_sugar T_NAT '[' expr ']'`.

Both forms exist in grammar: `nat_sugar` (one expr) and
`nat_range` (two exprs with `..`).  The desugar happens at
elaboration time, not in the parser.

**Proposed fix**: None — correctly handled.

---

## Gap 14: `int[W]` sugar — manual says `int[-2**(W-1)..2**(W-1)-1]`

**Manual narrative** (line 533): `int[W]` is "sugar for
`int[-2**(W-1) .. 2**(W-1)-1]`."

**Grammar** (cast3.y line 229): `int_sugar T_INT '[' expr ']'`.

**Proposed fix**: None — correctly handled.

---

## Gap 15: Manual says `bits[W]` and `nat[W]` are mutual subtypes

**Manual narrative** (line 550-553): "`bits[W]` and `nat[W]`
have the same value set and are mutual subtypes."

**Grammar**: No grammar-level issue — subtyping is semantic,
not syntactic.

**Proposed fix**: None for grammar.  But this is an important
semantic claim that should be verified in the elaborator.

---

## Summary

| # | Feature | Manual BNF | Grammar (.y) | Match? |
|---|---------|-----------|-------------|--------|
| 1 | `string` | Listed | **Missing** | NO |
| 2 | `shared` | Listed | **Missing** | NO (remove from BNF) |
| 3 | `channel(T)` | Bare keyword | Requires `(T)` | NO (fix BNF) |
| 4 | `option`/`map`/`seq` | **Missing** | Present | NO (add to BNF) |
| 5 | `strap T` | **Missing** | Present | NO (add to BNF) |
| 6 | `G(args).T` | **Missing** | Present | NO (add to BNF) |
| 7 | `nat` (unbounded) | Listed | Present | YES |
| 8 | `int` (unbounded) | Listed | Present | YES |
| 9 | `bits[W]` | Listed | Present | YES |
| 10 | `sbits[W]` | Listed | Present | YES |
| 11 | `bool` | Listed | Present | YES |
| 12 | `nil` | Listed | Present | YES |
| 13 | `nat[W]` sugar | Listed | Present | YES |
| 14 | `int[W]` sugar | Listed | Present | YES |
| 15 | Subtype rule | Narrative | N/A (semantic) | N/A |

**8 match, 6 have grammar/BNF discrepancies, 1 semantic only.**

The 6 discrepancies:
- 2 items in BNF that shouldn't be (`string` type keyword,
  `shared`)
- 1 item in BNF with wrong syntax (`channel` bare vs `channel(T)`)
- 3 items in grammar not in BNF (`option`, `map from...to`,
  `seq of`, `strap`, `G(args).T`)
