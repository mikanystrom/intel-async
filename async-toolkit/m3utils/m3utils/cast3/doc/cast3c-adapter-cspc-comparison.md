# cast3c Adapter Output vs cspc Test Files — Comparison

**Date:** April 15, 2026
**Author:** Agent B

## Overview

This document compares the S-expression format produced by `cast3c-adapter.scm`
(the CHP-3 → cspc adapter) with known-good cspc test files in
`csp/src/tests/*.scm`.  The purpose is to verify that the adapter's output is
structurally compatible with the format cspc's 9-pass pipeline expects.

**Key insight:** cspc test `.scm` files contain **pre-desugar** format.
After `loaddata!` calls `desugar-stmt`, the text is converted to
**post-desugar** format.  The adapter directly emits the post-desugar format,
bypassing the M3 AST round-trip.  Therefore the correct comparison is between
the **post-desugar cspc text** and the **adapter output**.

---

## Test 1: simple_p.scm — Receive-and-Print Loop

### cspc input (CHP)

```
*[ L?x; print(x) ]
```

### cspc test file (pre-desugar text body)

```scheme
(sequence
  (do (-1
    (sequence
      (recv (id L) (id x))
      (eval (apply (id print) (id x)))))))
```

### Equivalent CHP-3 source

```cast3
chp { *[ var x : nat[8]; L?x; print(x) ] }
```

### CHP-3 parser output (sexp)

```scheme
(loop
  (seq (var-decl "x" (nat-sugar-type (int-lit 8)))
       (recv (ident "L") (ident "x"))
       (print (ident "x"))))
```

### Adapter output (traced manually)

```scheme
(do (#t
  (sequence
    (var1 (decl1 (id x) (integer #f #f 8 ()) none))
    (recv (id L) (id x))
    (eval (apply (id print) (id x))))))
```

### Comparison

| Feature | cspc (pre-desugar) | cspc (post-desugar) | Adapter | Status |
|---|---|---|---|---|
| Loop construct | `(do (-1 ...))` | `(do (-1 ...))` | `(do (#t ...))` | **MISMATCH** (note 1) |
| Var declaration | — (x is a port) | — | `(var1 (decl1 ...))` | OK (note 2) |
| Recv statement | `(recv (id L) (id x))` | same | `(recv (id L) (id x))` | **MATCH** |
| Print call | `(eval (apply (id print) ...))` | same | `(eval (apply (id print) ...))` | **MATCH** |
| Identifiers | `(id L)` | same | `(id L)` | **MATCH** |

---

## Test 2: simple_p0.scm — Counter with Variable Declaration

### cspc input (CHP)

```
var x; *[ R!x; x++ ]
```

### cspc test file (pre-desugar text body)

```scheme
(sequence
  (var ((decl (id x) (integer #f #f () ()) none ())))
  (do (-1
    (sequence
      (send (id R) (id x))
      (increment (id x))))))
```

### Equivalent CHP-3 source

```cast3
chp {
  var x : nat[8] := 0;
  *[ R!x; x := x + 1 ]
}
```

### CHP-3 parser output (sexp)

```scheme
(seq
  (var-decl-init "x" (nat-sugar-type (int-lit 8)) (int-lit 0))
  (loop
    (seq (send (ident "R") (ident "x"))
         (assign (ident "x") (add (ident "x") (int-lit 1))))))
```

### Adapter output (traced manually)

```scheme
(sequence
  (sequence
    (var1 (decl1 (id x) (integer #f #f 8 ()) none))
    (assign (id x) 0))
  (do (#t
    (sequence
      (send (id R) (id x))
      (assign (id x) (+ (id x) 1))))))
```

### Comparison

| Feature | cspc (pre-desugar) | cspc (post-desugar) | Adapter | Status |
|---|---|---|---|---|
| Var declaration | `(var ((decl ...)))` | `(var1 (decl1 ...))` | `(var1 (decl1 ...))` | **MATCH** |
| Init value | embedded in `(decl ... ())` | separate `(assign ...)` | separate `(assign ...)` | **MATCH** |
| Loop guard | `-1` | `-1` | `#t` | **MISMATCH** (note 1) |
| Send | `(send (id R) (id x))` | same | `(send (id R) (id x))` | **MATCH** |
| Increment | `(increment (id x))` | `(assign (id x) (+ (id x) 1))` | `(assign (id x) (+ (id x) 1))` | **MATCH** |
| Number format | raw `1` or `10_1` | same | `1` | **MATCH** (note 3) |

---

## Test 3: first_y.scm — Probe-Guarded Selection

### cspc input (CHP)

```
*[ #L[0] -> print(L[0]?) [] #L[0] -> print(L[1]?) ]
```

### cspc test file (pre-desugar text body)

```scheme
(sequence
  (do
    ((probe (array-access (id L) 10_0))
     (sequence (eval (apply (id print) (recv-expression (array-access (id L) 10_0))))))
    ((probe (array-access (id L) 10_0))
     (sequence (eval (apply (id print) (recv-expression (array-access (id L) 10_1))))))))
```

### Equivalent CHP-3 source (approximate)

CHP-3 does not have `recv-expression` (channel peek as an expression).
The closest equivalent requires separate recv + print:

```cast3
chp {
  *[ #L[0] -> var x : nat[32]; L[0]?x; print(x)
  [] #L[0] -> var x : nat[32]; L[1]?x; print(x) ]
}
```

### CHP-3 parser output (sexp)

```scheme
(loop
  (sel
    (guard (probe (array-access (ident "L") (int-lit 0)))
      (seq (var-decl "x" (nat-sugar-type (int-lit 32)))
           (recv (array-access (ident "L") (int-lit 0)) (ident "x"))
           (print (ident "x"))))
    (guard (probe (array-access (ident "L") (int-lit 0)))
      (seq (var-decl "x" (nat-sugar-type (int-lit 32)))
           (recv (array-access (ident "L") (int-lit 1)) (ident "x"))
           (print (ident "x"))))))
```

### Adapter output (traced manually)

```scheme
(do
  ((probe (array-access (id L) 0))
   (sequence
     (var1 (decl1 (id x) (integer #f #f 32 ()) none))
     (recv (array-access (id L) 0) (id x))
     (eval (apply (id print) (id x)))))
  ((probe (array-access (id L) 0))
   (sequence
     (var1 (decl1 (id x) (integer #f #f 32 ()) none))
     (recv (array-access (id L) 1) (id x))
     (eval (apply (id print) (id x))))))
```

### Comparison

| Feature | cspc (pre-desugar) | Adapter | Status |
|---|---|---|---|
| Loop with guards | `(do (guard cmd) ...)` | `(do (guard cmd) ...)` | **MATCH** |
| Probe expression | `(probe (array-access ...))` | `(probe (array-access ...))` | **MATCH** |
| Array access | `(array-access (id L) 10_0)` | `(array-access (id L) 0)` | **MATCH** (note 3) |
| Channel read | `(recv-expression ...)` | `(recv ...)` + variable | **EXPECTED DIFF** (note 4) |
| Guard structure | `(guard cmd)` pair | `(guard cmd)` pair | **MATCH** |

---

## Test 4: select_p.scm — Nondeterministic Selection

### cspc input (CHP)

```
*[ [#L[0] -> L[0]?x : #L[1] -> L[1]?x]; print(x); R!x ]
```

### cspc test file (pre-desugar text body)

```scheme
(sequence
  (do (10_-1
    (sequence
      (nondet-if
        ((apply (id f) 10_0)
         (sequence (recv (array-access (id L) 10_0) (id x))))
        ((apply (id f) 10_1)
         (sequence (recv (array-access (id L) 10_1) (id x)))))
      (eval (apply (id print) (id x)))
      (send (id R) (id x))))))
```

### Notes on CHP-3 equivalent

CHP-3's `sel` maps to cspc's `if` (deterministic selection).  Cspc's
`nondet-if` represents nondeterministic choice, which CHP-3 does not
have as a separate construct — CHP-3's `sel` with blocking guards
(probe/recv) is inherently nondeterministic.  The adapter currently
emits `if` for both `sel` and `det-sel`.

The cspc test also uses function-call guards `(apply (id f) ...)`,
which is a cspc-specific pattern for probe wrapping.  The adapter
would produce `(probe ...)` guards directly.

### Comparison

| Feature | cspc (pre-desugar) | Adapter | Status |
|---|---|---|---|
| Outer loop | `(do (10_-1 ...))` | `(do (#t ...))` | **MISMATCH** (note 1) |
| Selection type | `nondet-if` | `if` | **EXPECTED DIFF** (note 5) |
| Function guards | `(apply (id f) ...)` | `(probe ...)` | **EXPECTED DIFF** (note 6) |
| Recv statement | `(recv ...)` | `(recv ...)` | **MATCH** |
| Send statement | `(send ...)` | `(send ...)` | **MATCH** |
| Print call | `(eval (apply (id print) ...))` | same | **MATCH** |

---

## Summary of Differences

### Note 1: Always-true loop guard — `-1` vs `#t`

cspc conventionally uses `-1` (integer, all-ones in two's complement)
as the "always true" value.  The adapter uses `#t` (Scheme boolean).
Both are truthy in Scheme.

**Impact:** `remove-do` (do.scm) extracts the guard, assigns it to a
boolean variable, and tests the boolean.  Both `-1` and `#t` evaluate
to true when used in conditionals.  The `fold-constants` pass treats
both as truthy.  No downstream pass performs `(eq? guard -1)` to
detect always-true loops — they test truthiness.

**Verdict: Functionally compatible.** No fix needed.

### Note 2: `var`/`decl` vs `var1`/`decl1`

cspc test files contain the pre-desugar form `(var ((decl (id x) type dir init)))`.
The `loaddata!` → `desugar-stmt` pipeline converts this to
`(var1 (decl1 (id x) type dir))` + optional init assign.
The adapter directly emits the post-desugar `var1`/`decl1` form.

**Verdict: Correct by design.** The adapter bypasses desugaring.

### Note 3: Number format — `10_N` vs `N`

cspc test files use radix-prefixed numbers (`10_32`, `16_FF`).
mscheme's reader converts these to the same Scheme integers as `32`,
`255`.  At runtime there is no difference.

**Verdict: Identical at runtime.** No fix needed.

### Note 4: `recv-expression` vs separate `recv`

cspc has `recv-expression` (channel peek as an inline expression)
and `peek`.  CHP-3 uses explicit `recv` statements.  The adapter
produces `(recv port var)` as a separate statement, not an inline
expression.  This is a language-level difference, not a format bug.

**Verdict: Expected semantic difference.** CHP-3 designs that need
inline channel reads would require explicit temporaries.

### Note 5: `nondet-if` vs `if`

cspc uses `nondet-if` for nondeterministic selection (hardware
arbitration).  The adapter emits `if` for CHP-3's `sel`.  In CHP-3,
whether a selection is deterministic or nondeterministic depends on
whether the guards can be simultaneously true — the parser does not
distinguish them.  The `simplify-if` pass in cspc converts `if`/
`nondet-if` to `local-if` or `waiting-if` based on guard sensitivity,
not on the original keyword.

**Verdict: Functionally compatible.** Both `if` and `nondet-if` go
through `make-selection-implementation`, which determines blocking
behavior from guard expressions rather than the selection keyword.

### Note 6: Function-call guards vs probe guards

cspc test files use `(apply (id f) arg)` as guard expressions, where
`f` is a probe-wrapping function.  The adapter emits `(probe ...)` or
`(id ...)` directly.  Both are valid guard expression forms that
cspc's pipeline handles.

**Verdict: Both valid.** Different source idioms, same pipeline behavior.

---

## Node-Type Coverage Matrix

Adapter-emitted node types vs cspc test file usage:

| Node type | Adapter emits? | cspc tests use? | Pipeline handles? |
|---|---|---|---|
| `sequence` | Yes | Yes | Yes |
| `parallel` | Yes | Yes | Yes |
| `do` | Yes | Yes | Yes |
| `if` | Yes | Yes | Yes |
| `nondet-if` | No (uses `if`) | Yes | Yes |
| `send` | Yes | Yes | Yes |
| `recv` | Yes | Yes | Yes |
| `assign` | Yes | Yes | Yes |
| `var1` / `decl1` | Yes | No (post-desugar) | Yes |
| `var` / `decl` | No (pre-desugar) | Yes | Yes → var1 |
| `eval` | Yes | Yes | Yes |
| `skip` | Yes | Yes | Yes |
| `probe` (expr) | Yes | Yes | Yes |
| `apply` (expr) | Yes | Yes | Yes |
| `call-intrinsic` (expr) | Yes (pack/unpack) | Yes | Yes |
| `array-access` (expr) | Yes | Yes | Yes |
| `member-access` (expr) | Yes | Yes | Yes |
| `bits` (expr) | Yes | Yes | Yes |
| `loop-expression` | Yes | Yes | Yes |
| `recv-expression` | No | Yes | Yes |
| `increment` / `decrement` | No (pre-desugar) | Yes | Yes → assign |
| `assign-operate` | No | Yes | Yes |

---

## Conclusion

The adapter output is **structurally compatible** with cspc's internal
format.  All differences fall into two categories:

1. **Pre-desugar vs post-desugar:** The adapter emits the post-desugar
   form directly (`var1`/`decl1`, explicit `assign` for increment).
   This is correct — cspc's `loaddata!` runs `desugar-stmt` to reach
   the same form.

2. **Language-level differences:** CHP-3 does not have `recv-expression`,
   `nondet-if`, or `assign-operate`.  These are cspc-specific constructs.
   The adapter correctly uses CHP-3 equivalents (`recv` + variable,
   `if`, explicit `assign`).

The one format-level difference (`#t` vs `-1` for always-true guards)
is functionally harmless — both values are truthy and `remove-do`
processes them identically.

**No adapter or cspc changes are required.**
