# Grammar vs Manual Re-Audit (Round 2)

**Date**: 2026-04-10
**Reviewer**: Agent C
**Previous audit**: grammar-vs-manual-audit.md (Agent D, 18 discrepancies)

**Files audited**:
- `doc/cast3-manual.tex` (current, post-rework with M3 blocks, process-as-object)
- `parse/src/cast3.y` (425 lines, ~80 productions)
- `parse/src/cast3.t` (21 lines, token declarations)
- `parse/src/cast3.l` (102 lines, lexer/keyword table)
- `parse/src/cast3ParseExt.e` (S-expression emission)

---

## Part 1: Verification of Previous 18 Findings

### D1. `branded` keyword and type — FIXED

- **Lexer**: No `T_BRANDED` token. Not in cast3.l or cast3.t.
- **Grammar**: No `branded` production in cast3.y.
- **Manual**: Section 1.3 item 4 says "No branding."
  Reserved words (ch:reserved) notes "branded ... not reserved."

**Status: RESOLVED.** Dead code fully removed.

### D2. `generic` keyword — FIXED

- **Lexer**: No `T_GENERIC` token in cast3.l or cast3.t.
- **Grammar**: No `generic_intf`, `generic_mod`, or
  `generic_mod_exp` productions. Only `implicit_generic_intf`
  (line 18), `implicit_generic_mod` (line 19), and
  `implicit_gmod_exp` (line 20) remain, matching the manual's
  "no separate `generic` keyword" rule.
- **Emission**: `implicit_generic_intf` emits `(generic-interface ...)`
  correctly.

**Status: RESOLVED.** Explicit `generic` keyword fully removed.

### D3. `mod` and `div` keywords — FIXED

- **Lexer**: No `T_DIV` or `T_MOD` in cast3.l or cast3.t.
- **Grammar**: Only `slash_div` (line 364, `/`) and `pct_mod`
  (line 365, `%`). No keyword-based division or modulo rules.
- **Manual**: Section 1.3 item 9 says `%` `/` replace `mod` `div`.

**Status: RESOLVED.** Dead keyword rules removed.

### D4. `function` keyword — was already gone

No change needed. Confirmed still absent.

**Status: N/A (was already resolved).**

### D5. `::` (T_DCOLON) — FIXED

- **Lexer**: No `T_DCOLON` in cast3.l or cast3.t.
- **Grammar**: No `dcolon` lvalue production. The `lvalue` rule
  (lines 416-420) has `field lvalue '.' T_IDENT` — dot-based
  field access, matching the manual.
- **Manual**: Section 1.3 item 5 says dot everywhere.

**Status: RESOLVED.** Double-colon fully removed, dot field
access added.

### D6. Empty parameter list `()` — FIXED

- **Grammar**: `param_list` (line 159-162) now includes an `empty`
  alternative, allowing `interface Foo();`. The separate
  `zero_param_intf` rule is gone.
- **Manual**: Section 1.3 item 18 says empty parameter lists are
  legal.

**Status: RESOLVED.**

### D7. `bool` parameter — was already consistent

Both grammar (line 167) and manual agree.

**Status: N/A.**

### D8. `+-` restricted to formals — FIXED

- **Grammar**: Port directions split from formal directions.
  `port_direction` (lines 229-232): only `-`, `+`, and empty.
  `formal_direction` (lines 234-238): `-`, `+`, `+-`, and empty.
  Port declarations use `port_direction`; formals use
  `formal_direction`.
- **Manual**: Section 1.3 item 14 says no bidirectional ports.
  Section 8.1 lists `+-` for procedure parameters only.

**Status: RESOLVED.** `+-` correctly restricted to formal
parameters.

### M1. Ternary `? :` operator — FIXED

- **Grammar**: `ternary_expr` production (lines 318-320):
  `single lor_expr` and `ternary lor_expr '?' expr ':' ternary_expr`.
  `expr` (line 316) produces `ternary_expr`.
- **Manual**: Section 9.3 documents `x := (a > b) ? a : b;`.

**Status: RESOLVED.** Ternary operator fully implemented.

### M2. Field access on lvalues — FIXED

- **Grammar**: `lvalue` rule (line 418): `field lvalue '.' T_IDENT`.
- **Manual**: Section 10.2 says `h.dst := 0;` is valid.

**Status: RESOLVED.** Dot field access works on lvalues.

### M3. Selective import `from X import Y as Z` — was already consistent

Grammar lines 54-55 match manual. No change needed.

**Status: N/A.**

### M4. Contracts as boolean expressions — FIXED

- **Grammar**: Lines 63-65:
  - `assume_expr T_ASSUME T_IDENT ':' expr ';'`
  - `guarantee_expr T_GUARANTEE T_IDENT ':' expr ';'`
  - `invariant_expr T_INVARIANT T_IDENT ':' expr ';'`
  All now take `expr` instead of `T_STRING_LIT`.
- **Manual**: Section 1.3 item 8 and Section 12.2 show formal
  boolean expressions.

**Status: RESOLVED.** Contracts accept arbitrary expressions.

### M5. Port list separator — was already consistent

No change needed.

**Status: N/A.**

### M6. C-style integer literals — was already consistent

No change needed.

**Status: N/A.**

### M7. String escape sequences — FIXED

- **Lexer** (cast3.l lines 6-12): Defines escape macros:
  `ESCQ \\\"`, `ESCBSL \\\\`, `ESCN \\n`, `ESCT \\t`,
  `ESCZ \\0`, `ESCX \\x{HEX}{HEX}`.
- **String literal rule** (cast3.l line 97):
  `T_STRING_LIT \"({ESCQ}|{ESCBSL}|{ESCN}|{ESCT}|{ESCZ}|{ESCX}|[^"\\])*\"`
- **Manual**: Section 2.4.3 lists `\n, \t, \\, \", \0, \xNN`.

**Status: RESOLVED.** All documented escapes accepted by lexer.

### M8. Procedure body `()` vs `begin..end` — DOCUMENTED AS LEGACY

- **Grammar**: Both forms present (lines 68, 70-72):
  - `proc_decl ... '=' '(' func_body ')' ';'` (legacy)
  - `proc_begin ... '=' T_BEGIN func_body T_END ';'` (new)
  Same for tasks (lines 71-72).
- **Manual**: Section 8.2.2 documents legacy `(...)` form as
  deprecated: "This form is *deprecated*. New code should use
  `begin..end`."
- **Manual grammar appendix** (lines 1954-1962): Shows both forms
  with `(* legacy *)` annotation.

**Status: RESOLVED.** Both forms accepted; legacy form documented
as deprecated in both prose and grammar appendix.

### U1. `new` in reserved words — FIXED

- **Lexer**: `T_NEW "new"` (cast3.l line 49).
- **Manual reserved words** (ch:reserved, line 280): `new` present.
- **Manual Section 9.7**: "Instances are created with `new`."
  The `new` keyword is used and explained.

**Status: RESOLVED.** `new` in both lexer and manual reserved words.

### U2. `inst_qualified` type expression — DOCUMENTED

- **Grammar** (line 202):
  `inst_qualified T_IDENT '(' actual_list ')' '.' T_IDENT`
- **Manual grammar appendix** (line 2009):
  `<ident> '(' <actual_list> ')' '.' <ident>  (* inline generic
  instantiation *)`
- **Manual prose**: Section 9.7 shows `new Stage(8).T(L, mid)`.

**Status: RESOLVED.** Documented in both grammar appendix and prose.

### U3. `array_inst` indexed instance in subcells — STILL UNDOCUMENTED

- **Grammar** (lines 142, 144):
  - `array_inst T_VAR T_IDENT '[' T_IDENT ']' ':' type_expr ...`
  - `new_array_inst T_VAR T_IDENT '[' T_IDENT ']' ':' T_NEW ...`
- **Manual**: Subcells section mentions elab loops with indexed
  instances (`p[i] := new Node(W).T(...)`) but does not document
  the standalone `array_inst` or `new_array_inst` forms as distinct
  grammar productions.
- **Manual grammar appendix**: Does not list these productions.

**Status: STILL OPEN.** Minor — the elab-loop examples show the
pattern, but the standalone forms are undocumented in the grammar
appendix. Recommend adding to the subcells grammar section.

### U4. `#[` multiple guards — DOCUMENTED

- **Grammar** (line 284): `simple_if T_HASHBRACKET guard_list ']'`
  where `guard_list` allows `:` and `[]` separators.
- **Manual** (Section 10.12): "The `#[ ]` form also accepts
  multiple guards using the same separators as ordinary selection
  (`:` for nondeterministic, `[]` for deterministic)."
- **Manual grammar appendix** (lines 2067-2068):
  `'#[' <guard> { ':' <guard> } ']'` and
  `'#[' <guard> { '[]' <guard> } ']'`.

**Status: RESOLVED.** Multi-guard `#[` fully documented.

---

## Part 1 Summary

| Finding | Status |
|---------|--------|
| D1 branded removed | RESOLVED |
| D2 generic removed | RESOLVED |
| D3 mod/div removed | RESOLVED |
| D4 function (already gone) | N/A |
| D5 :: removed | RESOLVED |
| D6 empty param_list | RESOLVED |
| D7 bool param (already ok) | N/A |
| D8 +- restricted | RESOLVED |
| M1 ternary ? : | RESOLVED |
| M2 field access lvalue | RESOLVED |
| M3 from-import-as (already ok) | N/A |
| M4 contracts as expr | RESOLVED |
| M5 port separator (already ok) | N/A |
| M6 C-style literals (already ok) | N/A |
| M7 string escapes | RESOLVED |
| M8 () vs begin..end | RESOLVED (documented as legacy) |
| U1 new in reserved words | RESOLVED |
| U2 inst_qualified documented | RESOLVED |
| U3 array_inst documented | STILL OPEN |
| U4 #[ multiple guards | RESOLVED |

**Previous findings resolved: 13 of 13 actionable items.**
**Still open: 1 (U3, minor documentation gap).**

---

## Part 2: New Discrepancies from M3-Style Rework

### N1. `record(...)` form still in grammar — manual says only `record...end`

- **Grammar** (line 192): `record T_RECORD '(' field_list ')'`
  still accepted alongside `record_end T_RECORD field_list T_END`
  (line 193).
- **Manual**: Section 1.3 item 11: "Records: `type T = record ... end`.
  Record body is a sequence of field declarations terminated by
  `end`, not wrapped in parentheses."
- **Manual grammar appendix** (line 2000): Only shows
  `'record' <field_list> 'end'`. No parenthesized form.

**Severity**: Low. The parenthesized form is a backward-compat
holdover. Tests use `record...end`. Recommend removing the
`record(...)` production or documenting it as legacy (like
procedure `(...)` bodies).

### N2. Manual grammar says nested block is `begin decls begin body end end` — grammar uses simpler `begin body end`

- **Manual grammar appendix** (line 2061):
  `<chp_stmt> ::= 'begin' [ <chp_decl_section> ] 'begin' <chp_stmt_seq> 'end' 'end'`
  This implies a nested block statement with its own declaration
  section and double begin/end.
- **Grammar** (line 294): `chp_block T_BEGIN chp_body T_END`
  This is just `begin chp_body end` — a flat block without a
  separate declaration section.
- **Reality**: The parser's `chp_body` already handles var-decls
  and proc/task-defs as part of `chp_atomic`, so nested blocks
  via `begin...end` work but WITHOUT a distinct declaration section.
  The manual's double-begin grammar production is aspirational.

**Severity**: Medium. The manual's grammar appendix describes a
feature (double-begin nested blocks) that the parser does not
implement. Tests using `begin...end` in CHP work because
declarations can appear anywhere in a chp_body. Recommend updating
the manual grammar to match the parser's simpler `'begin' <chp_body> 'end'`
form, or extending the parser to support the double-begin form.

### N3. `chp_decl_section` and `reveal_method` in manual grammar — not distinct in parser

- **Manual grammar appendix** (lines 2038-2042): Defines
  `<chp_decl_section>` containing `<reveal_method>` productions
  that appear before `begin` in the chp body.
- **Grammar**: `reveal_proc_method` and `reveal_task_method`
  (lines 109-110) are in `process_block_list`, NOT in chp body.
  They appear after the `chp {}` block, inside the process body.
  Inside chp, local procedures are via `chp_proc_def` /
  `chp_task_def` (lines 295-296), not via `reveal`.

**Severity**: Low. The actual mechanism works correctly — reveals
go in the process body, local defs go in chp. The manual grammar's
`chp_decl_section` conflates these two contexts. The prose
sections describe the correct placement (Section 9.4). Recommend
updating the grammar appendix to separate process-level reveals
from chp-level declarations.

### N4. `override` without body — manual allows, grammar requires body

- **Manual grammar appendix** (line 2019):
  `'override' <ident> [ '=' 'begin' <chp_body> 'end' ] ';'`
  The body is optional (in brackets).
- **Grammar** (line 223):
  `override_def T_OVERRIDE T_IDENT '=' T_BEGIN func_body T_END ';'`
  The body is REQUIRED.

**Severity**: Medium. The manual says bodyless override
(`override forward;`) is legal — the grammar rejects it.
Recommend either adding an `override_fwd` production
(`T_OVERRIDE T_IDENT ';'`) or removing the optional notation
from the manual.

### N5. `method_decl_list` requires at least one method — manual allows empty

- **Grammar** (lines 212-214): `method_decl_list` starts with
  `one method_decl` — at least one method is required.
- **Manual grammar** (line 1998): Uses `{ <method_decl> }` (zero
  or more) for the methods clause after a port list.
- **Grammar process type** (lines 189-190): The `process` rule
  (no methods) and `process_methods` rule (with methods + `end`)
  are separate alternatives. So a process type with ports but zero
  methods is legal (uses the `process` rule). The issue is that
  `process_methods` requires at least one method before `end`.

**Severity**: Low. A process with zero methods correctly uses the
`process(port_list)` form without `end`. The issue is only if
someone writes `process(ports) end` with no methods — this would
fail. The manual's grammar is slightly misleading. Recommend
noting that `end` is only present when methods follow.

### N6. Manual lists `override` in reserved words — CONSISTENT

- **Lexer**: `T_OVERRIDE "override"` (cast3.l line 53).
- **Manual**: Reserved words list (line 281): `override` present.

**Status: CONSISTENT.** No issue.

### N7. Manual grammar `<direction>` includes `+-` — grammar splits port/formal

- **Manual grammar appendix** (line 2029):
  `<direction> ::= '-' | '+' | '+-' | epsilon`
  Used for both ports and formals.
- **Grammar**: Separate `port_direction` (no `+-`) and
  `formal_direction` (with `+-`).

**Severity**: Low. The manual grammar appendix doesn't reflect
the split. The prose correctly explains the restriction (Section
8.1.5 says `+-` is for procedure parameters). Recommend splitting
the appendix grammar into `<port_direction>` and
`<formal_direction>`.

### N8. `eq_assign` production (`=` instead of `:=`) in grammar — undocumented

- **Grammar** (line 300): `chp_lval_suffix` includes
  `eq_assign '=' expr` as an alternative to `assign T_ASSIGN expr`.
- **Manual**: Only `:=` is documented as the assignment operator.
  The `=` sign is documented as equality comparison.

**Severity**: Medium. The parser silently accepts `x = 42` as
assignment in CHP (probably for FCSP compatibility). This conflicts
with the manual's clear statement that `=` is equality and `:=` is
assignment. Recommend either removing `eq_assign` or documenting
it as a deprecated FCSP compatibility form.

### N9. `post_inc` (`++`) and `post_dec` (`--`) in grammar — undocumented

- **Grammar** (lines 303-304, 381-382):
  `inc lvalue T_PLUS_PLUS` and `dec lvalue T_MINUS_MINUS` in
  `chp_lval_suffix`; `post_inc` and `post_dec` in `postfix_expr`.
- **Lexer**: `T_PLUS_PLUS "++"` and `T_MINUS_MINUS "--"` (lines 77-78).
- **Manual**: No mention of `++` or `--` operators. Not in the
  operator table, not in the expression chapter.

**Severity**: Low. These are convenience operators. Recommend
documenting them or removing them to keep the language clean.

### N10. `&&` and `||` short-circuit operators in grammar — undocumented

- **Grammar** (lines 322-328): `lor_expr` (using `T_OR_OR`)
  and `land_expr` (using `T_AND_AND`).
- **Lexer**: `T_AND_AND "&&"` and `T_OR_OR "||"` (lines 75-76).
- **Manual**: No mention of `&&` or `||`. The manual lists only
  `&` (bitwise and), `|` (bitwise or). The operator precedence
  table does not include `&&` or `||`.

**Severity**: Medium. These operators parse and have distinct
precedence from `&`/`|`, but the manual doesn't document them.
Users may be surprised by their existence (or absence from docs).
Recommend documenting with clear distinction from `&`/`|`.

---

## Part 2 Summary: New Discrepancies

| ID | Description | Severity |
|----|-------------|----------|
| N1 | `record(...)` still in grammar, manual says only `record...end` | Low |
| N2 | Manual grammar has double-begin nested block; parser has simple `begin..end` | Medium |
| N3 | Manual grammar `chp_decl_section` conflates process-level reveals with chp-level defs | Low |
| N4 | `override` without body: manual allows, grammar requires | Medium |
| N5 | `method_decl_list` requires >= 1; manual uses `{...}` (zero-or-more) | Low |
| N6 | `override` in reserved words | Consistent |
| N7 | Manual grammar `<direction>` doesn't show port/formal split | Low |
| N8 | `eq_assign` (`=` as assignment) in grammar, undocumented | Medium |
| N9 | `++` / `--` operators in grammar, undocumented | Low |
| N10 | `&&` / `||` operators in grammar, undocumented | Medium |

**New discrepancies: 9** (excluding N6 which is consistent).
**Medium severity: 4** (N2, N4, N8, N10).
**Low severity: 5** (N1, N3, N5, N7, N9).

---

## Combined Status

| Category | Count |
|----------|-------|
| Previous findings resolved | 13/13 actionable |
| Previous findings still open | 1 (U3) |
| New discrepancies found | 9 |
| New consistent items verified | 1 (N6) |

**Total open discrepancies: 10** (1 from round 1 + 9 new).

---

## Recommended Fix Order

1. **N8** — Remove or document `eq_assign` (high confusion risk;
   `=` means equality everywhere else).
2. **N10** — Document `&&` / `||` with precedence table entry.
3. **N4** — Either add bodyless `override` to parser or fix manual.
4. **N2** — Update manual grammar appendix to match parser's
   `begin chp_body end` nested block.
5. **N1** — Remove `record(...)` from grammar (or mark legacy).
6. **N3** — Fix manual grammar to separate reveal placement.
7. **N7** — Split manual `<direction>` into port/formal forms.
8. **N9** — Document or remove `++`/`--`.
9. **N5** — Clarify method_decl_list cardinality in manual.
10. **U3** — Document `array_inst`/`new_array_inst` in manual.

---

## Methodology

1. Read every production in cast3.y (425 lines)
2. Read every token in cast3.t and keyword in cast3.l
3. Read full manual including grammar appendix
4. Cross-referenced each previous finding against current sources
5. Systematically compared new M3-style features (process methods,
   override, blocks, reveal methods) between grammar and manual
6. Searched for undocumented operators and productions
