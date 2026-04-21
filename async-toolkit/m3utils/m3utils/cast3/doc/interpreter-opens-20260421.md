# Interpreter Feature Gaps — 2026-04-21

Features documented in the manual (chapters 12-13) that the
interpreter (`interp.scm` + `interp-mips.scm`) does NOT handle.

## Chapter 12: Statements

| Feature | Manual § | S-expression tag | Status |
|---------|----------|-----------------|--------|
| Task definition in CHP | §12 (blocks) | `chp-task-def` | Registered in proc-table but task-specific blocking semantics untested |
| Replicated det selection | §12.13 | `repl-sel` (det) | Not in interp-stmt dispatch |
| Replicated nondet selection | §12.13 | `repl-sel` (nondet) | Not in interp-stmt dispatch |
| Multi-guard repetition | §12.8 | N/A | Parser rejects `:` and `[]` inside `*[...]` |
| Parallel replication | §12.10 | `counted-loop` with `,` | `counted-loop` handled but only sequential form |
| Scheduling pragmas | §12.14 | `pragma` | Passed through, correctly ignored |
| Ghost assignment | §16.1 | `ghost-assign` | Handled (pass-through, no ghost tracking) |

## Chapter 13: Expressions

| Feature | Manual § | S-expression tag | Status |
|---------|----------|-----------------|--------|
| `min(a, b)` | §13.11 | `call "min"` | Not in eval-expr; not in proc-table |
| `max(a, b)` | §13.11 | `call "max"` | Not in eval-expr; not in proc-table |
| `abs(x)` | §13.11 | `call "abs"` | Not in eval-expr; not in proc-table |
| `log2(x)` | §13.11 | `call "log2"` | Not in eval-expr (test exists: builtin_log2) |
| String + int concat | §13.5 | `add (string-lit ...) (ident ...)` | `+` only handles int+int |
| `random(x)` | §13.11.1 | `call "random"` | Simulation-only; not implemented |
| `simtime()` | §13.11.1 | `call "simtime"` | Simulation-only; not implemented |
| `rep(e, T)` | §13.9 | `rep` | Not in eval-expr |
| `abstract(e)` | §13.9 | `abstract` | Not in eval-expr |
| `decode(e, T)` | §13.9 | `decode` | Not in eval-expr |
| `val(n, T)` | §13.9 | `val` | Not in eval-expr (test exists: val_expr) |
| Peek expression `L#?` | §14.5 | `peek` | Not in eval-expr |
| Set literal | §4.9 | `set-literal` | eval-expr builds bitmask but interp doesn't handle all forms |

## Parser Contradictions Found

| Feature | Manual § | Parser behavior |
|---------|----------|----------------|
| Multi-guard repetition `*[g1->s1 : g2->s2]` | §12.8 | Rejected: `:` and `[]` not accepted inside `*[...]` |
| Replicated det selection `(: i:N: g->s)` | §12.13 | Works with parenthesized syntax |
| Replicated nondet selection `([] i:N: g->s)` | §12.13 | Works with parenthesized syntax |
| `bitsize(bits[8])` with type expression | §13.9 | Rejected: requires named type, not type expression |

## Notes

- The "workaround" for multi-guard repetition is to nest a selection
  inside a single-guard loop: `*[ g -> [ g1->s1 [] g2->s2 ] ]`
- Built-in functions (min, max, abs, log2) could be added to
  interp-mips.scm's eval-expr extension or as pre-registered
  entries in `*proc-table*`.
- String+int concatenation requires extending the `add` case in
  eval-expr to handle mixed string/integer operands.
