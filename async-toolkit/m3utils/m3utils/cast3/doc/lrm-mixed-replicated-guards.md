# LRM Update: Mixed Replicated and Non-Replicated Guards (#71)

## What needs documenting

The grammar allows mixing ordinary and replicated guards in one
selection, but the manual's Replicated Selection section (around
line 3146) only shows the pure-replicated form.  This delta
specifies the prose to add.

## Grammar (already in cast3.y)

```
guard_list:
    guard_element
  | guard_list ':' guard_element       (* nondeterministic *)
  | guard_list '[]' guard_element      (* deterministic *)

guard_element:
    guard                                         (* ordinary *)
  | '(' '[]' ident ':' range ':' guard ')'        (* replicated det *)
  | '(' ':' ident ':' range ':' guard ')'         (* replicated nondet *)
```

A guard list is a flat sequence of guard elements separated by
`[]` (deterministic) or `:` (nondeterministic).  Each element is
either an ordinary guard or a replicated guard.  Mixing is
permitted: the separator between elements determines determinism,
not the element form.

## Proposed manual text

Insert after the existing example (line 3165) and before the
Expressions chapter, replacing the `% Scheduling Pragmas` comment:

---

**Mixed guard lists.**
A selection may contain both ordinary and replicated guard elements
in the same guard list:

```
[ g1 -> S1
[] ([] i : N : h(i) -> T(i))
[] g2 -> S2
]
```

This expands (at elaboration time) to:

```
[ g1 -> S1
[] h(0) -> T(0)
[] h(1) -> T(1)
  ...
[] h(N-1) -> T(N-1)
[] g2 -> S2
]
```

The replicated element is unrolled in place; ordinary guards
before and after it are preserved.  Multiple replicated elements
may appear in one guard list, and they may be interspersed with
ordinary guards in any order.

**Determinism rule.**
The separator between guard elements determines whether a pair of
adjacent guards is evaluated deterministically (`[]`) or
nondeterministically (`:`).  A replicated element inherits the
separator that precedes it.  Within the expansion of a single
replicated element, the separator matches the element's own form:
`([] ...)` expands with `[]`, `(: ...)` expands with `:`.

It is an error to mix `[]` and `:` separators in the same guard
list (the parser rejects this).  A deterministic replicated element
`([] ...)` in a nondeterministic guard list, or vice versa, is
not prohibited by the grammar but is poor style; use the matching
form.

**Else guards.**
An `else` guard may appear alongside replicated elements:

```
[ ([] i : N : x = i -> handle(i))
[] else -> default_action
]
```

The `else` guard fires only when no expanded guard (and no other
ordinary guard) is true.

**Empty range.**
When a replicated element has an empty range (lo > hi), it
contributes zero guards to the list.  If the selection contains
only that element, the result is an empty guard list, which
is a static error (abort).

---

## Implementation status

All four pipeline stages handle mixed guards:

| Stage | Status |
|-------|--------|
| Parser | `guard_element` production accepts mixed lists |
| Elaborator | `elab-resolve.scm` resolves range + guard with loop variable |
| Interpreter | `expand-repl-guards` unrolls before selection eval |
| Compiler | `cast3c-lower.scm` `chp3-expand-and-lower-guards` unrolls inline |

27/82 replicated guard tests pass.  The 55 failures are due to
repl-inside-do-loop ordering and procedure inliner conflicts,
not mixed-guard handling (see `replicated-guards-study.md`).
