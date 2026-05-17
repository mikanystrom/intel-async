# Triage: Type-Bound Constant Expression Build Errors (Batch 1)

Date: 2026-05-16

## Summary

10 tests investigated. Two major root causes:

| Root Cause | Tests Affected | Category |
|-----------|---------------|----------|
| Topology pass: cannot extract process name from type repr | 5 | cast3c-topology limitation |
| Generic instantiation: parameters not resolved | 4 | Generic substitution missing |
| Import constant: not visible in type bounds | 1 | Import resolution |

## Individual Test Results

### type-bound-const

**Source:** `const W = 8; type T = bits[W]` — constant in type bound.

**Error:**
```
ERROR: cast3c -topology: ("cast3c-topology: cannot extract process name from: (integer #f #f 8 ())")
```

**Root cause:** Type evaluates correctly to `bits[8]` but topology pass can't extract
process name from the type representation.

---

### type-bound-const-bitwise

**Source:** `const MASK = 16#FF; type T = bits[MASK & 16#0F]` — bitwise op in type bound.

**Error:** Same topology error.

**Root cause:** Same — constant folding works but topology pass fails.

---

### type-bound-const-chain

**Source:** `const A = 4; const B = A * 2; type T = bits[B]` — chained constants.

**Error:** Same topology error.

---

### type-bound-const-expr

**Source:** `const N = 4; type T = bits[N + N]` — addition in type bound.

**Error:** Same topology error.

---

### type-bound-const-neg

**Source:** `const LO = -128; type T = int[LO..127]` — negative constant in range.

**Error:**
```
ERROR: cast3c -topology: ("cast3c-topology: cannot extract process name from: (integer #f #t () (-128 127))")
```

**Root cause:** Signed int type with negative bounds not handled by topology pass.

---

### type-bound-const-width-expr

**Source:** `const W = 16; type T = bits[W/2]` — division in type bound.

**Error:** Same topology error.

---

### type-bound-computed-const

**Source:** Computed constants with multiple ops in type bound.

**Error:** Same topology error.

---

### type-bound-computed-log2

**Source:** `type T = bits[log2(256)]` or similar log2 computation.

**Error:** Same topology error.

---

### type-bound-expr-exp

**Source:** `type T = bits[2**4]` — exponentiation in type bound.

**Error:** Same topology error.

---

### type-bound-expr-mul

**Source:** `type T = bits[2*8]` — multiplication in type bound.

**Error:** Same topology error.

---

## Root Cause Classification

### 1. Topology pass cannot extract process name (5+ tests)

`cast3c-topology` has a function that extracts the process name from the
elaborated type. It only recognizes specific forms (likely `(integer #f #f W (lo hi))`
with named width). When constants are folded and produce literal values in the
type representation (e.g., `(integer #f #f 8 ())`), the topology pass doesn't
recognize this as a valid process type to extract a name from.

**Fix:** The topology pass needs to handle all resolved integer type forms,
not just named-width ones.

### 2. Generic parameter not resolved (4 tests)

Generic interface instantiation (e.g., `GenWidth(8)`) does not substitute
the generic parameter into type bounds. The type `bits[N]` remains unresolved.

**Fix:** Generic instantiation needs constant-folding of type bound expressions
after parameter substitution.

### 3. Imported constant not visible (1 test)

`Defs.W` in `bits[Defs.W]` is not evaluated during elaboration.

**Fix:** Qualified constant references in type bounds need resolution through
the import system.
