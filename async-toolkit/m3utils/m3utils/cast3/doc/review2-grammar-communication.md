# Review: Grammar Consistency — Communication

Date: April 17, 2026.
Agent: C.

Comparison of communication syntax across three sources:
1. **CHP-3 manual prose** (`cast3/doc/cast3-manual.tex`)
2. **CHP-3 manual BNF** (same file, Chapter "Grammar")
3. **Parser grammar** (`cast3/parse/src/cast3.y`)

Also checked against **FCSP manual** (`csp/doc/csp/csp.tex`) for
the shared semantics that CHP-3 inherits.

---

## 1. Send Statement (`C!e`)

**FCSP** (lines 1419–1433): `OPort ! e` — send expression `e`
on output port `OPort`.

**Manual prose** (lines 1789–1802):
```
R!x;          (* send x on output port R *)
```
Documents type checking ("send expression must be assignable to the
port's type") and suspension semantics.

**Manual BNF** (line 2735): References `<send_stmt>` in the
`<chp_stmt>` alternatives but **never defines it**.

**Grammar** (lines 327, 366):
```
chp_atomic:
  lval_action    lvalue chp_lval_suffix

chp_lval_suffix:
  send           '!' expr
```

So send is `lvalue '!' expr` — the lvalue is the port, the expr is
the data.

**S-expression output** (cast3ParseExt.e line 664):
`(send <lvalue> <expr>)`

**Findings**:
- **BNF gap**: `<send_stmt>` is referenced but never defined.  The
  BNF should include:
  `<send_stmt> ::= <lvalue> '!' <expr>`
- Grammar and prose agree on the form.
- FCSP uses spaces around `!` (`OPort ! e`); CHP-3 doesn't require
  spaces but the form is the same.  **Match.**

---

## 2. Receive Statement (`C?x`)

**FCSP** (lines 1436–1452): `IPort ? v` — receive into writable
designator `v` from input port `IPort`.

**Manual prose** (lines 1789–1802):
```
L?y;          (* receive into y from input port L *)
```
Documents type checking and suspension semantics.

**Manual BNF** (line 2736): References `<recv_stmt>` in the
`<chp_stmt>` alternatives but **never defines it**.

**Grammar** (lines 327, 367):
```
chp_lval_suffix:
  recv           '?' lvalue
```

So receive is `lvalue '?' lvalue` — the first lvalue is the port,
the second is the target.

**S-expression output** (cast3ParseExt.e line 665):
`(recv <port-lvalue> <target-lvalue>)`

**Findings**:
- **BNF gap**: `<recv_stmt>` is referenced but never defined.  The
  BNF should include:
  `<recv_stmt> ::= <lvalue> '?' <lvalue>`
- Grammar and prose agree on the form.
- The receive target is an `lvalue`, meaning it can be a field access,
  array element, or bit-range — not just a variable name.  The manual
  prose uses simple examples (`L?y`) but doesn't restrict the target.
  **Match.**

---

## 3. Receive-Discard (`L?` as statement)

**FCSP**: No explicit receive-discard in FCSP.  The token is
always received into a variable.

**Manual prose**: Not documented as a statement form.  The manual
documents `L?` only as a receive *expression* (§Receive Expression,
lines 2266–2285).

**Manual BNF**: Not shown.

**Grammar** (line 368):
```
chp_lval_suffix:
  recv_discard   '?'
```

So `L?` as a statement (no target) is accepted by the grammar.

**S-expression output** (cast3ParseExt.e line 678):
`(recv-discard <lvalue>)`

**Findings**:
- **GAP**: The grammar accepts `L?` as a statement (receive and
  discard the value).  This is not documented in the manual.  It's
  semantically important for `nil`-typed channels where there's no
  value to store.  The manual says `Interrupt?` is valid for nil
  channels (line 805) but doesn't call out the statement form.

- **Ambiguity with receive expression**: Both `chp_lval_suffix:recv_discard`
  and `postfix_expr:recv_expression` match `lvalue '?'`.  These are
  distinguished by context:
  - As a statement: `lval_action` → `lvalue chp_lval_suffix` → `recv_discard` → S-expr `(recv-discard L)`
  - As an expression: `postfix_expr` → `recv_expression` → S-expr `(recv-expression L)`

  The parser resolves this because statements and expressions are in
  different grammar positions.  A standalone `L?;` is a statement
  (recv_discard).  In `R!(L?)` or `x := L?`, `L?` is an expression
  (recv_expression).  This is correct but undocumented.

---

## 4. Receive Expression (`L?` as expression)

**FCSP** (lines 1905–1932): `IPort ?` — receive into anonymous
location and return value.  Example: `C!(A? * B?)`.

**Manual prose** (lines 2266–2285):
```
L?
```
"The receive expression `L?` blocks until a value is available on
input port `L`, receives it into an anonymous location, and returns
the received value."  Examples: `R!L?`, `R!(A? + B?)`, `x := L?`.

**Manual BNF** (line 2797): `<lvalue> '?'`

**Grammar** (line 459):
```
postfix_expr:
  recv_expression   lvalue '?'
```

**S-expression output** (cast3ParseExt.e line 813):
`(recv-expression <lvalue>)`

**Findings**:
- **Match.**  All three sources agree.
- FCSP writes `IPort ?` (with space); CHP-3 writes `L?` (no space
  required).  Both are valid; the parser tokenizes `?` separately.

---

## 5. Probe (`#L`)

**FCSP** (lines 1894–1903): `#X` — true if a send/receive on port
`X` would execute without blocking.

**Manual prose** (lines 2232–2264):
```
#Chan
```
"Matches FCSP: if `Chan` is an input port, `#Chan` is true exactly
when the receive statement `Chan?x` would execute without blocking."
Examples: `#A`, `#B`, `#P`, `#Q`.

**Manual BNF** (line 2814): `'#' <expr>`

**Grammar** (line 471):
```
primary_expr:
  probe    '#' expr
```

**S-expression output** (cast3ParseExt.e line 825):
`(probe <expr>)`

**Findings**:
- **Match.**  All three sources agree.
- The probe operand is a full `expr`, not just an `lvalue`.  This is
  more permissive than FCSP (which says `#X` where `X` is a port
  name) or the CHP-3 manual prose (which uses identifiers only).
  In practice, only lvalues are meaningful probe targets, but the
  grammar allows `#(expr)` or `#(a+b)` — the elaborator would reject
  these.

### How `#` is distinguished from not-equal

The `#` character serves double duty:
1. **Not-equal operator**: `rel_expr '#' shift_expr` (line 418)
2. **Probe prefix**: `'#' expr` in `primary_expr` (line 471)

The parser resolves this through **grammar position**:
- As a **binary** operator: `#` appears between two expressions at
  the relational precedence level.  `a # b` is not-equal.
- As a **unary** prefix: `#` appears at the start of a primary
  expression (the innermost level of the precedence hierarchy).
  `#L` is a probe.

The LALR(1) parser handles this because:
- In `rel_expr: rel_expr '#' shift_expr`, the parser has already
  seen a complete `rel_expr` on the left.  The `#` is a binary
  operator that takes a right operand.
- In `primary_expr: '#' expr`, the `#` is the *first* token of an
  expression.  There is no left operand.

**Example**: `#A # B` parses as `(ne (probe A) B)` — the first `#`
is a probe (unary, starts the expression), the second `#` is
not-equal (binary, between two operands).

**Edge case**: `a # #b` — the first `#` is not-equal (binary after
`a`), the second `#` is probe (unary, starts the RHS primary).
Parses as `(ne a (probe b))`.

**No ambiguity in LALR(1)**: After reducing a left operand, the
parser sees `#` and knows it's the binary not-equal operator (shift
to consume the RHS).  At the start of an expression (or after any
operator), `#` has no left operand, so it's the probe prefix.

---

## 6. Peek Expression (`L#?`)

**FCSP** (lines 1934–1948): `# IPort ?` — peek at the next value
without consuming.  Syntactically `# IPort ?` (probe followed by
receive-expression).

**Manual prose** (lines 2287–2307):
```
L#?
```
"The peek expression `L#?` blocks until a value is available on
input port `L` and returns it without consuming the channel token."
"Equivalent to FCSP's `#L?`; CHP-3 uses the merged token `#?`
(placed after the port name) to avoid an LALR conflict with the
prefix probe `#L`."

**Manual BNF** (line 2798): `<lvalue> '#?'`

**Grammar** (line 460):
```
postfix_expr:
  peek_expression   lvalue T_PEEK_OP
```

**Lexer** (cast3.l line 101): `T_PEEK_OP  "#?"`

**S-expression output** (cast3ParseExt.e line 814):
`(peek <lvalue>)`

**Findings**:
- **Match.**  All three sources agree on CHP-3's syntax: `L#?`
  (postfix merged token).
- **FCSP divergence**: FCSP writes `#L?` (prefix `#` + postfix `?`,
  two tokens).  CHP-3 writes `L#?` (postfix `#?`, single merged
  token).  This is a deliberate design decision to avoid the LALR(1)
  conflict:
  - In FCSP, `#L?` starts with `#`, which the CHP-3 parser would
    interpret as the probe prefix.  The parser would parse `#L` as
    `(probe L)`, then see `?` and have no valid continuation.
  - By using `#?` as a single postfix token, CHP-3 avoids this.
    The parser sees `lvalue T_PEEK_OP` unambiguously.
- The manual correctly documents this divergence and explains the
  rationale.

---

## 7. Channel Declarations in Subcells

**Manual prose** (lines 1682–1686):
```
var c := new(channel);
```

**Manual BNF**: Not shown explicitly for subcells.  The BNF shows
`<chp_stmt>` containing `<var_decl>` but the subcells declarations
are different from CHP variable declarations.

**Grammar** (lines 173–175):
```
subcells_stmt:
  chan_decl        T_VAR T_IDENT ':' type_expr ';'
  chan_array_decl  T_VAR T_IDENT '[' T_IDENT ']' ':' type_expr ';'
  chan_decl_slack  T_VAR T_IDENT ':' type_expr T_SLACK expr ';'
```

**Findings**:
- **GAP**: Major syntax disagreement between manual and grammar.

  The manual shows channel creation with `:= new(channel)` — this
  is an initializer expression form.  The grammar shows
  `var c : type_expr` — this is a type annotation form.

  In the grammar, a channel is declared as:
  ```
  var mid : channel(nat[8]);     (* parameterized channel type *)
  ```
  In the manual, the intent is:
  ```
  var c := new(channel);         (* untyped channel handle *)
  ```

  These are fundamentally different models:
  - Grammar: channels are typed (`channel(T)`), declared with type
    annotation
  - Manual: channels are untyped handles, created with `new(channel)`

  The grammar has NO `:= new(channel)` form for channel declarations
  in subcells.  The `new` keyword exists only in instance
  declarations (`new_instance`, `new_array_inst`), not in channel
  declarations.

  Either the grammar or the manual needs to change.  The REFERENCE
  files (which are the highest authority) should determine which
  model is correct.

- **Slack syntax**: The grammar accepts `var c : T slack N` for
  channels with explicit slack (line 175).  The manual mentions slack
  only on `new(channel)` form: `var d := new(channel) slack 2`.
  **Minor disagreement** on which syntactic position carries the
  slack annotation.

- **Indexed channel arrays**: The grammar accepts
  `var c[i] : type_expr` (line 174) for indexed channel
  declarations inside elaboration-time loops.  This is not
  explicitly documented in the manual BNF but is implied by the
  subcells elaboration loop examples (line 1703).  **Minor BNF
  omission.**

---

## 8. Simple If (`#[...]`)

**Manual prose** (lines 1880+): `#[...]` is a simple if statement
(non-blocking selection).

**Manual BNF** (lines 2751–2752):
```
'#[' <guard> { ':' <guard> } ']'
'#[' <guard> { '[]' <guard> } ']'
```

**Grammar** (line 335):
```
chp_atomic:
  simple_if    T_HASHBRACKET guard_list ']'
```

**Lexer** (cast3.l line 100): `T_HASHBRACKET  "#["`

**Findings**:
- **Match.**  `#[` is lexed as a single token `T_HASHBRACKET`,
  avoiding ambiguity with the probe `#` followed by `[`.  The grammar
  and BNF agree.

---

## Summary

| Feature | Manual Prose | Manual BNF | Grammar | Status |
|---------|-------------|-----------|---------|--------|
| Send `C!e` | Documented | Referenced, undefined | `lvalue '!' expr` | **BNF gap** (not defined) |
| Receive `C?x` | Documented | Referenced, undefined | `lvalue '?' lvalue` | **BNF gap** (not defined) |
| Receive-discard `L?` stmt | Not documented | Not shown | `lvalue '?'` (recv_discard) | **GAP**: grammar-only |
| Receive-expr `L?` expr | Documented | `lvalue '?'` | `lvalue '?'` | OK |
| Probe `#L` | Documented | `'#' expr` | `'#' expr` | OK |
| `#` disambiguation | Not discussed | Not discussed | Unary vs binary position | OK (works correctly) |
| Peek `L#?` | Documented | `lvalue '#?'` | `lvalue T_PEEK_OP` | OK |
| FCSP peek `#L?` | Noted as FCSP form | Not applicable | Not accepted | OK (deliberate) |
| Channel decl | `new(channel)` | Not defined | `var c : type_expr` | **GAP**: model disagreement |
| Channel slack | `new(channel) slack N` | Not defined | `var c : T slack N` | **Minor** syntax position |
| Indexed channels | Implied | Not shown | `var c[i] : T` | Minor BNF omission |
| Simple if `#[...]` | Documented | Documented | `T_HASHBRACKET` | OK |

### Gaps by severity

**Semantic model disagreement (1)**:
1. Channel declarations in subcells: manual says `new(channel)` (untyped
   handle + expression), grammar says `var c : channel(T)` (typed
   annotation).  Needs design decision.

**BNF definitions missing (2)**:
2. `<send_stmt>` referenced but never defined
3. `<recv_stmt>` referenced but never defined

**Undocumented grammar feature (1)**:
4. Receive-discard `L?` as a statement (producing `(recv-discard L)`) —
   the grammar accepts it but the manual only documents `L?` as an
   expression form.

### How `#` is distinguished: summary

| Context | Token | Meaning |
|---------|-------|---------|
| Start of expression | `#` | Probe prefix (`(probe expr)`) |
| Between expressions | `#` | Not-equal binary operator (`(ne a b)`) |
| After lvalue | `#?` | Peek postfix (`(peek lvalue)`) |
| Start of statement | `#[` | Simple-if opener (single token) |

All four uses of `#` are unambiguous in LALR(1) because they differ
in parser state (start-of-expression vs infix vs postfix vs
statement-start).  The lexer helps by merging `#?` and `#[` into
single tokens (`T_PEEK_OP`, `T_HASHBRACKET`), preventing the parser
from seeing a bare `#` in positions where it would conflict.
