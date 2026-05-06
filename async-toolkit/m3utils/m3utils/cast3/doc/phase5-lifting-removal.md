# Phase 5: Lifting Pass Removal Investigation

**Date:** 2026-05-06
**Author:** Agent D

## What Was Deleted

**File:** `cast3/cast3c/src/cast3c-driver.scm`

**Deleted functions (296 lines, lines 626-936):**

| Function | Lines | Purpose |
|----------|-------|---------|
| `*cast3c-inline-counter*` | 1 | Global counter for unique suffix generation |
| `cast3c-extract-local-vars` | 12 | Find var1/decl1 names in a function body |
| `cast3c-make-inline-block` | 47 | Build the inlined body (decls + param assigns + body) |
| `cast3c-make-copybacks` | 18 | Generate copy-back for output (+/+-) parameters |
| `cast3c-inline-func-calls` | 96 | Main inlining dispatcher (4 modes) |
| `cast3c-has-func-call?` | 15 | Check if sexp contains a call to a known function |
| `cast3c-lift-func-calls` | 34 | Lift calls from expression to prelude statements |
| `cast3c-lift-func-calls-from-stmt` | 15 | Lift calls from statement sub-expressions |
| `cast3c-rename-in-sexp` | 28 | Rename identifiers in sexp tree (collision avoidance) |
| `cast3c-subst-in-sexp` | 16 | Substitute formal names with actual expressions |

**Also modified:** The call site at line 1913 was changed from
`(cast3c-inline-func-calls sexp)` to a no-op `(let ((sexp sexp))`.

## Does MiniMIPS Still Pass?

**No.** MiniMIPS fails immediately during cast3c compilation.

## The Error

```
ERROR: cast3c -c: ("visit-expr : unknown keyword " call-qualified " : "
  (call-qualified "MipsArith" "add_overflows" (id rs_val) (id rt_val)))
```

The error occurs in cspc's `visit-expr` (csp/src/visit.scm) when
the pipeline encounters a `call-qualified` node. This is a cspc
expression visitor crash — cspc has no handler for qualified
function calls.

**The failing code path:** MipsSeq.cast3 calls
`MipsArith.add_overflows(rs_val, rt_val)` in a guard expression.
Without the inlining pass, this reaches cspc as
`(call-qualified "MipsArith" "add_overflows" (id rs_val) (id rt_val))`,
and cspc's `visit-expr` does not recognize the `call-qualified` tag.

## Analysis

The inlining/lifting pass was doing **two distinct things:**

1. **Format translation:** Converting `(call-qualified "Mod" "name" args)`
   to inlined code that cspc can process. This is necessary because
   cspc has no concept of qualified calls — it only knows `(apply
   (id name) args)` for unqualified calls.

2. **Semantic lifting:** Hoisting function calls out of guard
   expressions into prelude assignments. This is the part that
   breaks while-loop semantics (#59) — it replaces `*[ f(x) -> S ]`
   with `*[ #t -> tmp := f(x); [ tmp -> S [] else -> skip ] ]`,
   turning a terminating while-loop into an infinite one.

**These are separate concerns.** The format translation (1) is
needed regardless. The semantic lifting (2) is the problematic
part.

## What cspc Would Need

For cspc to handle function calls in guard expressions directly
(without lifting), it needs:

1. **`call-qualified` support in visit.scm:** The expression
   visitor must handle `call-qualified` nodes by traversing the
   argument sub-expressions. This is a 5-line addition to
   `visit-expr` and `prepostvisit-expr`.

2. **`call-qualified` → `apply` dequalification:** Either in the
   lowering pass (cast3c-lower.scm) or as a pre-pass, convert
   `(call-qualified "Mod" "name" args)` to
   `(apply (id Mod_name) args)`. cspc already handles `(apply ...)`.

3. **Function calls in guard expressions:** cspc's codegen-m3.scm
   compiles guard expressions via `m3-compile-value`. This
   function can already handle `(apply ...)` for procedure calls
   (they compile to M3 PROCEDURE calls on the stack). The issue
   is only the unknown `call-qualified` tag.

## Recommendation

**Do not remove the entire inlining pass.** Instead, split it:

1. **Keep:** The dequalification `(call-qualified "Mod" "name" args)`
   → `(apply (id Mod_name) args)`. This is format translation
   that belongs in the lowering pass or adapter.

2. **Keep:** Statement-level call inlining (Mode 1 and Mode 4
   in the current code). cspc's procedure compilation expects
   calls to be either `(apply ...)` at expression level or
   `(eval (apply ...))` at statement level. The current inlining
   handles this correctly.

3. **Remove:** The guard-expression lifting (Mode 2). This is the
   part that breaks while-loop semantics. Once `call-qualified` is
   dequalified to `apply`, cspc can handle procedure calls in
   guards directly — they compile to M3 PROCEDURE calls.

4. **Add to cspc:** Handle `apply` in `m3-compile-value` for
   guard expression context. Verify that `codegen-m3.scm` line
   `m3-compile-value` handles `(apply ...)` nodes (it should
   already via the function-call compilation path).

The minimal fix is: add `call-qualified` handling to the
lowering pass (convert to `apply`), and remove only Mode 2
(guard lifting) from the inlining pass. The rest stays.
