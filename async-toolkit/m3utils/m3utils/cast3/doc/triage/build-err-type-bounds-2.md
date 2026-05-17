# Triage: Type-Bound Expression Build Errors (Batch 2)

Date: 2026-05-16

## Summary

17 tests investigated. Six root cause categories:

| Root Cause | Tests Affected | Category |
|-----------|---------------|----------|
| Topology: inline integer type not handled | 4 | cast3c-topology |
| Topology: signed int type not handled | 2 | cast3c-topology |
| Generic: parameter not resolved | 5 | Generic substitution |
| Import: constant not visible in type bounds | 3 | Import resolution |
| Elaboration-time procedure calls not evaluated | 0 | (batch 1 only) |
| Intrinsic (bitsize/number) not folded | 2 | Missing folding |
| bits[1] literal width | 1 | Topology edge case |

## Individual Test Results

### type-bound-expr-shift

**Source:** `type T = bits[1 << 3]` — shift in type bound.

**Error:** `ERROR: cast3c -topology: ("cast3c-topology: cannot extract process name from: (integer #f #f 8 ())")`

**Root cause:** Topology pass rejects inline integer type node.

---

### type-bound-expr-sub

**Source:** `type T = nat[0..256-1]` — subtraction in range bound.

**Error:** `ERROR: cast3c -topology: ("cast3c-topology: cannot extract process name from: (integer #f #f () (0 255))")`

**Root cause:** Same — topology rejects range type node.

---

### type-bound-generic-expr

**Source:** `GenDouble(N : nat)` with `bits[2*N]`, instantiated with N=8.

**Error:** `ERROR: cast3c -c: ("cast3c-compile-design!: no compilable process found")`

**Root cause:** Generic parameter not substituted.

---

### type-bound-generic-nat

**Source:** `GenWidth(N : nat)` with `bits[N]`, instantiated with N=8.

**Error:** `ERROR: cast3c -c: ("cast3c-compile-design!: no compilable process found")`

**Root cause:** Generic parameter not substituted.

---

### type-bound-generic-range

**Source:** `GenRange(N : nat)` with `nat[0..N-1]`, instantiated with N=256.

**Error:** `ERROR: cast3c -c: ("cast3c-compile-design!: no compilable process found")`

**Root cause:** Generic parameter not substituted.

---

### type-bound-generic-signed

**Source:** `GenSigned(W : nat)` with complex signed range, instantiated with W=8.

**Error:** `ERROR: cast3c -c: ("cast3c-compile-design!: no compilable process found")`

**Root cause:** Generic parameter not substituted.

---

### type-bound-nested-generic

**Source:** Nested generic instantiation `Outer(N)` using `Inner(W)`.

**Error:** `ERROR: cast3c -c: ("cast3c-compile-design!: no compilable process found")`

**Root cause:** Generic parameter not substituted.

---

### type-bound-import-const

**Source:** Imports `Defs.W` (=8), uses `bits[Defs.W]`.

**Error:** `ERROR: cast3c -c: ("cast3c-compile-design!: no compilable process found")`

**Root cause:** Imported constant not resolved in type bounds.

---

### type-bound-neg-lit

**Source:** `type T = int[-128..127]` — negative literal in range.

**Error:** `ERROR: cast3c -topology: ("cast3c-topology: cannot extract process name from: (integer #f #t () (-128 127))")`

**Root cause:** Signed integer type not handled by topology pass.

---

### type-bound-neg-zero

**Source:** `type T = int[-10..0]` — negative to zero range.

**Error:** `ERROR: cast3c -topology: ("cast3c-topology: cannot extract process name from: (integer #f #t () (-10 0))")`

**Root cause:** Same — signed integer type.

---

### type-bound-range-both

**Source:** `nat[BASE..BASE+SPAN]` with constants BASE=100, SPAN=50.

**Error:** `ERROR: cast3c -topology: ("cast3c-topology: cannot extract process name from: (integer #f #f () (100 150))")`

**Root cause:** Range type node not handled by topology.

---

### type-bound-width-1

**Source:** `type T = bits[1]` — minimum width.

**Error:** `ERROR: cast3c -topology: ("cast3c-topology: cannot extract process name from: (integer #f #f 1 ())")`

**Root cause:** Literal width `1` in type not matched by topology pattern.

---

### type-bound-enum-bitsize

**Source:** `bits[bitsize(byte)]` — intrinsic in type bound.

**Error:** `ERROR: Semantic error: 'T' is not exported by interface 'TypeBoundEnumBitsize'.`

**Root cause:** `bitsize()` intrinsic not folded during type elaboration, causing type
export to fail.

---

### type-bound-enum-number

**Source:** `nat[0..number(color)-1]` — intrinsic in range bound.

**Error:** `ERROR: Semantic error: 'T' is not exported by interface 'TypeBoundEnumNumber'.`

**Root cause:** `number()` intrinsic not folded during type elaboration.

---

### type-bound-chan-const

**Source:** Interface `const W = 16`, module uses `bits[W]`.

**Error:** `ERROR: Type error: cannot assign int to (integer #f #f (id W) ()) in module TypeBoundChanConst.`

**Root cause:** Interface constant not substituted in module body type bounds.

---

### type-bound-array-const-size

**Source:** `const DEPTH = 8; const LAST = DEPTH - 1`, uses `array [0..LAST]`.

**Error:** `ERROR: Semantic error: 'T' is not exported by interface 'TypeBoundArrayConstSize'.`

**Root cause:** Derived constant not folded when used in array bounds.

---

### type-bound-array-expr

**Source:** `const N = 4`, uses `array [0..N-1]`.

**Error:** `ERROR: cast3c -c: ("retrieve-defn : sym not found : " N)`

**Root cause:** Interface constant `N` not in scope during module compilation.

---

## Root Cause Classification

### 1. Topology pass limitation (7 tests)

`cast3c-topology` cannot extract process names from inline integer type nodes like
`(integer #f #f 8 ())`. It only handles named/aliased types.

### 2. Generic parameter substitution (5 tests)

Generic instantiation does not substitute parameters into type bound expressions.

### 3. Import/interface constant resolution (3 tests)

Constants defined in interfaces are not visible in module-body type bounds during
compilation.

### 4. Intrinsic functions in type bounds (2 tests)

`bitsize()` and `number()` are not evaluated during type elaboration.
