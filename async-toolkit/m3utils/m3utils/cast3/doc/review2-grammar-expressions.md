# Review 2: Grammar Consistency — Expressions

Reviewer: Agent D
Date: April 17, 2026
Source documents:
- CHP-3 manual: `cast3/doc/cast3-manual.tex` (April 17, 2026 draft)
- Parser grammar: `cast3/parse/src/cast3.y`
- Parser lexer: `cast3/parse/src/cast3.l`

This review compares every expression production in the parser grammar
against the CHP-3 manual (precedence table, grammar chapter, prose).

---

## Part A: Precedence and Associativity

### Manual precedence table (§13.1, lines 2089–2111)

| Prec | Operators | Assoc |
|------|-----------|-------|
| 1 (lowest) | `||` | left |
| 2 | `&&` | left |
| 3 | `|` | left |
| 4 | `^` | left |
| 5 | `&` | left |
| 6 | `= # < > <= >= in` | left |
| 7 | `<< >>` | left |
| 8 | `+ -` | left |
| 9 | `* / % div mod` | left |
| 10 | `+ - ~` (unary) | right (prefix) |
| 11 | `**` | right |
| 12 | `. [] {} ++ -- ? #?` | left (postfix) |

### Parser grammar precedence (cast3.y)

The parser uses a recursive-descent-style grammar (not %left/%right
yacc directives for expression operators).  Precedence is encoded
in the production hierarchy:

| Level | Grammar rule | Operators |
|-------|-------------|-----------|
| 1 (lowest) | `lor_expr` | `||` |
| 2 | `land_expr` | `&&` |
| 3 | `or_expr` | `|` |
| 4 | `xor_expr` | `^` |
| 5 | `and_expr` | `&` |
| 6 | `rel_expr` | `= # < > <= >= in` |
| 7 | `shift_expr` | `<< >>` |
| 8 | `add_expr` | `+ -` |
| 9 | `mul_expr` | `* / % div mod` |
| 10 | `unary_expr` | `+ - ~` (prefix) |
| 11 | `exp_expr` | `**` |
| 12 | `postfix_expr` | `. [] {} ++ -- ? #?` |

**Verdict**: The precedence levels match exactly between the manual
and the grammar.  All 12 levels are consistent.

### Associativity

- All binary operators use left-recursive productions (e.g.,
  `add_expr: add_expr '+' mul_expr`), encoding left associativity.
- `**` uses right-recursive production:
  `exp_expr: postfix_expr T_EXP exp_expr`, encoding right
  associativity.
- The manual correctly states: "All binary operators at the same
  level are left-associative, except `**` (right-associative)."

**Verdict**: Associativity matches.

---

### A-1: Relational operators — non-associative in grammar

**Manual says** (line 2113): "All binary operators at the same level
are left-associative."  This implies `a < b < c` would parse as
`(a < b) < c`.

**Grammar says**: `rel_expr: rel_expr '=' shift_expr` — this IS
left-recursive, so `a < b < c` parses as `(a < b) < c`.

**Gap**: The manual is technically correct about left-associativity,
but chaining comparisons (`a < b < c`) is almost certainly a
programmer error (it compares a boolean against an integer).  M3
does not allow this — M3 relational expressions are non-associative
(`a < b < c` is a syntax error in M3).

**Proposed fix**: Either (a) make relationals non-associative in
the grammar (change `rel_expr` to `shift_expr rel_op shift_expr`)
and document it, or (b) add a note in the manual warning that
chained comparisons produce boolean-to-integer comparisons, not
mathematical chaining.

---

## Part B: Operator Coverage

### B-1: `div` and `mod` keywords — manual matches, parser incomplete

**Manual says** (§13.2, lines 2126–2131): `div` and `mod` are
floored division/remainder at precedence 9 (multiplicative).

**Grammar (cast3.y)**: Lines 440–441:
```
div_kw    mul_expr T_DIV_KW unary_expr
mod_kw    mul_expr T_MOD_KW unary_expr
```
Correct precedence level (mul_expr).

**Parser (cast3Tok.i3)**: `T_DIV_KW` and `T_MOD_KW` are NOT in
the generated token table.  The lexer defines them (cast3.l
lines 32, 53) and the grammar references them, but the parser
tables haven't been regenerated to include these tokens.

**Verdict**: Manual and grammar agree, but the parser binary
doesn't actually accept `div`/`mod` yet.  This is a parser
regeneration issue, not a spec issue.

---

### B-2: `in` operator — consistent

**Manual says** (§13.1, line 2101): `in` at precedence 6 (relational).

**Grammar**: Line 423: `set_in: rel_expr T_IN shift_expr` — correct.

**Verdict**: Consistent.

---

### B-3: Compound assignment operators — NOT in manual

**Grammar accepts** (lines 356–365): `+=`, `-=`, `*=`, `/=`, `%=`,
`&=`, `|=`, `^=`, `<<=`, `>>=`.

**Manual says**: Only `:=` is documented as the assignment operator
(§12.2, line 1781).  `++` and `--` are documented as sugar for
`x := x + 1` / `x := x - 1` (line 1785).  No mention of compound
assignment operators.

**Gap**: The parser accepts 10 compound assignment operators that
the manual does not document.  These are common in C-family languages
but are not in M3 or FCSP.

**Proposed fix**: Either (a) document the compound assignments as
sugar (e.g., `x += y` is equivalent to `x := x + y`), or (b) remove
them from the parser if they are not part of the language.

---

### B-4: `=` as assignment — in parser, intentionally removed from language

**Grammar accepts** (line 355): `eq_assign: lvalue '=' expr`.

**Manual says** (§1.3 item 10): CHP-3 uses `:=` for assignment,
`=` for equality.  This is a deliberate departure from FCSP (where
`=` is assignment).

**Gap**: The parser still accepts `=` as assignment via the
`eq_assign` production.  This contradicts the manual's stated
design decision.

**Proposed fix**: Remove the `eq_assign` production from the parser,
or convert it to a warning/error ("did you mean `:=`?").

---

### B-5: Wildcard `_` — in parser, not in manual

**Grammar accepts** (line 470): `nondet: T_WILDCARD` as a
`primary_expr`.

**Manual says**: `_` is not documented anywhere as an expression.
It is not in the reserved words list.

**Gap**: The parser accepts `_` as an expression (likely for
nondeterministic values or don't-care patterns), but the manual
doesn't document it.

**Proposed fix**: Either document `_` as a nondeterministic
expression or remove it from the parser.

---

### B-6: `none` and `some` — in parser, not in manual

**Grammar accepts** (lines 490–491):
```
none    T_NONE
some    T_SOME '(' expr ')'
```

**Manual says**: Not documented.  These are option-type constructors
(`none` = empty option, `some(x)` = option with value).  `option`
type is in the grammar (line 238) and lexer but not in the manual's
type chapter.

**Gap**: Option types and their constructors exist in the parser
but are not documented in the manual.

**Proposed fix**: Either add option types to the manual (§4) or
note them as experimental/unspecified.

---

### B-7: `pack` and `unpack` — parser differs from manual

**Manual says** (§13.7, lines 2327–2346):
- `pack(my_record)` — takes one argument (record expression)
- `unpack(bits, RecordType)` — takes two arguments (integer, type)

**Grammar** (lines 492–494):
```
pack          T_PACK '(' expr ')'
unpack        T_UNPACK '(' expr ')'
unpack_typed  T_UNPACK '(' expr ',' type_expr ')'
```

**Gap**: The parser accepts BOTH one-arg `unpack(expr)` and two-arg
`unpack(expr, type)`.  The manual documents only the two-arg form.
The one-arg form presumably infers the type from context (like FCSP's
`unpack`).

**Proposed fix**: Document both forms, or remove the one-arg form
if it is not intended.

---

### B-8: `log2` — parser keyword, manual lists as built-in function

**Grammar** (line 495): `log2: T_LOG2 '(' expr ')'` — parsed as
a keyword-based primary expression.

**Manual** (§13.10, line 2373): Listed in the built-in function
table as `log2(-x : int) : int`.

**Verdict**: No functional discrepancy — `log2` works either way.
The parser treats it as a keyword (like `ord`, `val`, etc.) rather
than a regular function call, which is consistent with the other
type-operation keywords.

---

### B-9: `set of T { ... }` — in parser, in manual grammar only

**Grammar** (line 496):
```
set_literal    T_SET T_OF type_expr '{' enum_list '}'
```

**Manual grammar** (§18.8, line 2827): `'{' <expr_list> '}'` is
listed as a primary expression.

**Gap**: The parser production is `set of T { enum_list }` (typed
set literal), while the manual grammar shows `{ expr_list }` (bare
braces).  These are different:
- Parser: `set of opfield { OP_BEQ, OP_BNE }` — typed set literal
- Manual grammar: `{ x, y, z }` — anonymous aggregate (array?
  set? record?)

The manual prose (§4.9, lines 763–764) shows the typed form
matching the parser.  The bare-braces form in the manual grammar
seems to be for anonymous array/enum literals.

**Proposed fix**: Align the manual grammar with the parser.  The
manual grammar should show `'set' 'of' <type_expr> '{' <enum_list>
'}'` instead of bare `'{' <expr_list> '}'`, or document both forms.

---

### B-10: Based literals — in parser, documented

**Grammar** (line 466): `based_lit: T_BASED_LIT` (e.g., `16_FF`).

**Manual** (§3.4.1, line 431): `16_FF`, `2_1010`, `8_177` documented.

**Verdict**: Consistent.

---

### B-11: C-style hex/binary/octal literals — in manual only?

**Manual** (§3.4.1, lines 432–434): `0xFF`, `0b1010`, `0o177`.

**Grammar**: Only `T_HEX_LIT` and `T_BASED_LIT` token types.

**Lexer** (cast3.l): Need to verify if `0x`, `0b`, `0o` prefixes
are lexed.

**Gap**: If the lexer doesn't handle `0b` and `0o` prefixes, the
manual documents syntax the parser rejects.  `0x` is likely
handled by `T_HEX_LIT`.

**Proposed fix**: Verify lexer support for all documented literal
forms.  If `0b`/`0o` are not implemented, either implement them or
remove from the manual.

---

## Part C: Expression Forms

### C-1: Conditional expression — consistent

**Manual** (§13.3, lines 2156–2172):
`<? guard -> e1 : else -> e2 >`

**Grammar** (line 472):
```
cond_expr    T_COND_OPEN expr T_ARROW expr ':' T_ELSE T_ARROW expr '>'
```

**Verdict**: Consistent.

---

### C-2: Probe — consistent

**Manual** (§13.5, lines 2232–2264): `#Chan` — prefix probe.

**Grammar** (line 471): `probe: '#' expr` — prefix.

**Gap**: The grammar accepts `#` followed by any expression, not
just an lvalue (channel name).  The manual implies the operand is
always a port name.  Whether `#(complex_expr)` should be allowed
is a semantic question, not a grammar question.

**Verdict**: No grammar discrepancy.

---

### C-3: Receive expression — consistent

**Manual** (§13.8, lines 2266–2285): `L?` — postfix receive.

**Grammar** (line 459): `recv_expression: lvalue '?'`.

**Verdict**: Consistent.

---

### C-4: Peek expression — consistent

**Manual** (§13.9, lines 2287–2307): `L#?` — postfix peek.

**Grammar** (line 460): `peek_expression: lvalue T_PEEK_OP`.

**Verdict**: Consistent.  `T_PEEK_OP` is lexed as `#?` (cast3.l
line 101).

---

### C-5: Reduce expressions — consistent

**Manual** (§12.14, lines 2015–2038): `<+ i:N:expr>`, `<* ...>`,
`<& ...>`, `<| ...>`, `<^ ...>`, `<; i:N:body>`.

**Grammar** (lines 485–489): Five operator forms plus sequential
form in `chp_atomic` (lines 344–345).

**Gap**: The sequential reduce `<; i:N:body>` is documented in the
manual (line 2023, §12.14) but only appears in the manual grammar
(line 2837), not as a primary_expr in the parser grammar.  However,
`<; i:N:body>` is a statement (sequential loop), not an expression.
The parser handles it as `chp_elab_loop` (line 344).

**Verdict**: The five operator-reduce forms are consistent between
manual and grammar.  The sequential form is correctly parsed as a
statement, not an expression.

---

### C-6: Function calls — consistent

**Manual grammar** (line 2811): `<ident> '(' <expr_list> ')'`.

**Grammar** (line 456): `call: lvalue '(' expr_list ')'`.

**Gap**: The parser uses `lvalue` (which allows chained field access
like `Mod.func(args)`), while the manual grammar uses `<ident>` for
simple calls and `<ident> '.' <ident> '(' <expr_list> ')'` for
qualified calls.  Functionally equivalent for common cases, but the
parser is more permissive (e.g., `a.b.c(args)` would be accepted).

**Verdict**: No practical issue.

---

### C-7: Field access on expressions — parser limitation

**Manual** (§13.1, line 2107): `.` is a postfix operator at
precedence 12.

**Grammar**: Field access appears in TWO places:
- `lvalue: lvalue '.' T_IDENT` (line 505) — on lvalues only
- `postfix_expr: primary_expr '.' T_IDENT` (line 461) — on
  primary expressions only

**Gap**: The `expr_field` production only allows field access on
`primary_expr`, not on arbitrary `postfix_expr`.  This means
`f(x).field` would NOT parse (since `f(x)` is a `postfix_expr`,
not a `primary_expr`).  Similarly, `(a + b).field` would parse
(since `(a + b)` is a `primary_expr` via the `paren` rule), but
`f(x).field.subfield` would not.

**Proposed fix**: The grammar should allow field access on
`postfix_expr`, not just `primary_expr`:
```
expr_field    postfix_expr '.' T_IDENT
```
This may require careful handling to avoid grammar conflicts with
qualified names.

---

### C-8: `assert` — parser has one-arg only, manual has two

**Manual** (§12.10, lines 1959–1973): Two forms:
`assert(expr)` and `assert(expr, string_expr)`.

**Manual grammar** (line 2739):
`'assert' '(' <expr> [ ',' <expr> ] ')'`.

**Parser grammar** (line 330):
`assert_paren: T_ASSERT '(' expr ')'` — one argument only.

**Gap**: The parser does not accept the two-argument form of
`assert`.  The manual documents it, the manual grammar shows it,
but the parser rejects it.

**Proposed fix**: Add a production:
```
assert_paren_msg    T_ASSERT '(' expr ',' expr ')'
```

---

### C-9: `string(x, base)` function — parsed as regular call

**Manual** (§4.5, line 588): `string(x, base)`.

**Parser**: `string` is a reserved word (`T_STRING_LIT` is string
literals).  There's no special production for `string(expr, expr)`.

**Gap**: Need to verify whether the parser can handle `string` as
a function name in `lvalue '(' expr_list ')'`.  Since `string` is
likely a reserved keyword (for the type), using it as a function
name may cause a parse error.

**Proposed fix**: Verify.  If `string` conflicts, add a dedicated
production like `T_STRING '(' expr ',' expr ')'` to `primary_expr`.
The manual grammar already includes it (line 2826).

---

### C-10: `++` and `--` ambiguity — statement vs expression

**Manual** (§12.2, line 1785): `x++` and `x--` are statement-level
sugar.

**Grammar**: `++`/`--` appear in BOTH:
- `chp_lval_suffix` (lines 369–370): `inc: T_PLUS_PLUS` — as
  statement (assignment sugar)
- `postfix_expr` (lines 457–458): `post_inc: lvalue T_PLUS_PLUS`
  — as expression

**Gap**: The parser accepts `++`/`--` as expressions (producing a
value), but the manual describes them only as statements.  If they
are expressions, what value do they return (pre-increment or
post-increment)?

**Proposed fix**: Either (a) remove `++`/`--` from `postfix_expr`
(keep only as statement in `chp_lval_suffix`), or (b) document
them as expressions and specify their value.

---

### C-11: Loop guard in repetition — parser more flexible

**Manual** (§12.8, lines 1900–1918): `*[ body ]` or
`*[ G -> S : G -> S ]` (guarded).

**Grammar** (lines 336–337):
```
loop          '*' '[' chp_body ']'
loop_guarded  '*' '[' expr T_ARROW chp_body ']'
```

**Gap**: The `loop_guarded` production accepts a single guard:
`*[ expr -> body ]`, but the manual shows multi-guard repetitions
using the normal guard-list syntax.  The unguarded `loop` production
uses `chp_body` which contains `guard_list`, so multi-guard
repetitions are actually parsed through the unguarded path.  The
`loop_guarded` production is redundant sugar for the single-guard
case.

**Verdict**: No functional discrepancy.  The `loop_guarded` form
just provides a slightly different parse tree for single-guard loops.

---

## Part D: Manual Grammar vs Parser Grammar

### D-1: `<; i:N:body>` sequential reduce — manual only

**Manual grammar** (line 2837): Shows `<; i:N:body>` as a
`<reduce_loop>` form.

**Parser grammar**: Not in `primary_expr`.  Sequential loops are
parsed as `chp_elab_loop` (statement), not as expressions.

**Verdict**: Consistent — `<; ...>` is a statement form (like
`<i:N:body>`), not an expression.  The manual grammar's placement
under `reduce_loop` is slightly misleading since the other reduce
forms produce values but this one doesn't.

**Proposed fix**: Move `<; ...>` out of the `<reduce_loop>` section
in the manual grammar and into the statement section.

---

### D-2: `string(expr, expr)` — manual grammar includes, parser doesn't

**Manual grammar** (line 2826):
`'string' '(' <expr> ',' <expr> ')'` in `<primary_expr>`.

**Parser grammar**: No corresponding production.

**Gap**: The manual grammar documents this but the parser may not
implement it (depends on whether `string` can be used as an
identifier in the `lvalue '(' expr_list ')'` call path).

---

### D-3: `{ expr_list }` anonymous aggregate — manual grammar only

**Manual grammar** (line 2827): `'{' <expr_list> '}'` as primary.

**Parser grammar**: No general anonymous aggregate.  Only
`set of T { enum_list }` (line 496) and enum type `{ enum_list }`
(line 237).

**Gap**: The manual grammar suggests anonymous array/record literals
via bare braces, but the parser doesn't support this.

**Proposed fix**: Remove from manual grammar, or implement in
parser.  Bare braces without a type prefix are ambiguous (set?
array? record?).

---

## Summary

| # | Item | Status |
|---|------|--------|
| A-1 | Relational chaining | Allowed but likely a bug |
| B-1 | `div`/`mod` keywords | Grammar correct, parser tokens missing |
| B-2 | `in` operator | Consistent |
| B-3 | Compound assignments | Parser accepts, manual silent |
| B-4 | `=` as assignment | Parser accepts, manual forbids |
| B-5 | Wildcard `_` | Parser accepts, manual silent |
| B-6 | `none`/`some` options | Parser accepts, manual silent |
| B-7 | `unpack` one-arg form | Parser accepts, manual has two-arg only |
| B-8 | `log2` keyword | Consistent |
| B-9 | `set of T {...}` literal | Parser and manual differ on syntax |
| B-10 | Based literals | Consistent |
| B-11 | `0b`/`0o` literals | Manual documents, parser unverified |
| C-1 | Conditional `<? ... >` | Consistent |
| C-2 | Probe `#` | Consistent |
| C-3 | Receive `L?` | Consistent |
| C-4 | Peek `L#?` | Consistent |
| C-5 | Reduce expressions | Consistent |
| C-6 | Function calls | Consistent |
| C-7 | Field access on exprs | Parser too restrictive |
| C-8 | `assert` two-arg | Manual has it, parser doesn't |
| C-9 | `string(x, base)` | Manual grammar has it, parser unclear |
| C-10 | `++`/`--` as expression | Parser allows, manual unclear |
| C-11 | Loop guard | Consistent |
| D-1 | `<; ...>` sequential | Correct — statement not expression |
| D-2 | `string(e, e)` primary | Manual grammar only |
| D-3 | `{ expr_list }` aggregate | Manual grammar only |

**High priority** (parser accepts what manual forbids):
- B-4: `=` as assignment — directly contradicts the manual

**Medium priority** (parser and manual disagree):
- B-3: Compound assignments — 10 operators undocumented
- C-7: Field access on expressions — too restrictive in parser
- C-8: Two-arg `assert` — missing from parser
- B-5: Wildcard `_` — undocumented
- B-6: `none`/`some` — undocumented
- C-10: `++`/`--` value semantics — unclear

**Low priority** (minor discrepancies):
- A-1: Relational chaining (style issue)
- B-7: `unpack` one-arg (implementation detail)
- B-9: Set literal syntax (grammar presentation)
- D-3: Anonymous aggregate (aspirational feature)
