# Review: Grammar Consistency — Composite Types

Date: April 17, 2026.
Agent: C.

Comparison of composite type syntax across three sources:
1. **CHP-3 manual prose** (`cast3/doc/cast3-manual.tex`, Chapter "Types")
2. **CHP-3 manual BNF** (same file, Chapter "Grammar", §Type Expressions)
3. **Parser grammar** (`cast3/parse/src/cast3.y`, `type_expr` production)

For each composite type: do the three sources agree?

---

## 1. Record Types

**Manual prose** (lines 675–706): `record ... end` with named typed
fields.  Empty records are legal.  Fields may have default
initializers using `:=` (example line 690: `opcode : bits[6] := 0`).

**Manual BNF** (line 2689): `'record' <field_list> 'end'`
where `<field_list>` is not shown with initializers.

**Grammar** (lines 234–235, 289–295):
```
record_end    T_RECORD field_list T_END
record_empty  T_RECORD T_END
```
`field_decl` is `ident_list ':' type_expr` — **no initializer**.

**Findings**:
- **GAP**: Manual prose documents field initializers (`opcode : bits[6] := 0`)
  but the grammar does NOT accept initializers in field declarations.
  `field_decl` is `ident_list ':' type_expr` only.  Either the manual
  documents an unimplemented feature, or the grammar is incomplete.
- Empty records: grammar has `record_empty` (line 235).  Manual prose
  says "Empty records are legal" (line 685).  BNF does not show the
  empty record case explicitly.  **Minor BNF omission.**
- Trailing semicolons: grammar allows `field_list ';'` (line 292).
  Neither manual prose nor BNF mentions trailing semicolons.
  **Undocumented grammar permissiveness.**

---

## 2. Enumeration Types

**Manual prose** (lines 708–726): `{ idle, fetch, execute, writeback }`.
Empty enumerations (`{}`) are legal.  Operations: first, last, succ,
pred, ord, val.

**Manual BNF** (line 2690): `'{' <enum_list> '}'`

**Grammar** (lines 237, 297–299):
```
enum    '{' enum_list '}'
```
`enum_list` is `T_IDENT | enum_list ',' T_IDENT` — requires at least
one identifier.

**Findings**:
- **GAP**: Manual prose says "Empty enumerations (`{}`) are legal"
  (line 714), but the grammar requires at least one identifier in
  `enum_list`.  `'{' '}'` is not a valid `type_expr` in the grammar.
  Either the grammar is missing an empty case or the manual is wrong.
- The BNF `'{' <enum_list> '}'` also implies non-empty (since
  `<enum_list>` requires at least one element).  BNF matches grammar,
  both conflict with prose.

---

## 3. Representation Types (`represents`)

**Manual prose** (lines 728–743):
```
type s_oh   = represents state as onehot;
type s_ord  = represents state as ord;
type s_gray = represents state as gray;
type s_cust = represents state as { idle = 0, fetch = 1, ... };
```

**Manual BNF** (line 2695): `'represents' <type_expr> 'as' <encoding>`

**Grammar** (lines 244, 301–312):
```
represents    T_REPRESENTS type_expr T_AS encoding
encoding:
  onehot      T_ONEHOT
  ord         T_ORD
  gray        T_GRAY
  explicit    '{' enum_binding_list '}'
```
`enum_binding` is `T_IDENT '=' T_INTEGER`.

**Findings**:
- **Match.**  All three sources agree.  The four encoding forms
  (onehot, ord, gray, explicit) are consistent.
- `enum_binding` uses `T_INTEGER` only — hex literals (`T_HEX_LIT`)
  are not accepted in explicit mappings.  Manual prose example uses
  decimal (line 735: `idle = 0, fetch = 1, execute = 3, writeback = 7`).
  Not a gap per se, but worth noting: `{ idle = 0xFF }` would fail
  to parse.

---

## 4. Set Types

**Manual prose** (lines 745–777): `set of irq`.  Operations: +, -, *,
=, #, in.  Set literals: `set of opfield { OP_BEQ, OP_BNE, ... }`.

**Manual BNF** (line 2691): `'set' 'of' <type_expr>`

**Grammar** (line 241): `set  T_SET T_OF type_expr`

**Findings**:
- **Match** for the type itself.
- Set literal syntax `set of T { ... }` appears in the expression
  grammar (line 496: `set_literal  T_SET T_OF type_expr '{' enum_list '}'`),
  not in `type_expr`.  This is correct — it's a value, not a type.
- BNF's primary expression section (line 2827) shows
  `'{' <expr_list> '}'` but does NOT show `set of T { ... }` as
  a primary expression.  **BNF omission**: set literal constructor
  is undocumented in the BNF.

---

## 5. Array Types

**Manual prose** (lines 779–792):
```
var mem : array [0..1023] of bits[32];
```
Fixed-range and open arrays (`array of T`).

**Manual BNF** (lines 2692–2693):
```
'array' '[' <expr> '..' <expr> ']' 'of' <type_expr>
'array' 'of' <type_expr>
```

**Grammar** (lines 242–243):
```
array       T_ARRAY '[' expr T_DOTDOT expr ']' T_OF type_expr
open_array  T_ARRAY T_OF type_expr
```

**Findings**:
- **Match.**  All three sources agree on both fixed and open array
  forms.

---

## 6. Nil Type

**Manual prose** (lines 794–805): `nil` type for sync-only channels.
No data value.

**Manual BNF** (line 2686): `'nil'`

**Grammar** (line 247): `nil_type  T_NIL`

**Findings**:
- **Match.**  All three sources agree.

---

## 7. String Type

**Manual prose** (lines 569–594): `string` type documented extensively.
Listed in reserved words (line 2543).

**Manual BNF** (line 2687): `'string'`

**Grammar**: **NOT PRESENT.**  There is no `string` production in
`type_expr`.  There is no `T_STRING` token in the lexer (`cast3.l`)
or tokens file (`cast3.t`).  The lexer only has `T_STRING_LIT` for
string literals.

**Findings**:
- **GAP**: The manual documents `string` as a type and the BNF lists
  it, but the parser cannot parse `var s : string`.  The keyword
  `string` is not even lexed as a token.  The `string(x, base)`
  function in the expression grammar (line 2826) uses the reserved
  word, suggesting the token existed at some point or is intended.
  **Parser is missing the string type entirely.**

---

## 8. Channel Type

**Manual prose** (lines 807–826): Channels are "untyped connection
handles."  Syntax: `var c := new(channel)`.

**Manual BNF** (line 2694): `'channel'` — bare, no parenthesized
argument.

**Grammar** (line 236): `channel  T_CHANNEL '(' type_expr ')'` —
requires a parenthesized type argument.

**Findings**:
- **GAP**: The grammar accepts `channel(nat[8])` (parameterized
  channel type) but the manual says channels are untyped and the BNF
  says bare `'channel'`.  Three-way disagreement:
  - Manual prose: untyped, used only with `new(channel)`
  - Manual BNF: `'channel'` (bare keyword)
  - Grammar: `T_CHANNEL '(' type_expr ')'` (parameterized)

  The design intent (manual) is that channels are untyped handles;
  the type lives on the ports.  The grammar's `channel(T)` form
  appears to be a legacy FCSP construct not documented in CHP-3.
  Either the grammar should accept bare `channel` (matching the BNF),
  or the parameterized form should be documented.

---

## 9. Process Types

**Manual prose** (lines 828–857):
```
type T <: process (-L : port nat[8]; +R : port nat[8]);
```
Port list with directions.  `port` is a type constructor.
Arrays of ports via `array [...] of port T`.

**Manual BNF** (line 2688): `'process' '(' <port_list> ')'`

**Grammar** (lines 231–233):
```
process           T_PROCESS '(' port_list ')'
process_methods   T_PROCESS '(' port_list ')' method_decl_list T_END
subtype_process   T_IDENT '.' T_IDENT T_PROCESS method_decl_list T_END
```

**Findings**:
- **GAP**: Grammar accepts two additional process type forms not
  documented in either the manual prose or BNF:

  1. `process_methods`: `process (...) method_list end` — a process
     type with method declarations (procedure/task signatures).
     Includes `override` definitions.  Not mentioned in the manual.

  2. `subtype_process`: `Intf.T process method_list end` — an
     extension of a qualified type with additional methods.
     Not mentioned in the manual.

  These appear to be an object-like method system on process types.
  The manual explicitly says "No object types" (line 268).  The
  grammar has a richer model than the manual documents.

- `method_decl_list` (lines 260–272) includes `proc_method`,
  `task_method`, and `override_def`.  The `override` keyword is in
  the reserved words list (line 2540) but its semantics are never
  documented in the manual prose.

---

## 10. Port Type

**Manual prose** (lines 834–836): "`port` is a type constructor.
`port T` is the type of a port carrying values of type T."

**Manual BNF** (line 2696): `'port' <type_expr>`

**Grammar** (line 245): `port_type  T_PORT type_expr`

**Findings**:
- **Match.**  All three sources agree.

---

## 11. Strap Type

**Manual prose**: Not in the Types chapter.  Mentioned elsewhere in
the manual as `strap` ports for configuration (AGENTS.md rule 9).

**Manual BNF**: **NOT PRESENT.**  The BNF's `<type_expr>` does not
include `'strap' <type_expr>`.

**Grammar** (line 246): `strap_type  T_STRAP type_expr`

**Findings**:
- **GAP**: The grammar accepts `strap T` as a type expression but
  the BNF chapter does not list it.  The manual prose mentions strap
  ports but does not define `strap` as a type constructor in the
  Types chapter.  **BNF omission.**  The strap type constructor
  should be added to the BNF alongside `port`.

---

## 12. Shared Type

**Manual prose** (lines 1585–1644): `shared` is a type constructor
like `port`.  Example: `-config : shared nat[0..31]`.

**Manual BNF** (line 2697): `'shared' <type_expr>`

**Grammar**: **NOT PRESENT.**  There is no `shared` production in
`type_expr`.  There is no `T_SHARED` token in the lexer or tokens
file.

**Findings**:
- **GAP**: The manual documents `shared` as a type constructor and
  the BNF lists it, but the parser has no `shared` token and cannot
  parse `shared nat[8]` as a type expression.  **Parser is missing
  the shared type entirely**, same situation as `string`.

---

## 13. Ghost Types (option, map, seq)

**Manual prose** (lines 2472–2478): Documented as ghost-only types:
- `option T` — nullable values
- `seq of T` — sequences
- `map from K to V` — key-value maps

**Manual BNF**: **NOT PRESENT.**  The BNF's `<type_expr>` does not
include option, seq, or map.

**Grammar** (lines 238–240):
```
option    T_OPTION type_expr
map       T_MAP T_FROM type_expr T_TO type_expr
seq       T_SEQ T_OF type_expr
```

**Findings**:
- **GAP**: The grammar accepts `option T`, `seq of T`, and
  `map from K to V` as type expressions, but the BNF chapter does
  not list any of them.  **BNF omission** — three type constructors
  in the grammar but missing from the BNF.
- The manual prose documents them only in the Ghost State section
  (lines 2472–2478), not in the Types chapter.  This is deliberate
  (they are ghost-only), but the BNF should still list them since
  they are valid `type_expr` productions.

---

## 14. Field Initializers

**Manual prose** (lines 686–693): Fields may have default
initializers: `opcode : bits[6] := 0`.

**Manual BNF**: `<field_decl>` is not explicitly shown — the BNF
shows `<field_list>` inside `record` but doesn't define `<field_decl>`.

**Grammar** (lines 294–295): `field_decl` is `ident_list ':' type_expr`.
No initializer.

**Findings**:
- **GAP**: Field initializers documented in prose but not accepted
  by parser.  Same finding as Gap 1 (Records) above.

---

## 15. Instantiated Qualified Types

**Manual BNF** (lines 2698–2699):
```
<ident>
<ident> '.' <ident>
```

**Grammar** (lines 248–250):
```
named              T_IDENT
qualified          T_IDENT '.' T_IDENT
inst_qualified     T_IDENT '(' actual_list ')' '.' T_IDENT
```

**Findings**:
- **GAP**: `inst_qualified` accepts `Buffer(8).T` — an instantiated
  qualified type.  This is not in the BNF.  **BNF omission.**

---

## Summary

| Type | Prose | BNF | Grammar | Status |
|------|-------|-----|---------|--------|
| Record | `record ... end` | `record field_list end` | `record field_list end` / `record end` | **GAP**: field initializers in prose, not in grammar |
| Record (empty) | Legal | Not shown | `record end` | Minor BNF omission |
| Enum | `{ a, b, c }` | `{ enum_list }` | `{ enum_list }` | **GAP**: empty enum in prose, not in grammar |
| Represents | 4 encodings | Matches | Matches | OK |
| Set | `set of T` | `set of type_expr` | `set of type_expr` | OK (set literal missing from BNF) |
| Array | Fixed + open | Matches | Matches | OK |
| Nil | `nil` | `nil` | `T_NIL` | OK |
| String | Documented | `string` | **MISSING** | **GAP**: no token or production |
| Channel | Untyped handle | `channel` (bare) | `channel(type_expr)` | **GAP**: 3-way disagreement |
| Process | `process(ports)` | `process(port_list)` | + methods + subtype | **GAP**: methods undocumented |
| Port | `port T` | `port type_expr` | `port type_expr` | OK |
| Strap | Mentioned | **MISSING** | `strap type_expr` | **GAP**: BNF omission |
| Shared | `shared T` | `shared type_expr` | **MISSING** | **GAP**: no token or production |
| Option | Ghost-only | **MISSING** | `option type_expr` | BNF omission |
| Map | Ghost-only | **MISSING** | `map from K to V` | BNF omission |
| Seq | Ghost-only | **MISSING** | `seq of type_expr` | BNF omission |
| Inst qualified | — | **MISSING** | `I(args).T` | BNF omission |

### Gaps by severity

**Parser missing features documented in manual (2)**:
1. `string` type — no token, no production
2. `shared` type — no token, no production

**Grammar/manual disagreement (3)**:
3. Record field initializers — prose says yes, grammar says no
4. Empty enumerations — prose says legal, grammar requires 1+ member
5. Channel type — prose says untyped, BNF says bare, grammar says parameterized

**Grammar features undocumented in manual (3)**:
6. Process methods (`process(...) method_list end`)
7. Subtype process (`I.T process method_list end`)
8. Override in method declarations

**BNF omissions (6)**:
9. Empty record case
10. `strap type_expr`
11. `option type_expr`
12. `map from type_expr to type_expr`
13. `seq of type_expr`
14. `I(args).T` (instantiated qualified type)
