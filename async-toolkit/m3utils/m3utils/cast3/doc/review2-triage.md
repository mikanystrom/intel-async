# Review Round 2 — Triage

Date: April 17, 2026.

Decisions from walking through review2 reports with the user.

---

## Parser fixes needed

### P1. Remove `=` as assignment
Parser still accepts `lvalue = expr`. Remove `eq_assign`
production. `:=` is the only assignment operator.

### P2. Keep compound assignments
`+=`, `-=`, `*=`, `/=`, `%=`, `&=`, `|=`, `^=`, `<<=`, `>>=`
are in the parser and should stay. Document them in the manual
as sugar (e.g., `x += y` ≡ `x := x + y`).

### P3. `_` nondeterministic value — keep and document
Parser accepts `_` as a primary expression. This is supported.
Document in the manual as both lvalue (discard: `L?_`) and
expression (arbitrary value: `R!_`).

### P4. Option types (`none`, `some`) — keep, for ghosts
Already in the manual for ghost types. Parser support is
correct.

### P5. Relational operators — make non-associative
`a < b < c` should be a parse error. Change `rel_expr` from
left-recursive to non-recursive: `shift_expr rel_op shift_expr`.

### P6. Remove `choose()`
Not part of CHP-3. Remove from parser if present. CHP-3 uses
`<? cond -> e1 [] else -> e2 >` instead.

### P7. Two-arg `assert` — add to parser
Parser only has one-arg. Add `assert(expr, expr)` production.
Manual already documents both forms.

### P8. `string(x, base)` — add production or verify
Need dedicated production since `string` is a reserved keyword
and can't be used as function name in `lvalue(args)` path.

### P9. `div`/`mod` tokens — regenerate parser
Grammar has the productions, but parser binary hasn't been
regenerated to include `T_DIV_KW` and `T_MOD_KW` tokens.

### P10. Remove `module extends` and `abstraction`
Already decided in triage round 1. Remove productions from
parser.

### P11. Field access on expressions — fix parser
Parser only allows `.field` on `primary_expr`, not on
`postfix_expr`. `f(x).field` doesn't parse. Fix to allow
field access on any `postfix_expr`.

### P12. `++`/`--` — statements only, not expressions
Remove from `postfix_expr`. Keep in `chp_lval_suffix` as
statement sugar. They have no return value.

---

## Manual documentation needed

### D1. Compound assignments — document
`+=` etc. are sugar. Add to operators section.

### D2. `_` nondeterministic value — document
Bitbucket (lvalue) and arbitrary value (expression).

### D3. Simulation-only functions — document
Follow FCSP: `random`, `simtime`, `walltime`, `time`.
Note they are available in simulation context only, not
synthesizable.

### D4. Module initialization order — document
Topologically sorted by import dependencies, as in M3.
Each module's `begin...end` body executes exactly once,
before first access to any exported object.

### D5. `<; i:N:body>` — move in manual grammar
Currently listed under reduce_loop in BNF. It's a statement
form, not an expression. Move to statement section.

### D6. `{ expr_list }` anonymous aggregate — remove from BNF
Parser doesn't support bare-brace aggregates. Remove from
manual grammar. Use `set of T { ... }` for set literals.

### D7. `0b`/`0o` literal prefixes — verify in lexer
Manual documents them. Verify the lexer handles them. If not,
implement.
