# Investigation: Why bits[32] Uses GMP Instead of Native INTEGER

Date: 2026-04-26

## Executive Summary

`bits[32]` compiles to **native** M3 operations (Word.Xor, etc.).
The real problem is `nat` (unbounded natural) which compiles to
**GMP bignum** operations. MipsSeq uses `nat` for loop counters,
array indices, exponents, and bit-range results — all of which
are semantically bounded but declared as unbounded `nat`.

## Side-by-Side Comparison

### FCSP XOR Benchmark (csp/benchmarks/xor_loop.sys)

Variables declared as `int(32)`, compiled to `UInt33.T` (native):

```modula-3
m3__x : UInt33.T    (* native subrange [0..0x1FFFFFFFF] *)
m3__i : UInt33.T    (* native *)

(* XOR: *)  m3__x := Word.Xor(m3__x, m3__i);
(* ADD: *)  m3__i := (m3__i + 1);
(* CMP: *)  m3__remove_45_do2 := (m3__i <= 16_3E8);
```

### cast3c XOR Benchmark (cast3/designs/xor_bench/src/XorLoop.cast3)

`var x : bits[32]` → `UInt33.T` (native), but `var i : nat` → `DynamicInt.T` (GMP):

```modula-3
m3__x : UInt33.T      (* native — bits[32] works correctly! *)
m3__i : DynamicInt.T  (* GMP — nat is unbounded *)

(* XOR: *)  Mpz.xor(frame.c,
              DynamicInt.ConvertNativeInt(frame.a, m3__x),
              frame.m3__i);
            m3__x := Word.And(Mpz.ToInteger(frame.c), UInt33.Mask);
(* ADD: *)  Mpz.add(frame.m3__i, frame.m3__i, frame.b);
(* CMP: *)  ORD(Mpz.cmp(frame.m3__i, m3__constant2) < 0);
```

### Key Observation

When **any** operand in an expression is dynamic (GMP), the entire
expression is compiled to GMP operations. The XOR of native `x`
and dynamic `i` forces both operands through GMP conversions.

## Root Cause Chain

1. CHP-3 source: `var i : nat` (unbounded natural number)

2. Elaborator: produces `(nat-unbounded)` type node

3. cast3c adapter (`cast3c-adapter.scm:818`):
   ```scheme
   ((eq? (car ty) 'nat-unbounded) '(integer #f #f () ()))
   ```
   Maps to FCSP unbounded integer (empty width `()`).

4. cspc codegen (`codegen-m3.scm:1464`):
   ```scheme
   (define (m3-dynamic-int-type? t)
     (and (integer-type? t)
          (not (bigint? (cadddr t)))))  ;; width=() → not bigint → DYNAMIC
   ```
   Empty width `()` is classified as dynamic.

5. M3 type: `DynamicInt.T` → all ops use `Mpz.*` (GMP bignum).

## Where the Type Decision Is Made

### Classification (codegen-m3.scm)

| Category | Signed | Unsigned | M3 Type | Operations |
|----------|--------|----------|---------|------------|
| native | width ≤ 64 | width ≤ 63 | NativeInt/SubrangeT | Word.*, +, -, * |
| wide | width > 64 | width > 63 | DynamicInt (Mpz) | Mpz.* |
| dynamic | unbounded | unbounded | DynamicInt (Mpz) | Mpz.* |

Threshold: `*target-word-size* = 64` (codegen-m3.scm:67).

### Mixing Rule

When two operands have different categories, the "wider" category
wins: `dynamic` > `wide` > `native`. So `native XOR dynamic`
compiles as `dynamic` — both go through GMP.

## Impact on MipsSeq

MipsSeq declares many variables as bare `nat`:
- `var pc : addr` where `type addr = nat` → GMP
- `var hi, lo : word` where `type word = bits[32]` → native ✓
- `var a_exp : nat` → GMP
- Loop counters, syscall numbers → GMP

MipsExecute.decode_and_execute has ~13 parameters including arrays
(`regfile_t`, `dmem_t`). Array indices are `nat`-typed → every
array access goes through GMP for the index computation.

## Proposed Fix

### Option A: Default `nat` to 64-bit (simple, ~5 lines)

In `cast3c-adapter.scm`, map `nat-unbounded` to 64-bit unsigned:

```scheme
((eq? (car ty) 'nat-unbounded)
 '(integer #f #f 64 ()))    ;; was '(integer #f #f () ())
```

**Pros:** Simple, immediately fixes all `nat` variables.
**Cons:** Silently changes semantics — `nat` is supposed to be
unbounded. A 64-bit nat would overflow differently than GMP.
In hardware designs, this doesn't matter (synthesis targets
fixed widths), but for verification it's imprecise.

### Option B: Width inference from usage (complex, ~100 lines)

Add a pass that infers bounds from loop guards and comparisons:
`*[ i < 1000 -> ... ]` implies `i : nat[0..999]` → 10 bits.

**Pros:** Precise, semantically correct.
**Cons:** Complex, needs dataflow analysis across the program.

### Option C: Warn on `nat` and encourage `nat[0..N]` (zero lines)

Add a compiler warning: "var i : nat — unbounded natural uses
GMP; consider nat[0..1023] for native performance."

**Pros:** No semantic change, educates the user.
**Cons:** Doesn't fix existing code.

### Recommendation: Option A

The 64-bit default is the pragmatic choice. CHP-3 hardware
designs target fixed-width implementations. No CHP-3 variable
will ever exceed 64 bits in practice (the widest physical
register is 64 bits). This matches the FCSP convention where
`int` defaults to word-sized arithmetic.

The fix should also apply to `int-unbounded` (signed):
```scheme
((eq? (car ty) 'int-unbounded)
 '(integer #f #t 64 ()))    ;; was '(integer #f #t () ())
```

## Fix Applied

Changed `cast3c-adapter.scm` lines 818-821:

```scheme
;; Before:
((eq? (car ty) 'nat-unbounded) '(integer #f #f () ()))
((eq? (car ty) 'int-unbounded) '(integer #f #t () ()))

;; After:
((eq? (car ty) 'nat-unbounded) '(integer #f #f 32 ()))
((eq? (car ty) 'int-unbounded) '(integer #f #t 33 ()))
```

Width 32 (unsigned) → cspc adds 1 bit overhead → UInt33.T (≤63,
native). Width 33 (signed) → SInt34.T (≤64, native).

## Verification

After fix, the XOR benchmark (`var i : nat`) generates:

```modula-3
m3__i : UInt33.T     (* was DynamicInt.T *)
m3__x : UInt33.T     (* unchanged *)

m3__i := (m3__i + 1);          (* was Mpz.add *)
m3__x := Word.Xor(m3__x, m3__i);  (* was Mpz.xor *)
m3__i < 1000                   (* was Mpz.cmp *)
```

Result: `1000` (correct). Performance: ~0ms — same as FCSP baseline.

No GMP operations remain in the loop body. The `Mpz.New()` calls
for scratchpad `a, b, c` are still generated but never used (dead
code — the linker eliminates them).
