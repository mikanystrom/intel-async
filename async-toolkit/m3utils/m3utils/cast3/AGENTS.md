# AGENTS.md — Multi-Agent Conventions

Last updated: April 14, 2026.

## Agent Domains

| Agent | Domain | Branch |
|-------|--------|--------|
| A | Elaborator, interpreter, multi-file | `cast3-agent-a` |
| B | Lean proofs, extraction, refinement | `cast3-agent-b` |
| C | Parser, grammar, language surface | `cast3-agent-c` |
| D | Synthesis, marked-graph, RTL emission | `cast3-agent-d` |

## Git Workflow

- Each agent works on `cast3-agent-{a,b,c,d}`.
- The supervisor merges to `csp-decomposition`.
- Before starting: `git fetch origin && git merge origin/csp-decomposition`.
- Commit messages start with `cast3:`.
- Include `Co-Authored-By: Claude Opus 4.6 (1M context) <noreply@anthropic.com>`.

## CHP Style

**All agents must follow the CHP-3 Style Guide** (`cast3/doc/chp-style-guide.tex`).

Summary of the 10 rules:

1. **No magic numbers.** Constants in the types interface, referenced by name.
2. **Named types everywhere.** If `word = bits[32]`, never write `bits[32]`.
3. **Factor into procedures.** Main loop fits on half a page (~20 lines).
4. **Parameterize.** Use generics (`FPAdd(E, M)`), not specialized versions.
5. **Separate interface from implementation.** Types in interface, code in module.
6. **One process per file.** Pipeline stages in separate files.
7. **First-class inter-stage types.** Record types for pipeline channels.
8. **Ghost state for invariants.** `seq`, `set`, `map`, `option` for proofs.
9. **Strap ports for configuration.** Denormal on/off, rounding mode.
10. **Comments say why.** The CHP says how; comments say why and what the invariant is.

## mscheme Idioms

- Use `(newline)` not `\n` in display strings (mscheme doesn't interpret `\n`).
- Use `(string #\newline)` for NL constants.
- `assoc` uses `equal?` (works with strings).
- Hash tables: `(require-modules "hashtable")`, then `(make-string-hash-table N)`.
- `sort` takes a comparison: `(sort lst <)`.
- `filter` is available: `(filter pred lst)`.

## File Conventions

- `.cast3` files: CAST-3/CHP-3 source
- `.expected.sexp`: expected parser output (positive test)
- `.expected-error`: expected error message (negative test)
- `.expected-output`: expected interpreter output
- US spelling in all prose and comments.
- Full dates in all documents (April 14, 2026, not April 2026).

## Issue Tracker

See `cast3/ISSUES.md` for the full list. Before starting work, check
that the issue is OPEN and not assigned to another agent.

## Key Reference Files

| File | Purpose |
|------|---------|
| `doc/cast3-grammar.md` | Authority on syntax |
| `contracts/sexp-schema.md` | Authority on S-expression format |
| `doc/cast3-manual.tex` | Language reference manual |
| `doc/chp-style-guide.tex` | CHP coding conventions |
| `ISSUES.md` | Issue tracker |
