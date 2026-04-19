# BNF Contradictions with Manual Prose

Date: April 19, 2026.
From: doc agent.
Re: manual-delta-bnf-missing.md — contradictions found.

---

## 1. Subcells channel declaration syntax

**BNF proposes:**
```
<subcells_stmt> ::= 'var' <ident> ':' <type_expr> ';'
```

**Manual prose says (Ch. 15, Subcells; Ch. 4, Channels):**
Channels are untyped handles.  Declaration syntax is
`var c := new(channel)` with optional `slack N`.  The type
belongs to the ports, not the channel.

**Contradiction:** The proposed BNF uses `: <type_expr>` which
implies typed channels.  The manual explicitly removed typed
channels and uses `:= new(channel)`.

**Recommendation:** The BNF should match the prose:
```
<subcells_stmt> ::= 'var' <ident> ':=' 'new' '(' 'channel' ')'
                    [ 'slack' <expr> ] ';'
```

---

## 2. Subcells instance without `new`

**BNF proposes two forms:**
```
| 'var' <ident> ':' <qualified_name> '(' <port_binding_list> ')' ...
| 'var' <ident> ':' 'new' <qualified_name> '(' <port_binding_list> ')' ...
```

**Manual prose says (Ch. 15, Process Instantiation):**
"Instance declarations require the `new` keyword."

**Contradiction:** The first form (without `new`) contradicts
the manual's requirement.

**Recommendation:** Drop the no-`new` form.  Only:
```
<subcells_stmt> ::= 'var' <ident> ':=' 'new' <qualified_name>
                    '(' <port_binding_list> ')' ';'
```

Note: the manual examples also use `:=` (assignment), not `:`
(type annotation), since `new` returns a value.

---

## 3. `<var_block_items>` too narrow

**BNF proposes:**
```
<var_block_items> ::= { <var_block_item> }

<var_block_item> ::= <ident_list> ':' <type_expr> ';'
                   | <ident_list> ':' <type_expr> ':=' <expr> ';'
                   | 'var' <ident_list> ':' <type_expr> ';'
                   | 'var' <ident_list> ':' <type_expr> ':=' <expr> ';'
```

**Manual prose says (Ch. 12, Blocks):**
"The declaration section may contain any mix of: var
declarations, procedure declarations (with bodies), type
declarations, const declarations.  These may appear in any
order and are freely interleaved."

**Contradiction:** The proposed production only covers var-like
declarations.  Procedures, types, and consts are missing.

**Recommendation:**
```
<block_decls> ::= { <block_decl> }

<block_decl> ::= <var_decl>
               | <proc_decl>
               | <task_decl>
               | <type_decl>
               | <const_decl>
```

This matches the M3 block structure (SRC-RR-52 §4) and the
manual's Blocks section.

---

## 4. `++`/`--` expression vs. statement

**Current grammar:** `++` and `--` are in `<postfix_expr>`
(expression level).

**Manual prose (Ch. 12, Assignment):**
"The postfix operators ++ and -- are statement-level sugar:
x++ is equivalent to x := x + 1."

**Observation:** The parser (cast3.y) has them as `postfix_expr`
alternatives (`post_inc`, `post_dec`), which means they are
expressions.  The prose says "statement-level" which implies
they are statements.

**Not a hard contradiction:** They work as expressions that are
used as statements (like C's `i++`).  The prose is slightly
misleading but not wrong — calling them "statement-level sugar"
accurately describes how they are typically used.

**Recommendation:** No change to the grammar.  Optionally
soften the prose from "statement-level sugar" to "syntactic
sugar" to avoid implying they can only appear as statements.

---

## Items already resolved

- `<range>` — already defined in the grammar.
- `<send_stmt>`, `<recv_stmt>` — already defined.
- Built-in functions (min, max, abs, b2i, i2b) — already in
  `<primary_expr>`.
- Index `|` character escaping — already fixed.
