# cspc Codegen Review for CHP-3 Features — April 19, 2026

Source files reviewed:
- `csp/src/visit.scm` (542 lines)
- `csp/src/codegen-m3.scm` (4381 lines)
- `csp/src/interval.scm` (473 lines)
- `csp/src/bigint.scm` (1074 lines)
- `csp/src/expr.scm` (144 lines)
- `csp/src/cspc.scm` (1693 lines)
- `cast3/cast3c/src/cast3c-driver.scm` (external process codegen)

## 1. Mode Gating Audit

**19 `(chp3-mode?)` calls total.  All properly gated.**

| File | Calls | Pattern |
|------|-------|---------|
| `codegen-m3.scm` | 15 | `(if (chp3-mode?) <chp3> <fcsp>)` throughout |
| `visit.scm` | 2 | Guard with error on FCSP path |
| `interval.scm` | 2 | Boolean literal range mapping |
| `cspc.scm` | 1 | `binary-op?` returns `(chp3-mode?)` for `floored-div`/`floored-mod` |

### Structural additions (no gating needed)

These add operator names to classification lists.  The operators
only appear in CHP-3 S-expressions (the parser/adapter never
produces them in FCSP mode), so no runtime gating is needed:

- `expr.scm` line 17: `floored-div floored-mod` added to `*int-ops*`
- `expr.scm` line 23: `string-conv` added to `*string-ops*`
- `codegen-m3.scm` line 1581: `floored-div floored-mod` in
  `m3-binary-infix-ops`
- `codegen-m3.scm` line 1627: comparison ops in `m3-binary-cmp-ops`
- `bigint.scm` lines 96-115: `bigfloored-div`, `bigfloored-mod`
  (constant folder finds these via `(symbol-append 'big op)`)
- `bigint.scm` lines 706-758: `range-floored-div`, `range-floored-mod`
  (interval analysis finds these via `(symbol-append 'range- op)`)
- `bigint.scm` lines 802-807: `range-<`, `range->`, etc.
  (comparison ranges, CHP-3 only)

**Verdict: CLEAN.  No ungated CHP-3 code that runs in FCSP mode.**

### One subtlety: comparison ops in `m3-compile-native-binop`

Line 1643: comparison operators (`< > <= >= == !=`) are handled
WITHOUT a `(chp3-mode?)` gate.  The code emits `ORD(a op b)`.
This is safe because these operators only appear as binary
expression nodes in CHP-3 mode (from b2i inlining by the cast3c
adapter).  In FCSP, comparisons appear in guard contexts only
(handled by `m3-compile-guard`, a separate code path).

However, if a future bug causes a comparison to appear in an FCSP
expression tree, the ORD() wrapper would produce `ORD(TRUE) = 1`
instead of the FCSP convention `true = -1`.  A defensive
`(chp3-mode?)` gate would catch this.

**Rating: safe but fragile.  Consider adding a defensive gate.**

## 2. Floored Division/Remainder

**Correctly implemented at all layers.**

### Constant folding (`bigint.scm` lines 96-115)

```scheme
(define (bigfloored-div a b)
  (if (zero? b) (error "floored-div: division by zero")
      (let* ((q (quotient a b)) (r (remainder a b)))
        (if (and (not (zero? r)) (negative? (* r b))) (- q 1) q))))
```

- Division by zero: checked runtime error (correct per manual §11.1)
- Floor adjustment: correct — adjusts when remainder and divisor
  have different signs (the `(negative? (* r b))` test)
- Verified against M3 SRC-RR-52 §6 table:
  - `bigfloored-div 7 2` → 3 ✓
  - `bigfloored-div -7 2` → -4 ✓
  - `bigfloored-div 7 -2` → -4 ✓
  - `bigfloored-div -7 -2` → 3 ✓
  - `bigfloored-mod 7 2` → 1 ✓
  - `bigfloored-mod -7 2` → 1 ✓ (not -1)
  - `bigfloored-mod 7 -2` → -1 ✓ (not 1)

### Native codegen (`codegen-m3.scm` line 1601-1602)

```scheme
((floored-div) "DIV")
((floored-mod) "MOD")
```

M3's native `DIV` and `MOD` are already floored (SRC-RR-52 §6),
so this mapping is correct.  No wrapper needed.

### Dynamic codegen (`codegen-m3.scm` line 1836-1837)

```scheme
((floored-div) "DynamicInt.FlooredQuotient")
((floored-mod) "DynamicInt.FlooredRemainder")
```

Calls the new DynamicInt procedures.  These are implemented in
`csp/cspsimlib/src/DynamicInt.m3` using Mpz floored division.

### Interval analysis (`bigint.scm` lines 706-758)

`range-floored-div` and `range-floored-mod` correctly handle:
- Non-negative operands: delegate to `range-/` (same as truncated)
- Mixed signs: split, recurse, take union
- `range-floored-mod` result sign follows divisor (correct):
  - `b > 0`: result in `[0, max(b)-1]`
  - `b < 0`: result in `[min(b)+1, 0]`

**No issues found.**

## 3. String Type Codegen

### Type mapping

- `codegen-m3.scm` line 39: `(string-type? type)` → `"TEXT"` (M3 type)
- `codegen-m3.scm` line 117: `(string-type? type)` → `"CspString"` (interface)
- `codegen-m3.scm` line 561: default value `""` (empty string)

### String concatenation

Line 2147-2152: `(+? x)` (string concatenation)
```scheme
(if (chp3-mode?) "Text.Cat( " "CspString.Cat( ")
```
CHP-3 uses M3's `Text.Cat`; FCSP uses `CspString.Cat`.  Correctly
gated.

### `string-conv` (integer-to-string)

Line 2157-2162: `(string-conv expr base)` — CHP-3 only.
```scheme
((and (pair? x) (eq? 'string-conv (car x)) (chp3-mode?))
 (let ((val-expr ...) (base ...))
   (if (= base 10) (sa "Fmt.Int(" val-expr ")")
       (sa "Fmt.Int(" val-expr ", " base ")"))))
```
**Issue:** Uses `Fmt.Int(expr, base)` for non-10 bases.  M3's
`Fmt.Int` only supports bases 2..16.  The manual says
`string(x, base)` supports bases 2..36 (§4.7, line 649).
For bases > 16, this would produce incorrect output or a runtime
error.  **Latent bug for bases > 16.**

### Interval analysis for strings

Line 401: `(string-type? declared-type) → *range-complete*`.
Returns the complete range (unbounded), which is correct — string
type has no numeric range and should not constrain interval analysis.

**Mostly correct.  One base-range issue with `string-conv`.**

## 4. Shared Variables

Shared variables (CHP-3's `shared` keyword, FCSP's `node` ports)
are handled by the existing cspc infrastructure:

- `codegen-m3.scm` line 859: `(node-port? pdef)` identifies node
  (shared) ports
- `codegen-m3.scm` lines 600-634: `m3-frame-variables` and
  `get-shared-variables` compute cross-block shared variables
- `codegen-m3.scm` lines 636-711: `m3-write-shared-locals` emits
  frame fields for shared variables

The cast3c adapter maps CHP-3 `shared` declarations to cspc's
existing `node` port type.  No new codegen was needed in cspc.

**Verdict: correct via existing infrastructure.  The `shared` →
`node` mapping is in the cast3c adapter, not in cspc.**

## 5. Interval Analysis for New Types

### Boolean range

Lines 62, 400: `(boolean-type?)` → point range.
```scheme
(make-point-range (if (chp3-mode?) *big1* (- *big1*)))
```
CHP-3: true = 1.  FCSP: true = -1.  Correctly gated.

### String range

Line 401: `(string-type?)` → `*range-complete*`.
Strings have no numeric range.  Correct.

### Comparison operator ranges

`bigint.scm` lines 802-807:
```scheme
(define (range-<  a b) *range-bit*)
(define (range->  a b) *range-bit*)
...
```
All comparison ranges return `*range-bit*` (0 or 1).  This is
correct for CHP-3 where comparisons in value context produce 0/1.
These functions are only reached when comparison ops appear as
binary expressions (CHP-3 only).

### Floored division ranges

Correctly implemented (see §2 above).

**No issues found.**

## 6. FCSP-Breaking Code Paths

**None found.**

Every CHP-3 behavioral change is either:
1. Gated by `(chp3-mode?)` with the FCSP path preserved
2. A structural addition to operator lists (operators never appear
   in FCSP S-expressions)
3. A function definition only reachable from CHP-3 code paths

The 13/13 regression baseline (all SHA checksums match) empirically
confirms no FCSP regression.

**One theoretical concern:** the `m3-binary-cmp-ops` handler (line
1643) runs for both modes but is only reached in CHP-3 mode due to
input constraints.  If FCSP input ever contained a comparison in
expression position, the ORD() codegen would be wrong for FCSP
(which uses true = -1, not ORD(TRUE) = 1).

## 7. External Process Codegen

**Implemented in cast3c-driver.scm, not in cspc.**

The external process codegen is at `cast3c/src/cast3c-driver.scm`
lines 1197-1300.  It is CHP-3-only (gated at line 235:
`(and (eq? (car node) 'external-process) (chp3-mode?))`).

### What it generates

For `reveal T = external process = scheme "entry-name"`:

1. An M3 interface declaring `TYPE T <: CspProcess.T` and
   `PROCEDURE New() : T`
2. An M3 module that:
   - Imports `CspProcess`, `CspChannel`, `CspSend`, `CspRecv`
   - For Scheme bindings: imports `SchemeEnvironment`, etc.
   - Reveals T as a process object
   - Implements New() to create the process instance

### Issues found

1. **Imports non-existent interfaces.**  The generated module
   imports `CspSend`, `CspRecv` — these don't exist in cspsimlib.
   Channel operations use the generic `Channel(Type)` procedures,
   not `CspSend`/`CspRecv`.  **Build error if exercised.**

2. **`CspProcess.T` is not the right supertype.**  The external
   process extends `CspProcess.T`, but the actual cspc process
   type hierarchy uses `CspCompiledProcess.Frame`.  The cast3
   `CastProcess` runtime uses its own integration path.
   **Architectural mismatch.**

3. **Not tested end-to-end.**  There is no test that compiles
   and runs an external process through the cast3c pipeline.
   The CastProcess.m3 runtime (from a previous task) provides
   the blocking send/recv facade, but the cast3c driver's
   codegen targets a different M3 API.

**Verdict: external process codegen is a STUB.  It generates M3
code that would not compile due to missing interfaces.  The runtime
(CastProcess.m3) works for manually wired test harnesses but is
not connected to the cast3c codegen pipeline.**

## Summary

| Check | Status | Issues |
|-------|--------|--------|
| 1. Mode gating | **CLEAN** | 19 calls, all correct |
| 2. Floored div/mod | **CORRECT** | All 4 layers verified |
| 3. String codegen | Mostly correct | `string-conv` base > 16 bug |
| 4. Shared variables | **CORRECT** | Via existing node infrastructure |
| 5. Interval analysis | **CORRECT** | Boolean, string, comparison, floored |
| 6. FCSP safety | **CLEAN** | No FCSP-breaking paths |
| 7. External process | **STUB** | Generates non-compiling M3; not connected to runtime |

### Bugs found

1. **`DynamicInt.IsNat` does not exist** (codegen-m3.scm line 2872).
   CHP-3 print codegen for dynamic integers emits
   `Fmt.Int(DynamicInt.IsNat(x))` but `DynamicInt.IsNat` is not
   exported by the DynamicInt interface.  This would cause an M3
   compilation error for any design that prints a wide (> 63-bit)
   integer in CHP-3 mode.  The MIPS tests use 32-bit integers
   (native, not dynamic) so this path is not exercised.
   **Fix: use `Mpz.ToInteger(x)` or add `IsNat` to DynamicInt.**

2. **`string-conv` base range** (codegen-m3.scm line 2160).
   Uses `Fmt.Int(expr, base)` which supports bases 2..16.
   The manual allows bases 2..36.  Bases 17..36 would fail at
   runtime.

3. **External process stub** (cast3c-driver.scm lines 1215-1300).
   Generated M3 imports `CspSend`, `CspRecv` which don't exist.
   Not currently exercised by any test.
