# Procedure/Task/Intrinsic Call Test Suite — Baseline

**Date:** May 6, 2026
**Commit:** `a7f28f00a` (origin/csp-decomposition)
**Pipeline:** cast3c → M3 → cm3 (compiled path, `MSCHEME_INTERPRETED=1`)

## Summary

| Result      | Count | Tests |
|-------------|-------|-------|
| PASS        |     9 | proc-assign, proc-expr, proc-sel-guard, proc-nested-call, proc-qualified, proc-output-param, proc-calls-proc, proc-void-stmt, intrinsic-print |
| BUILD-FAIL  |     8 | proc-while-guard, proc-recursive, proc-inout-param, task-stmt, task-calls-proc, err-proc-send, err-proc-recv, err-proc-parallel |

**9 of 17 tests pass today.**

## Passing Tests (9)

| Test | What it exercises |
|------|-------------------|
| proc-assign | Procedure call in assignment RHS: `x := f(a)` |
| proc-expr | Procedure calls in expression: `x := f(a) + g(b)` |
| proc-sel-guard | Procedure call in selection guard: `[ f(x) -> S ]` |
| proc-nested-call | Nested calls: `f(g(x))`, `f(f(x))` |
| proc-qualified | Qualified call: `MathLib.abs_val(x)` |
| proc-output-param | Output parameters: `divmod(a, b, +q, +r)` |
| proc-calls-proc | Procedure calling another procedure: `add3` calls `add1` |
| proc-void-stmt | Void procedure as statement: `swap(x, y)` |
| intrinsic-print | `print()` with integers, variables, expressions, strings |

## Failing Tests (8)

### proc-while-guard — BUILD-FAIL (cspc visit-stmt)

Procedure call in while-loop guard: `*[ remaining(x, 5) > 0 -> S ]`

```
ERROR: visit-stmt : unknown statement (guard (> (apply (id remaining) (id x) 5) 0)
  (sequence (eval (apply (id print) (id x))) (assign (id x) (+ (id x) 1))))
```

**Cause:** cspc's `visit-stmt` does not handle `(guard ...)` nodes
with procedure calls in the guard expression. The lifting pass
(cast3c-inline-func-calls) was supposed to handle this but was
removed. The planned `proc-call` tag from the procedure table
separation design (procedure-compilation.tex) would fix this by
emitting procedure calls as `(proc-call ...)` which codegen
renders as native M3 function calls in guard expressions.

### proc-recursive — BUILD-FAIL (M3 codegen)

Recursive procedure call: `factorial(n - 1)` inside `factorial`.

```
m3__ProcRecursive.m3 line 100: attempting to call a non-procedure
```

**Cause:** The generated M3 code emits
`m3__factorial(bindings, arg)` but `m3__factorial` is declared
as a local `INTEGER` variable (the return-value slot), not a
`PROCEDURE`. The codegen does not handle the case where a
procedure calls itself — the name resolves to the return-value
variable instead of the procedure.

### proc-inout-param — PARSE-FAIL

In-out parameter: `procedure clamp_max(+-val : nat[8]; ...)`

```
ProcInoutParam.cast3:3:25: syntax error near 'val'
```

**Cause:** The parser does not accept `+-` as a parameter
direction prefix. The `+-` token may not be in the lexer, or
the grammar rule for parameter directions does not include the
in-out case.

### task-stmt — PARSE-FAIL

Task with port parameter and local variable declaration.

```
TaskStmt.cast3:10:9: syntax error near 'var'
```

**Cause:** The parser does not accept `var` declarations inside
task bodies (or does not accept the task syntax at all in this
position). Task definitions in CHP blocks may be unimplemented
in the parser.

### task-calls-proc — PARSE-FAIL

Task calling a module-level procedure.

Same underlying issue as task-stmt: the parser does not accept
task definitions in CHP bodies.

### err-proc-send — PARSE-FAIL (expected)

Error test: procedure body contains send.

```
ErrProcSend.cast3:12:10: syntax error near ';'
```

**Note:** This test is XFAIL — it expects rejection. The parser
rejects the file because it cannot parse a procedure with port
parameters (same root cause as proc-inout-param). The rejection
happens for the wrong reason: the parser rejects the syntax
rather than the elaborator rejecting the semantics. Once the
parser accepts port-typed procedure parameters, the elaborator
should reject this as a semantic error.

### err-proc-recv — PARSE-FAIL (expected)

Error test: procedure body contains recv. Same root cause as
err-proc-send.

### err-proc-parallel — PARSE-FAIL (expected)

Error test: procedure body contains parallel composition. Same
root cause — the parser rejects the `+-` parameter syntax before
reaching the parallel composition.

## Root Causes

1. **Procedure calls in while-loop guards** — cspc does not
   handle `(guard ...)` with procedure calls. Blocked on the
   proc-tbl separation (#59).

2. **Recursive procedure calls** — codegen confuses the
   return-value variable with the procedure name. M3 codegen bug.

3. **`+-` (in-out) parameter direction** — parser does not
   accept the `+-` token as a direction prefix.

4. **Task definitions in CHP** — parser does not accept `task`
   declarations inside `chp { }` blocks.

5. **Port-typed parameters on procedures** — parser does not
   accept port types in procedure parameter lists. (Procedures
   should reject these semantically, not syntactically.)
