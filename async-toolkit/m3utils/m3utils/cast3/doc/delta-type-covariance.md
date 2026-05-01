# LRM Delta: Array/Record Assignment Covariance

**Date:** 2026-05-01

## Rule

- **Copy assignment** (`:=`, `-` params): covariant. `array of nat[8]`
  is assignable to `array of bits[8]` and vice versa. Each element
  is assigned individually with the target's semantics (truncation
  for bits, range check for nat).

- **VAR parameters** (`+`, `+-`): invariant. Exact type match required.
  The callee aliases the caller's storage. Different types would
  allow the callee to violate the caller's type invariant.

## Applies to

- Arrays: `array of T` assignable to `array of U` if `T` and `U`
  have the same value set (e.g., `nat[8]` and `bits[8]`).
- Records: structural equivalence. Fields must be pairwise
  assignable (covariant for copy, invariant for VAR).

## Does NOT apply to

- Enums: always distinct. `color` is not assignable to `fruit`
  even if both have 3 values.
- Bool: distinct from integer. No coercion.
- Represents: distinct from base enum and from integers.
  Must use rep()/abstract()/decode().

## Examples

```
var a : array[0..3] of nat[8];
var b : array[0..3] of bits[8];
b := a;    (* OK: covariant copy, each element truncated *)
a := b;    (* OK: covariant copy, each element range-checked *)

procedure foo(+-x : array[0..3] of nat[8]);
foo(a);    (* OK: exact type match *)
foo(b);    (* ERROR: bits[8] != nat[8] for VAR param *)
```
