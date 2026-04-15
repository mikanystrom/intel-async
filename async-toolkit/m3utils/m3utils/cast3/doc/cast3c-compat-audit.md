# cast3c Adapter Compatibility Audit

**Date:** April 15, 2026
**Author:** Agent B
**Scope:** `cast3/elaborate/src/cast3c-adapter.scm` output vs cspc shared passes in `csp/src/`

## Adapter Output Summary

The adapter (`chp3-to-cspc`) converts CHP-3 S-expressions to cspc internal
format.  It emits the following node types:

**Statements:** `sequence`, `parallel`, `do`, `local-if`, `send`, `recv`,
`assign`, `var1` (with `decl1`), `skip`, `eval` (wrapping `apply`).

**Expressions:** `(id name)`, raw numbers, `(+ a b)`, `(- a b)`, `(* a b)`,
`(/ a b)`, `(% a b)`, `(** a b)`, `(== a b)`, `(!= a b)`, `(> a b)`,
`(< a b)`, `(>= a b)`, `(<= a b)`, `(& a b)`, `(| a b)`, `(^ a b)`,
`(<< a b)`, `(>> a b)`, `(not a)`, `(- a)` (unary), `(bits base lo hi)`,
`(member-access base field)`, `(array-access base idx)`, `(probe port)`,
`(apply (id choose) cond then else)`, `(apply (id name) args...)`,
`(loop-expression ...)`.

**Types:** `(integer const? signed? width interval)`, `(boolean const?)`,
`(structure #f anon fields)`, `(array (range lo hi) elemtype)`.

---

## 1. visit.scm — COMPATIBLE

The statement walker (`prepostvisit-stmt`, line 123) dispatches on `car` of
the statement.  It handles all adapter-emitted statement types:

| Adapter output | visit.scm handler (line) | Status |
|---|---|---|
| `sequence`, `parallel` | Line 138–140 | OK |
| `var1` | Line 158–165 (delegates to `prepostvisit-var1-stmt`) | OK |
| `assign` | Line 143–153 | OK |
| `recv`, `send` | Line 168 | OK |
| `do`, `local-if` | Line 170–179 (shared `do if nondet-if nondet-do local-if` case) | OK |
| `eval` | Line 182–195 | OK |
| `skip` | Line 127 (handled by `get-stmt-type` returning `'skip`) | OK |

The expression walker (line 314) handles all adapter-emitted expression
types including `id`, all binary/unary operators, `apply`, `member-access`,
`array-access`, `probe`, `bits`, and `loop-expression`.

The `else` guard symbol is correctly handled at line 177:
`(if (eq? guard 'else) 'else (expr guard))`.

**No issues found.**

---

## 2. analyze.scm — COMPATIBLE

`find-declared-vars` (line 65) extracts variable names from `var1` statements:

```scheme
(map cadr (map cadadr (find-var1-stmts lisp)))
```

For adapter output `(var1 (decl1 (id name) type none))`:
- `find-var1-stmts` returns the `(var1 ...)` node.
- `cadadr` extracts `(id name)` (the `cadr` of `decl1`).
- `cadr` extracts `name` (the symbol).

This matches the adapter's format exactly.  The `decl1` structure
`(decl1 (id name) type dir)` with `dir = none` is the standard
post-desugar form that `analyze.scm` expects.

**No issues found.**

---

## 3. blocking.scm — COMPATIBLE

`stmt-may-block?` (line 52) uses `visit-stmt` to walk the AST, so it
recurses into all compound statement types (`sequence`, `parallel`, `do`,
`local-if`, etc.) via the visit.scm walker.  Its statement visitor checks
for `recv`, `send`, `waitfor`, `if`, `nondet-if`, `waiting-if`; its
expression visitor checks for `apply`, `call-intrinsic`, `recv-expression`,
`peek`.  All adapter-emitted blocking constructs (`send`, `recv`, and
`apply` expressions inside `eval`) are detected.

`insert-block-labels` (line 124) raises an error on `do` (line 166), but
this is safe because `remove-do` runs in compile2 (well before compile7
where `insert-block-labels` runs), converting `do` to `while` + `local-if`.

The `local-if` type falls through to `(else s)` in `insert-block-labels`,
which is correct — `local-if` is non-blocking by definition.

**No issues found.**

---

## 4. simplify.scm — COMPATIBLE

`simplify-one-stmt` (line 9) checks:
- `compound-stmt?` (tests for `parallel` or `sequence`) — handles adapter's
  `sequence` and `parallel`.
- `local-if?` — handles adapter's `local-if` (simplifies single-else-clause
  case).
- `eval?` — handles adapter's `eval` (removes `assert(#t)`).
- Default `else` — returns other statements unchanged.

All adapter output types are handled or pass through safely.

**No issues found.**

---

## 5. codegen-m3.scm — COMPATIBLE

`*known-stmt-types*` (line 3109) is:
```
recv send assign eval goto local-if while sequence sequential-loop
skip structdecl lock unlock waitfor
```

By the time codegen runs (after all 9 compile passes), adapter-emitted
nodes have been transformed:

| Adapter output | Transformed to | By which pass |
|---|---|---|
| `do` | `while` + `local-if` | `remove-do` (compile2) |
| `parallel` | split into separate blocks, or `sequence` | `sequentialize-nonblocking-parallels` (compile5) + `scan-stmt` (compile8) |
| `var1` | filtered out by `filter-out-var1s` | `m3-write-block` (compile9/codegen) |
| `loop-expression` | `assign` | `remove-loop-expression` (compile2) |
| `apply` (in eval) | `call-intrinsic` | `inline-evals` (compile2) |

All surviving statement types are in `*known-stmt-types*`.

**No issues found.**

---

## 6. inline.scm — COMPATIBLE

`inline-evals` (line 12) looks for:
- `(eval (apply (id fname) args...))` — matched at line 220 via
  `(eq? (caadr s) 'apply)`.
- `(assign lhs (apply (id fname) args...))` — matched at line 233 via
  `(eq? (car rhs) 'apply)`.

The adapter emits these forms for:
- Task/function calls as statements: `(eval (apply (id name) args...))` —
  matches the `eval` case.
- `assert`: `(eval (apply (id assert) expr))` — matches; `assert` is not
  in `func-tbl`, so it becomes `(call-intrinsic assert expr)`.
- `print`: `(eval (apply (id print) expr))` — same treatment.
- Conditional expression `if-expr`: `(apply (id choose) cond then else)` —
  appears inside `assign` RHS; `inline-evals` converts it to
  `(call-intrinsic choose ...)`, then `remove-choose` handles it.

The function name extraction `(cadadadr s)` correctly reaches the symbol
inside `(eval (apply (id name) ...))`.

**No issues found.**

---

## 7. selection.scm — COMPATIBLE

`make-selection-implementation` (line 13) only processes `if` and
`nondet-if` statements.  The adapter emits `local-if` directly (not `if`),
so the selection pass (`simplify-if` in cspc.scm:1268) does not touch
adapter output.  This is correct — `local-if` is the post-selection form.

Within `implement-local-if` (line 60), the `else` symbol is handled at
line 72: `(if (eq? g 'else) 'else ...)`.  The adapter's
`cast3c-convert-guard` emits `(else body)` as a clause, placing `'else`
in the guard position, which matches this expectation.

Other functions that process `local-if` (e.g., `simplify-local-if` in
simplify.scm, `scan-local-if` in blocking.scm, the visit.scm walker) all
check `(eq? guard 'else)` consistently.

**No issues found.**

---

## 8. passes.scm — COMPATIBLE

The 9-pass pipeline (`compile!`) runs in order:

| Pass | Key operations | Adapter compatibility |
|---|---|---|
| compile1 | `uniquify-loop-dummies` | OK — adapter doesn't emit loop dummies |
| compile2 | `inline-evals`, `remove-do`, `remove-choose`, `simplify-if`, `convert-waiting-ifs`, `remove-loop-expression` | OK — all adapter output types handled |
| compile3 | `convert-send-struct`, `convert-recv-struct`, `fold-constants` | OK — `send`/`recv` and constant exprs handled |
| compile4 | `fold-constants`, `constantify-constant-vars` | OK — standard optimization |
| compile5 | `sequentialize-nonblocking-parallels`, `delete-unused-vars`, `simplify-stmt` | OK — `parallel` and `var1` handled |
| compile6 | pack/unpack copies, type inference | OK — standard integer types used |
| compile7 | `insert-block-labels` | OK — `do` already removed by compile2 |
| compile8 | `scan-stmt` (block generation) | OK — `sequence`, `parallel`, `local-if` handled |
| compile9 | `remove-empty-blocks` | OK — operates on labels/gotos |

The adapter's `do` nodes are removed before compile7 (which would error on
them).  The adapter's `(apply ...)` expressions are converted to
`call-intrinsic` by `inline-evals` before later passes that expect that
form.

**No issues found.**

---

## Summary

| File | Verdict | Notes |
|---|---|---|
| visit.scm | **COMPATIBLE** | All statement and expression types handled |
| analyze.scm | **COMPATIBLE** | `var1`/`decl1` format matches exactly |
| blocking.scm | **COMPATIBLE** | `do` removed before `insert-block-labels` |
| simplify.scm | **COMPATIBLE** | All types handled or pass through safely |
| codegen-m3.scm | **COMPATIBLE** | All types transformed to known types by earlier passes |
| inline.scm | **COMPATIBLE** | `(eval (apply ...))` and `(assign lhs (apply ...))` matched |
| selection.scm | **COMPATIBLE** | `local-if` is correct post-selection form; `else` symbol matches |
| passes.scm | **COMPATIBLE** | Pass ordering ensures all transformations happen in correct sequence |

**Overall verdict: The adapter output is fully compatible with the cspc
9-pass compilation pipeline.  No changes are required to either the adapter
or the shared cspc files.**

### Design Notes

1. The adapter correctly emits `var1`/`decl1` (post-desugar form) rather
   than `var`/`decl`, avoiding the desugaring step that visit.scm would
   error on (line 155).

2. The adapter correctly emits `local-if` rather than `if` for
   deterministic selection, short-circuiting the `simplify-if` pass.  This
   is safe because CHP-3's `sel` with non-blocking guards maps directly to
   cspc's `local-if`.

3. The adapter converts `loop` to `do` (not directly to `while`), allowing
   `remove-do` to apply its own transformation strategy.  This is the
   correct approach.

4. The `(apply (id choose) ...)` form for conditional expressions follows
   cspc's convention for user-defined function calls.  `inline-evals`
   correctly identifies `choose` as an intrinsic (not in `func-tbl`) and
   converts it to `(call-intrinsic choose ...)` for `remove-choose`.
