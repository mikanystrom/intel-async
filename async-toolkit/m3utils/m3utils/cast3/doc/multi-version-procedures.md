# Multi-Version Procedure Compilation

Investigation for issue #47: eliminating Mpz from hot-path ArithOps
procedures in MiniMIPS.

## The Problem

ArithOps(N) declares procedures with unbounded nat formals:

```
procedure sign_ext(-x : nat; -n : nat) : nat;
procedure signed_lt(-a : nat; -b : nat) : nat;
```

These compile to `DynamicInt.T` (Mpz) formals. MipsArith = ArithOps(32),
so N=32, MASK=0xFFFFFFFF, SIGN_BIT=0x80000000 are all known constants.
But the formals remain unbounded.

Current impact (from ARM64_DARWIN/m3__MipsSeq.m3):

| Procedure | Mpz calls | Word calls | Call sites |
|-----------|-----------|------------|------------|
| sign_ext | 17 | 0 | 7 |
| signed_lt | 10 | 0 | 3 |
| arith_shr | 12 | 0 | 3 |
| add_overflows | 7 | 0 | 3 |
| sub_overflows | 8 | 0 | 2 |
| **Total ArithOps** | **54** | **0** | **18** |
| exec_rtype | 42 | 79 | — |
| exec_itype | 10 | 27 | — |

The 54 Mpz calls in ArithOps are 100% pure Mpz — no Word operations
at all. These run on every MIPS instruction that uses signed
arithmetic, sign extension, or overflow detection.

## Approach Analysis

### 1. Multiple Versions by Width

Emit separate procedures for each width seen at call sites.

**Mechanism**: The compiler's propose-types! pass already knows what
widths actuals have. For each distinct actual-type tuple, emit a
specialized version:
```modula3
PROCEDURE sign_ext_32(bindings; x : UInt32.T; n : UInt5.T) : UInt32.T
PROCEDURE sign_ext_dyn(bindings; x : DynamicInt.T; n : DynamicInt.T) : DynamicInt.T
```

**Pros**: Maximum performance — each version uses the optimal type.
**Cons**: Code bloat (N versions per procedure). Complex dispatch.
Requires whole-program analysis to find all call sites.
**Complexity**: High. Needs new compiler pass + link-time resolution.

### 2. Caller-Directed Specialization

Same as (1) but the compiler emits only versions needed by actual
call sites in the same module.

**Pros**: No code bloat (only emit what's used). Optimal perf.
**Cons**: Still requires the compiler to track all call sites
and their types. Cross-module calls require interface changes.
**Complexity**: Medium-high.

### 3. M3 Generics

Emit the procedure as a generic M3 module parameterized on the
integer representation.

```modula3
GENERIC MODULE ArithOps(IntType);
  PROCEDURE sign_ext(x : IntType.T; n : IntType.T) : IntType.T = ...
END ArithOps.
```

Instantiate as `ArithOps(UInt32)`, `ArithOps(DynamicInt)`.

**Pros**: Clean M3 idiom. One source, multiple instantiations.
**Cons**: M3 generics use textual substitution — the procedure
body must compile correctly for both Word.T and DynamicInt.T.
Operations like `Word.And(x, mask)` vs `Mpz.and(r, x, mask)`
have completely different syntax. Cannot share a single body text.
**Complexity**: Very high. Effectively requires an abstraction
layer (IntType.Add, IntType.And, etc.) that dispatches based on
instantiation.

### 4. Fix the Source (Use bits[W] formals)

Change ArithOps to declare formals with the generic parameter:

```
procedure sign_ext(-x : bits[N]; -n : bits[N]) : bits[N];
```

Or for the special case where n is a shift amount:
```
procedure sign_ext(-x : bits[N]; -n : nat[6]) : bits[N];
```

**Pros**: Trivial change. The compiler ALREADY knows how to emit
Word operations for bounded types. ArithOps(32) would produce
`UInt32.T` formals and `Word.*` operations. Zero Mpz calls.
**Cons**: The procedure body uses MASK and SIGN_BIT which are
already `2^N - 1` and `2^(N-1)` — these fit in 32 bits when N=32.
The only concern: if N > 63, the bounded version would need Mpz.
But that's exactly when you WANT Mpz.
**Complexity**: Minimal. One-line change per formal.

### 5. CHP-3 Generics (Already Supported)

ArithOps IS ALREADY a generic interface with parameter N. The
issue is solely that formals use bare `nat` instead of `bits[N]`.

CHP-3 generics (cast3-manual.tex Chapter 19) support:
- Value parameters: `nat`, `int`, `bool`
- Bounded value parameters: `nat[1..64]`
- Interface parameters
- Derived interfaces: `MipsArith = ArithOps(32)`

The LRM explicitly allows `bits[N]` where N is a generic parameter.
Generic substitution resolves `bits[N]` to `bits[32]` at
elaboration time.

**Pros**: Already works. Uses existing language features.
Preserves genericity — ArithOps(64) would produce 64-bit versions.
**Cons**: None. This is the intended design.
**Complexity**: Zero new compiler work. One-line source fix.

## LRM Compatibility

CHP-3 generics explicitly support parameterized types in procedure
formals:

```
interface ArithOps(N : nat);
  procedure sign_ext(-x : bits[N]; -n : nat[6]) : bits[N];
end ArithOps.
```

This is valid CHP-3. When instantiated as ArithOps(32):
- `bits[N]` becomes `bits[32]`
- `nat[6]` stays `nat[6]` (shift amounts 0..63)
- The compiler emits `UInt32.T` for `bits[32]`
- All operations become `Word.*` (native)

## Recommended Approach

**Fix the source: use `bits[N]` formals in ArithOps.**

This is approach (4)/(5) combined. It requires no compiler changes,
uses existing generic parameter substitution, and produces optimal
native code.

The change to ArithOps.cast3:
```
procedure sign_ext(-x : bits[N]; -n : nat[6]) : bits[N];
procedure signed_lt(-a : bits[N]; -b : bits[N]) : nat[1];
procedure arith_shr(-x : bits[N]; -amt : nat[6]) : bits[N];
procedure add_overflows(-a : bits[N]; -b : bits[N]) : bool;
procedure sub_overflows(-a : bits[N]; -b : bits[N]) : bool;
```

With MipsArith = ArithOps(32), this produces:
- Formals: `UInt32.T` (native Word)
- Operations: `Word.And`, `Word.Shift`, etc.
- Zero Mpz calls
- Zero allocation overhead

## Performance Impact (Estimated)

Current MiniMIPS: 132.5 KIPS (from benchmark report).

With the ArithOps fix:
- Eliminates 54 Mpz calls (per-invocation, across 18 call sites)
- Each Mpz operation involves: function call + pointer dereference
  + GMP library call + possible allocation. Roughly 50-200ns each.
- Each Word operation: 1-3 native CPU instructions, ~1-5ns.
- Net saving per ArithOps call: ~10-50 Mpz ops * ~100ns = ~1-5 us
- At 132.5 KIPS (7.5 us/instruction), saving 1-5 us/instruction
  would yield roughly 2-4x improvement.
- **Estimated new performance: 250-500 KIPS.**

This is a rough estimate. The actual improvement depends on what
fraction of instructions invoke ArithOps procedures (sign_ext is
called for I-type instructions with signed immediates, which is
common).

## Why Not Dual-Version?

The dual-version approach (procedure-compilation.tex Section
"Future Work") proposed emitting bounded+unbounded versions. This is
unnecessary because:

1. The source already HAS generics — ArithOps(N) with N=32.
2. The formals just need to USE the parameter.
3. No call site ever passes unbounded values to ArithOps(32).
4. If someone instantiates ArithOps(256), the compiler would
   correctly use DynamicInt for that version.

The dual-version mechanism would be useful for procedures that
genuinely cannot know their argument widths at compile time. But
ArithOps always knows N — it's a generic parameter.

## Action Items

1. Change ArithOps.cast3: formals use `bits[N]` and `nat[6]`
2. Update MipsSeq.cast3 if any call sites need adjustment
3. Rebuild and verify: count10k should be significantly faster
4. Re-run IPS benchmark to measure improvement
5. Close issue #47 if the simple fix is sufficient
