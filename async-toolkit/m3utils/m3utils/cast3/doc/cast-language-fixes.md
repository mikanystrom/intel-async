# CAST/CSP Language Fixes for the New Front End

This document tracks language changes planned for the new
Modula-3/Scheme CAST front end.  Each entry describes a problem
with the current language, the proposed fix, and any
backward-compatibility considerations.

The new front end aims to stay compatible with existing Intel CAST
syntax (i.e., existing `.cast` files should parse without
modification), but it may extend the language where the existing
semantics are limiting.

---

## 1. Qualified attribute inheritance (`<+ ... as ...`)

**Problem.** The `<+` operator splices an attributes cell's
declarations flat into the inheriting cell's scope, with no
encapsulation.  If two attributes cells (or two parameterizations
of the same one) define the same name, they collide.  This makes
it impossible to write a cell that needs declarations from two
different specializations of the same attributes cell — for
example, a floating-point converter that needs `fp(10,5)` (half
precision) and `fp(23,8)` (single precision) simultaneously.

**Example of the problem:**
```
define fp(int mbits, int ebits) attributes {
  csp {
    int TOTBITS = mbits + ebits;
    structure fp_struct = ( int(mbits) mantissa; int(ebits) exponent; );
  }
}

define FP_CONVERT()(...) <+ fp(10, 5) <+ fp(23, 8)
{ csp { /* TOTBITS is defined twice — collision */ } }
```

**Fix.** Allow an optional `as` qualifier on `<+`:
```
define FP_CONVERT()(...) <+ fp(10, 5) as src <+ fp(23, 8) as dst
{
  csp {
    src.fp_struct x;
    dst.fp_struct y;
    L?x;
    y.mantissa = x.mantissa << (dst.MBITS - src.MBITS);
    y.exponent = x.exponent + (dst.BIAS - src.BIAS);
    R!y
  }
}
```

Qualified access uses `.` (dot) on the namespace prefix; the
existing `::` for struct field access is unchanged.

**Backward compatibility.** Bare `<+` (without `as`) retains the
current flat-splicing semantics.  Existing `.cast` files are
unaffected.

---

## 2. `sizeof` for packed types

**Problem.** There is no way to ask the language for the bit width
of a packed structure type.  Designers must compute widths manually
and keep them in sync with structure definitions.  This is
error-prone; `collatz.cast` has a typical example:

```
int STATUSW = 128 + 2 * W + (W + 1);
// must match: structure status = ( bool tok; sint(W) id; int(128) ops; ... );
```

If a field is added to or removed from `status`, `STATUSW` must be
updated by hand.

**Fix.** Add `sizeof(T)` as a built-in function in the expression
language (both CAST metaparameter expressions and CSP expressions).
For any packed type `T` (a type whose bit width can be determined
at elaboration time), `sizeof(T)` returns the total width in bits.

```
define WORKER(...)(bd(sizeof(status)) +STATUS) <+ common
{ ... }
```

The elaborator already computes packed widths for `pack`/`unpack`;
`sizeof` exposes that computation as an expression-level operator.

**Backward compatibility.** Pure addition; no existing syntax is
affected.  `sizeof` becomes a reserved word (check that no existing
identifier uses it — unlikely given the naming conventions in the
tree).

---

## Future items (not yet specified)

Items to consider as the front end develops:

- Channel-type inference from structure types (e.g., `bd(sizeof(T))`
  is so common that a shorthand might be warranted).
- Better error messages for metaparameter mismatches (the Java
  front end's diagnostics are opaque).
- Import paths and module resolution for the new front end (how
  does it find `.cast` files?).
- Interaction between qualified inheritance and refinement (`<:`).
- Whether `sizeof` should work on array types, and if so, what it
  returns (total bits, or per-element bits).
