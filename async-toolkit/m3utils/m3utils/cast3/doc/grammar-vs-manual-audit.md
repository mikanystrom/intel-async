# Grammar vs Manual Audit

**Date**: 2026-04-10
**Reviewer**: Agent D
**Files audited**:
- doc/cast3-manual.tex (1800 lines)
- parse/src/cast3.y (405 lines, ~70 productions)
- parse/src/cast3.t (token declarations)
- parse/src/cast3.l (lexer / keyword table)
- parse/src/cast3ParseExt.e (S-expression emission)

The motivation: anonymous arrays (`{e1,e2}`) were removed from the
manual but a stale grammar rule remained. This audit checks for similar
discrepancies systematically.

---

## Summary table

| Category | Count |
|----------|-------|
| DEAD CODE (grammar has, manual removed) | 8 |
| MISSING FROM GRAMMAR (manual has, grammar lacks) | 6 |
| MISSING FROM MANUAL (grammar has, undocumented) | 4 |
| CONSISTENT (correctly implemented per spec) | many |

**Total discrepancies: 18**

---

## DEAD CODE — grammar productions for things removed from the language

### D1. `branded` keyword and type — should be removed

- **Lexer**: `T_BRANDED "branded"` (cast3.l:20)
- **Tokens**: `T_BRANDED` (cast3.t:8)
- **Grammar**: `branded T_BRANDED type_expr` (cast3.y:199)
- **Emission**: `(branded-type ...)` (cast3ParseExt.e:344)
- **Manual**: Section 1.3 item 4: "No branding. The `branded` keyword
  is dropped." Reserved-words list (ch:reserved) explicitly notes
  "branded ... not reserved in this revision."

**Action**: Remove from lexer, tokens, grammar, parse extension. Any
existing test files using `branded` should be deleted or rewritten.

### D2. `generic` keyword — should be removed

- **Lexer**: `T_GENERIC "generic"` (cast3.l:36)
- **Tokens**: `T_GENERIC` (cast3.t:12)
- **Grammar**: 4 rules use `T_GENERIC`:
  - `generic_intf` (cast3.y:15)
  - `generic_mod` (cast3.y:16)
  - `generic_mod_exp` (cast3.y:18)
- **Manual**: Section 1.3 item 2: "No `generic` keyword. A parameter
  list on an interface or module makes it generic."
- **Coexistence**: Grammar has BOTH `generic_intf` and
  `implicit_generic_intf` (without keyword). The implicit form is what
  the manual specifies; the explicit form is dead.

**Action**: Remove `generic_intf`, `generic_mod`, `generic_mod_exp`
productions. Keep `implicit_*` versions. Remove keyword from lexer.

### D3. `mod` and `div` keywords — should be removed

- **Lexer**: `T_DIV "div"` (cast3.l:26), `T_MOD "mod"` (cast3.l:45)
- **Grammar**: `div mul_expr T_DIV unary_expr` and
  `mod mul_expr T_MOD unary_expr` (cast3.y:340-341)
- **Manual**: Section 1.3 item 9: "`%` `/` not `mod` `div`. Integer
  remainder is `%`, integer quotient is `/`." Reserved-words list
  notes "mod, div ... not reserved in this revision."
- **Coexistence**: Grammar has BOTH `slash_div` (using `/`) and `div`
  (using `T_DIV`); BOTH `pct_mod` (using `%`) and `mod` (using
  `T_MOD`). Only the symbol forms are documented.

**Action**: Remove `T_DIV` and `T_MOD` from lexer/tokens, and the
`div`/`mod` productions from cast3.y.

### D4. `function` keyword — already gone, but `T_GENERIC` left in tokens

Unrelated; included only to note that `function` was correctly
removed and `procedure`/`task` are present.

### D5. `::` (T_DCOLON) — should be removed

- **Lexer**: `T_DCOLON "::"` (cast3.l:89)
- **Tokens**: `T_DCOLON` (cast3.t:4)
- **Grammar**: `dcolon lvalue T_DCOLON T_IDENT` (cast3.y:398)
- **Manual**: Section 1.3 item 5: "Dot everywhere. The double-colon
  `::` for field access is dropped. Dot `.` is used for both
  qualified names and record field access."

**Action**: Remove `T_DCOLON` token and the `dcolon` lvalue production.
The `array` and `bitrange` lvalue rules already handle field access
via the postfix dot.

Note: lvalue currently has `dcolon lvalue T_DCOLON T_IDENT` but no
`field lvalue '.' T_IDENT` rule. The dot postfix on lvalues seems
to be **MISSING** entirely (see M5 below).

### D6. Empty parameter list `()` — special-case rule

- **Grammar**: `zero_param_intf T_INTERFACE T_IDENT '(' ')' ';' ...`
  (cast3.y:24)
- **Manual**: Section 1.3 item 18: "Zero cardinality everywhere. ...
  empty parameter lists are all legal." This should be handled by
  making `param_list` allow empty (it currently requires at least
  one parameter via `single param`).

**Action**: Make `param_list` support empty. Then `zero_param_intf`
becomes redundant.

### D7. `bool` parameter is mentioned in grammar but the manual lists
only `nat`, `int`, `bool`, `interface`, `procedure` for `<param>`.
**This is fine** — both agree.

### D8. `inout` and `var_mode` directions — semantic ambiguity

- **Grammar**: `direction:` allows `'+' '-'` (inout) AND `'-' '+'`
  (var_mode), both producing the S-expression `+-` (cast3ParseExt.e:364-365)
- **Manual**: Section 1.3 item 14: "No bidirectional ports: use
  separate input and output ports." But Section 6.1 (Procedures and
  Tasks) item: "`+-` (VAR / in-out): passed by reference."
- **Reality**: `+-` is for procedure parameters (call-by-reference);
  it should NOT be allowed as a port direction. The grammar accepts
  it for both contexts (port_decl and formal both use `direction`).

**Action**: Either split the `direction` production into
`port_direction` (only `-` and `+`) and `formal_direction` (also
`+-`), OR enforce the restriction in the elaborator.

---

## MISSING FROM GRAMMAR — manual features not implemented

### M1. Ternary `? :` operator — manual specifies, grammar lacks

- **Manual**: Section 1.3 item 9: "Add ternary `? :`."
  Section 9.3 (Ternary Conditional): "x := (a > b) ? a : b;"
  Grammar appendix line 1676:
  `<ternary_expr> ::= <or_expr> [ '?' <expr> ':' <ternary_expr> ]`
- **Grammar**: NO production for ternary. `expr` directly produces
  `lor_expr` with no ternary level.
- **Lexer**: `?` is in the char list but not used as ternary operator.
- **Impact**: The manual's example `x := (a > b) ? a : b;` does not
  parse. Users have to use `[g -> R!a : else -> R!b]` instead.

**Action**: Add `ternary_expr` rule between `expr` and `lor_expr`.
Grammar should be:
```
expr:        ternary_expr
ternary_expr:
  single   lor_expr
  ternary  lor_expr '?' expr ':' ternary_expr
```

### M2. `field-access` postfix on lvalues and expressions

- **Manual**: Section 9.6: "Field access: `x.field`"
- **Grammar**: NO `lvalue '.' T_IDENT` production. The `lvalue` rule
  has `dcolon` (using `::`) which is dead per D5. Field access on
  lvalues for assignment (`h.dst := 0;` from manual section 7.2) is
  not parsable.
- **Note**: The `qualified` rule in `primary_expr`
  (`T_IDENT '.' T_IDENT`) handles only the simple case of an interface
  qualifier on a primary; it does not chain or work in lvalue context.

**Action**: Add `field lvalue '.' T_IDENT` to lvalue, and
`field postfix_expr '.' T_IDENT` to postfix_expr.

### M3. Selective import `from X import Y as Z` syntax

- **Grammar** (cast3.y:58-59):
  - `from_import T_FROM T_IDENT T_IMPORT T_IDENT ';'`
  - `from_import_as T_FROM T_IDENT T_IMPORT T_IDENT T_AS T_IDENT ';'`
- **Manual** appendix grammar (line 1559):
  `'from' <ident> 'import' <ident> [ 'as' <ident> ] ';'`

This is **CONSISTENT** — but the manual prose section 5.3 only shows
the simple form. It would be good to add an example with renaming.
Marked as a doc improvement, not a discrepancy.

### M4. Contracts as boolean expressions

- **Manual**: Section 1.3 item 8: "Contracts are formal expressions.
  `assume`, `guarantee`, `invariant` take boolean expressions over
  ghost variables, not strings."
  Section 11.2 example shows `assume start_zero : n = 0;`
- **Grammar**: takes `T_STRING_LIT`:
  - `assume T_ASSUME T_IDENT ':' T_STRING_LIT ';'` (cast3.y:67)
  - Same for guarantee and invariant.

**Action**: Change to accept `expr` in addition to `T_STRING_LIT`.
Both forms should be supported per manual section 11.2:
"Contracts may be formal boolean expressions over ghost variables,
or free-form string annotations for properties not yet formalized."

### M5. `port_list` separator: `;` vs `,`?

- **Manual**: Section 4.7 example uses `;`:
  `process (port -L : nat[8]; port +R : nat[8])`
- **Grammar**: `port_list cons port_list ';' port_decl` (cast3.y:207)

**CONSISTENT**.

### M6. C-style integer literals

- **Manual**: Section 2.4.1 says "Decimal: 0, 42, 255. Based (M3):
  16_FF, 2_1010, 8_177, 36_ZZ. C-style hex: 0xFF, 0xDEADBEEF."
- **Grammar**:
  - `T_INTEGER {DIGIT}+` ✓
  - `T_BASED_LIT {DIGIT}+"_"{ALNUM}+` ✓ (M3-style)
  - `T_HEX_LIT "0x"{HEX}+` ✓

**CONSISTENT**.

### M7. String escape sequences

- **Manual**: Section 2.4.3: "Standard C escapes: \n, \t, \\, \", \0, \xNN."
- **Lexer**: `T_STRING_LIT \"({ESCQ}|[^"])*\"` only handles `\"`
  (escaped quote). No handling for `\n`, `\t`, `\\`, `\0`, `\xNN`.

**Action**: Extend the string literal regex to recognize `\n`, `\t`,
`\\`, `\0`, `\xNN`. The interpreter already does the unescaping
(see `unescape-string`), but the lexer must accept them as valid
content first.

### M8. Procedure body alternatives `(...)` and `begin..end`

- **Grammar**:
  - `proc_decl ... '=' '(' func_body ')' ';'`
  - `proc_begin ... '=' T_BEGIN func_body T_END ';'`
- **Manual**: Section 1.3 item 10: "begin..end for procedure/task
  bodies. Braces only for chp{}, subcells{}, prs{}, env{}."
  Grammar appendix only shows `'=' 'begin' <chp_body> 'end' ';'`.

**Action**: The `(... )` form is documented as legacy. Either remove
it (since manual says only `begin..end` is the new form) or keep both
and document the parenthesized form as legacy.

---

## MISSING FROM MANUAL — grammar features not documented

### U1. `new` keyword in subcells instances

- **Grammar**: `new_instance T_VAR T_IDENT ':' T_NEW type_expr ...`
  (cast3.y:145-146)
- **Lexer**: `T_NEW "new"` (cast3.l:48)
- **Manual**: Section 7.3 (Subcells) says "Instances are created with
  `new`" but **`new` is NOT in the reserved words list** (ch:reserved,
  lines 1457-1471). Section 1.3 doesn't mention it.

**Action**: Add `new` to the reserved words list in the manual, and
document the `new` syntax in the subcells section with an example.

### U2. `inst_qualified` type expression

- **Grammar**: `inst_qualified T_IDENT '(' actual_list ')' '.' T_IDENT`
  (cast3.y:202)
- **Emission**: `(inst-type Name (actuals ...) FieldName)`
- **Manual**: NOT documented. This appears to be on-the-fly
  generic instantiation in a type position
  (`Foo(8).T` instead of `interface Foo8 = Foo(8)`).

**Action**: Either document this feature or remove it (it's a
shortcut that may not be needed given currying syntax).

### U3. `array_inst` indexed instance in subcells

- **Grammar**: `array_inst T_VAR T_IDENT '[' T_IDENT ']' ':' type_expr ...`
  (cast3.y:144)
- **Manual**: Subcells section mentions array indexing in elab loops
  but not as a standalone form.

**Action**: Document or remove. May be subsumed by `elab_loop`.

### U4. `T_HASHBRACKET` (`#[`) — simple if syntax

- **Lexer**: `T_HASHBRACKET "#["` (cast3.l:77)
- **Grammar**: `simple_if T_HASHBRACKET guard_list ']'` (cast3.y:267)
- **Manual**: Section 8.13 (Simple Conditional): documented as `#[ G -> S ]`.
- **Issue**: Grammar uses `guard_list` which allows `:` or `[]`
  separators, but manual says simple-if has a single guard only:
  `#[ G -> S ]`.

**Action**: Either restrict simple_if to a single guard or document
that multiple guards are allowed.

---

## CONSISTENT (verified during audit)

These features were checked and found to match between grammar and
manual:

- All four storage types (`nat`, `int`, `bits`, `sbits`) with both
  range and width-sugar forms
- Procedure and task declarations with `begin..end`
- Forward declarations (`procedure F : T;` without body)
- External procedures and tasks
- Records with both `record(...)` and `record...end` syntax
  (manual prefers the latter; grammar accepts both — but manual
  section 1.3 item 11 is unambiguous: only `record...end`)
- Enumerations `{a, b, c}`
- Channel types `channel(T)`
- Set types `set of T`
- Array types `array [lo..hi] of T` and `array of T` (open)
- Process types with port lists
- Both selection forms (`:` nondet, `[]` det) with `else` guard
- Repetition `*[]`
- Counted loops `<i:N:body>` and `<,i:N:body>`
- Reduce expressions `<+ <* <& <| <^`
- Probe `#expr`
- Nondeterministic value `_`
- Send `!`, receive `?`
- Skip, abort, assert(expr), print(expr)
- Type operations: bitsize, bytesize, first, last, succ, pred, ord,
  val, rep, abstract, decode
- Post-increment `++` and post-decrement `--`
- Logical short-circuit `&&` and `||`
- Bitwise `& | ^ ~`
- Shifts `<< >>`
- Arithmetic `+ - * / % **`
- Relational `= # < > <= >=`
- Imports: `import X`, `import X as Y`, `from X import Y`,
  `from X import Y as Z`
- Reveal forms: `reveal T = type`, `reveal T <: type`,
  `reveal T <: type (port_map)`, `reveal T = process ... end`
- Module extends with replace, elab loops, elab if
- Generic interfaces and modules with named parameters
- Currying via partial actual list (manual section 5.4)

---

## Recommended fix order

1. **D1, D2, D3, D5** — remove dead keyword tokens (`branded`,
   `generic`, `mod`, `div`, `::`). Pure cleanup, low risk.
2. **D6** — make `param_list` allow empty, remove `zero_param_intf`.
3. **M1** — add ternary operator. Without this, the manual's
   primary example for ternary doesn't parse.
4. **M2** — add field-access in postfix and lvalue.
   Without this, `h.dst := 0;` doesn't parse.
5. **M4** — accept boolean expressions in assume/guarantee/invariant.
6. **M7** — extend string literal lexer for C escapes.
7. **U1** — add `new` to manual reserved words.
8. **D8** — split direction or enforce in elaborator.
9. **U2, U3, U4** — document or remove undocumented grammar features.
10. **M8** — decide policy on `(...)` body form (deprecate or document).

---

## Methodology

1. Read every chapter of cast3-manual.tex
2. Read all 71 grammar productions in cast3.y
3. Cross-checked every production against manual sections
4. Verified emission tags in cast3ParseExt.e match what the
   elaborator/interpreter expects
5. Ran `grep` for specific tokens to confirm presence/absence

This audit was performed manually; an automated grammar coverage
tool would catch this faster. Recommend building a small script that
diffs grammar production names against expected manual sections.
