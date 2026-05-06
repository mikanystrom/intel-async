# Investigation: Recursive Procedure Naming Collision (#69)

**Date:** May 6, 2026

## 1. The Bug

When a CHP-3 procedure calls itself recursively, the generated M3
code fails to compile because the procedure name resolves to a local
variable instead of the PROCEDURE declaration.

**Source:**
```
procedure factorial(-n : nat[16]) : nat[16] =
begin
  [ n = 0 -> factorial := 1
  [] n > 0 -> factorial := n * factorial(n - 1)
  ]
end factorial;
```

**Generated M3:**
```
PROCEDURE m3__factorial(READONLY bindings : CastChpBindings.T;
                        m3__n : UInt17.T) : UInt16.T =
  VAR
    m3__factorial : UInt16.T;         (* return-value VAR *)
    ...
  BEGIN
    IF m3__n = 0 THEN
      m3__factorial := 1;             (* assign return value — OK *)
    ELSIF m3__n > 0 THEN
      m3__run_pass_temp0 :=
        m3__factorial(bindings, ...);  (* recursive call — ERROR *)
      m3__factorial := n * m3__run_pass_temp0;
    END;
    RETURN m3__factorial;
  END m3__factorial;
```

**M3 compiler error:**
```
m3__ProcRecursive.m3, line 100: attempting to call a non-procedure
```

The local `VAR m3__factorial` shadows the `PROCEDURE m3__factorial`
in the body scope. The recursive call resolves to the VAR (an
INTEGER), not the PROCEDURE.

## 2. Where the Collision Happens

### Return-value variable: codegen-m3.scm:4502-4516

```scheme
(ret-sym (if (string? proc-name)
             (string->symbol proc-name) proc-name))
```

The return-value symbol is the procedure name itself. When emitting
VAR declarations, the return variable gets the same mangled name
(`m3__factorial`) as the procedure.

### Procedure name: codegen-m3.scm:4330-4341

```scheme
(m3-name (m3-ident (if (string? proc-name)
                       (string->symbol proc-name)
                       proc-name)))
...
(w "PROCEDURE " m3-name "(")
```

Both use `m3-ident` on the same input, producing the same M3
identifier.

### RETURN statement: codegen-m3.scm:4564-4567

```scheme
(let ((result-id (m3-ident (if (string? proc-name)
                               (string->symbol proc-name)
                               proc-name))))
  (w "    RETURN " result-id ";" dnl))
```

Again, same name — `RETURN m3__factorial;`.

### The design doc already specifies the fix

procedure-compilation.tex lines 596-608 show the intended pattern:

```
PROCEDURE abs(x : DynamicInt.T) : DynamicInt.T =
  VAR abs_result : DynamicInt.T;    (* <-- _result suffix *)
  BEGIN
    ...
    RETURN abs_result
  END abs;
```

> "The return variable is named to avoid collision with the
> procedure name (which is not a variable in M3)."

The `_result` suffix convention is established in the design doc
but NOT implemented in the codegen.

## 3. Nested Declarations

For nested procedures:
```
procedure outer(...) : nat =
  procedure inner(...) : nat =
  begin
    inner := inner(x)      (* recursive inner *)
  end inner;
begin
  outer := inner(y)
end outer;
```

Both `inner` and `outer` would have the same problem: their
return-value VARs (`m3__inner`, `m3__outer`) shadow the PROCEDURE
names within their own bodies. `inner` calling itself recursively
would fail identically. `outer` calling `inner` would work because
`inner` is a different name from `outer`'s return VAR.

Mutual recursion (`a` calls `b`, `b` calls `a`) also fails:
`a`'s return VAR `m3__a` doesn't shadow `b`, so `a` calling `b`
works. But if `b` calls `a`, `b`'s body has no shadowing issue
for `a` either — mutual recursion is actually fine. Only
self-recursion is broken.

## 4. Solution Analysis

### Solution (b): Rename the return-value variable — RECOMMENDED

**Approach:** The return-value VAR gets a mangled name like
`m3__factorial_result` (or `m3___retval_factorial`). Assignments
to the procedure's name in the CHP source are redirected to this
mangled name during codegen. The `RETURN` statement uses the
mangled name.

**Generated M3 (after fix):**
```
PROCEDURE m3__factorial(READONLY bindings : CastChpBindings.T;
                        m3__n : UInt17.T) : UInt16.T =
  VAR
    m3__factorial_result : UInt16.T;  (* renamed return VAR *)
    ...
  BEGIN
    IF m3__n = 0 THEN
      m3__factorial_result := 1;
    ELSIF m3__n > 0 THEN
      m3__run_pass_temp0 :=
        m3__factorial(bindings, ...);  (* resolves to PROCEDURE *)
      m3__factorial_result := n * m3__run_pass_temp0;
    END;
    RETURN m3__factorial_result;
  END m3__factorial;
```

**Assessment:**

| Criterion | Result |
|-----------|--------|
| Simple recursion | Works — VAR no longer shadows PROCEDURE |
| Mutual recursion | Works — no self-shadowing to begin with |
| Nested procedures | Works — each procedure's `_result` VAR is unique |
| FCSP functions | No impact — FCSP functions are inlined, never compiled to M3 PROCEDURES |
| Files changed | 1 file: `codegen-m3.scm` (3 sites: VAR declaration, body assignment matching, RETURN) |
| Precedent | YES — `procedure-compilation.tex` already specifies `_result` suffix |

**Implementation (3 changes in codegen-m3.scm):**

1. **Line 4502-4503:** Change `ret-sym` to use a `_result` suffix:
   ```scheme
   (ret-sym (symbol-append
              (if (string? proc-name)
                  (string->symbol proc-name) proc-name)
              '_result))
   ```

2. **Line 4512:** Update the match that detects the return
   variable in the VAR section to use the new `ret-sym`.

3. **Line 4564-4567:** Change the RETURN statement to use
   `ret-sym` instead of `proc-name`:
   ```scheme
   (w "    RETURN " (m3-ident ret-sym) ";" dnl)
   ```

4. **Assignment redirection:** In `m3-compile-write-stmt`
   (or wherever `(assign (id factorial) expr)` is compiled),
   detect that the LHS is the procedure name and emit
   `m3__factorial_result := expr` instead of
   `m3__factorial := expr`. This is the part that needs care —
   the cspc pipeline passes the return-value assignment through
   as a normal `(assign ...)` node with the procedure name as
   the LHS. The codegen must recognize this and redirect.

### Solution (a): Emit RETURN instead of assignment — NOT recommended

Replace `factorial := expr` with `RETURN expr` and eliminate the
return-value VAR entirely.

**Problem:** CHP-3 allows setting the return value in the middle
of the body and continuing:
```
procedure clamp(-x : nat[8]; -lo : nat[8]; -hi : nat[8]) : nat[8] =
begin
  clamp := x;
  [ x < lo -> clamp := lo
  [] x > hi -> clamp := hi
  [] else -> skip
  ]
end clamp;
```

This sets `clamp := x` first, then conditionally overwrites.
Converting the first assignment to `RETURN x` would exit the
procedure immediately. M3 does not have "set return value
without returning" semantics.

**Assessment:** Breaks legitimate CHP-3 patterns. Not viable.

### Solution (c): Rename the M3 PROCEDURE — NOT recommended

Give the procedure a mangled name (`_proc_factorial`) and keep
the VAR as `m3__factorial`.

**Problem:** Every call site in the generated M3 must use the
mangled procedure name. The `(proc-call factorial ...)` nodes
from cspc use the original name. The codegen would need a
mapping from logical names to mangled procedure names. This
is more invasive than renaming the VAR, and it means the M3
output doesn't match the CHP-3 source — harder to debug.

**Assessment:** Works but unnecessarily complex.

### Solution (d): M3 scoping trick — NOT recommended

Put the return-value VAR in a nested `BEGIN...END` block so the
PROCEDURE name is visible from the outer scope for recursive
calls.

```
PROCEDURE m3__factorial(...) : UInt16.T =
  BEGIN
    VAR m3__factorial : UInt16.T;  (* inner scope *)
    BEGIN
      ...
      (* Can we call the outer PROCEDURE from here? *)
    END;
    RETURN m3__factorial  (* wait, this is the inner VAR *)
  END m3__factorial;
```

**Problem:** M3 does not allow `VAR` declarations inside
`BEGIN...END` blocks at arbitrary positions — they must be in
the declaration section of a block. More importantly, from inside
the inner block, the VAR still shadows the PROCEDURE name. The
nesting doesn't help because M3's scope rules mean the innermost
declaration wins.

**Assessment:** Does not work in M3.

### Solution (e): Add RETURN to CHP-3 — NOT recommended

Add a `return expr` statement to CHP-3 that compiles to M3
`RETURN`.

**Problem:** This diverges from FCSP's convention. FCSP has no
return statement — the function name IS the return mechanism.
Every existing procedure in the codebase would need updating.
It changes the language semantics for a codegen problem.

**Assessment:** Enormous cost for a problem that has a simple
codegen fix (solution b).

## 5. Recommendation

**Implement solution (b): rename the return-value variable with
a `_result` suffix.** This is:

- Already specified in `procedure-compilation.tex`
- Localized to `codegen-m3.scm` (3-4 changes)
- Compatible with all recursion patterns
- No impact on FCSP compilation
- No language changes
- Debuggable (the `_result` suffix is clear in generated M3)

The implementation should also add the proc-recursive test from
`cast3/tests/procs/` to the regression suite to prevent this
from recurring.
