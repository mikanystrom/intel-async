# Manual Delta: Parenthesized Replication Syntax

**Date:** April 20, 2026
**Sections affected:** 13.14 (Counted Loops), 13.15 (Parallel Replication),
13.16 (Reduce Expressions), 13.7 (Conditional Expression),
possibly 7.x (Subcells elab loops), BNF appendix

## Summary

All angle-bracket `<...>` forms are replaced with parenthesized
`(...)` forms, following Manohar's ACT language (Yale asyncvlsi/act,
see https://github.com/asyncvlsi/act and the ACT CHP reference at
https://avlsi.csl.yale.edu/act/doku.php?id=language:langs:chp).

This eliminates the `>` ambiguity: in the old syntax, `>` served
as both the greater-than operator and the closing delimiter of
`<...>` constructs, requiring parenthesization of `>` and `<`
comparisons inside angle-bracket forms.  With `(...)`, the closer
is `)`, which is never ambiguous.

## Old syntax -> New syntax

| Old | New | Meaning |
|-----|-----|---------|
| `<i : N : body>` | `(; i : N : body)` | Sequential counted loop (runtime) |
| `<,i : N : body>` | `(, i : N : body)` | Parallel replication (elab-time) |
| `<+ i : N : expr>` | `(+ i : N : expr)` | Sum reduce |
| `<* i : N : expr>` | `(* i : N : expr)` | Product reduce |
| `<& i : N : expr>` | `(& i : N : expr)` | And reduce |
| `<\| i : N : expr>` | `(\| i : N : expr)` | Or reduce |
| `<^ i : N : expr>` | `(^ i : N : expr)` | Xor reduce |
| `<? e -> e1 : e2>` | `(? e -> e1 : e2)` | Conditional expression |
| (none) | `([] i : N : guard -> body)` | Replicated nondeterministic selection |
| (none) | `(: i : N : guard -> body)` | Replicated deterministic selection |

The `<; i : N : body>` form mentioned in Section 13.16 also
becomes `(; i : N : body)` (same as the counted loop).

## New forms: replicated selection

Two new forms follow ACT:

- `([] i : N : g -> S)` expands to `[ g_0 -> S_0 [] g_1 -> S_1 [] ... ]`
  (nondeterministic selection over the range).
- `(: i : N : g -> S)` expands to `[ g_0 -> S_0 : g_1 -> S_1 : ... ]`
  (deterministic selection over the range).

These are elaboration-time constructs: `N` must be a constant.

## Subcells elab loops

The subcells elaboration loop also changes:

| Old | New |
|-----|-----|
| `<i : range : subcells_body>` | `(; i : range : subcells_body)` |

## References to add

Add a citation for ACT:

    @misc{act,
      author = {Rajit Manohar},
      title  = {{ACT}: An Asynchronous Circuit Toolkit},
      year   = {2024},
      url    = {https://github.com/asyncvlsi/act},
      note   = {Yale University}
    }

In the relevant sections, add a note like: "The parenthesized
replication syntax follows ACT~\cite{act}."

## Rationale

The `<...>` syntax inherited from FCSP creates an LR(1) parsing
conflict: `>` as greater-than vs `>` as closing delimiter.
ANTLR (LL) resolves this with arbitrary lookahead; kyacc (LR)
cannot.  ACT avoids the problem entirely by using `(...)`.
FCSP's kyacc parser works only because its default conflict
resolution (reduce-first) happens to make `>` always close,
at the cost of requiring parentheses around `>` comparisons
inside angle-bracket forms.  The ACT approach has no such
restriction.
