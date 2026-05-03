# count10k Performance Report

Date: May 2, 2026

## 1. Summary

The CHP-3 MiniMIPS simulator runs count10k approximately 100x slower
than the FCSP version. The root cause is that the CHP-3 code
generation pipeline does not run range analysis on temporary
expressions, causing all intermediate results to be classified as
unbounded integers and compiled to GMP arbitrary-precision arithmetic
(Mpz) instead of native machine-word operations (Word).

## 2. FCSP Profile: Generated M3 Code Analysis

FCSP source: `csp/mips/*.csp` (7 pipeline stages)
Generated M3: `csp/mips/build/src/m3__MiniMIPS_46_*.m3`

### FCSP Generated Code Metrics (all 7 modules combined)

| Metric | Count |
|--------|-------|
| Total lines of M3 | 9,827 |
| Mpz.* calls | 127 |
| Word.* calls | 135 |
| Mpz:Word ratio | 0.94:1 |

### FCSP Execute Module (hottest path)

| Metric | Count |
|--------|-------|
| Lines | 4,849 |
| Mpz.* calls | 90 |
| Word.* calls | 72 |
| Mpz.New() allocations | 12 |

Mpz is used only for 64-bit multiply products (`MULT`/`MULTU`).
All 32-bit ALU operations use native M3 arithmetic or `Word.*`.

### FCSP Dispatch Mechanism

FCSP uses direct equality comparisons for opcode dispatch:

    frame.m3__opcode := Word.And(Word.Shift(frame.m3__instr, -26), 63);
    m3__implement_45_local_45_if293 := ( frame.m3__opcode = 0 );
    m3__implement_45_local_45_if294 := ( frame.m3__opcode = 1 );
    ...

Simple native integer comparisons. No GMP involved.

### FCSP ADDU Instruction (representative)

    m3__run_45_pass_45_temp193 :=
      ( frame.m3__rs_95_val + frame.m3__rt_95_val );
    frame.m3__result :=
      Word.And(Word.And(m3__run_45_pass_45_temp193, 4294967295),
               UInt33.Mask);

Two native operations total. Temporary type: `UInt34.T` (34 bits,
native).

## 3. CHP-3 Profile: Generated M3 Code Analysis

CHP-3 source: `cast3/designs/minimips/src/*.cast3`
Generated M3: `cast3/designs/minimips/ARM64_DARWIN/m3__MipsSeq.m3`

### CHP-3 Generated Code Metrics

| Metric | Count |
|--------|-------|
| Total lines of M3 | 6,685 |
| Mpz.* calls | 679 |
| Word.* calls | 201 |
| Mpz:Word ratio | 3.4:1 |
| Mpz.New() allocations | 169 |
| DynamicInt references | 220 |

### CHP-3 ADDU Instruction (same operation as FCSP above)

    Mpz.set_si(a, m3__rs_95_val);
    Mpz.set_si(b, m3__rt_95_val);
    Mpz.add(m3__run_45_pass_45_temp10, a, b);
    Mpz.and(c, m3__run_45_pass_45_temp10, m3__constant0);
    m3__r.m3__value := Word.And(Mpz.ToInteger(c), UInt32.Mask);

Five GMP operations + one native `Word.And` + one `Mpz.ToInteger`
conversion. Temporary type: `DynamicInt.T` (unbounded -- GMP).

### CHP-3 Dispatch Mechanism (set membership)

Each `op in rtype_ops` test compiles to:

    Mpz.set(a, m3__constant135);        (* load bitmask into GMP *)
    Mpz.set_si(b, m3__op);              (* load opcode into GMP *)
    Mpz.ShiftNegMpz(temp319, a, b);     (* right-shift via GMP *)
    Mpz.set(b, m3__constant136);        (* load mask=1 into GMP *)
    Mpz.and(temp318, temp319, b);       (* bitwise AND via GMP *)
    Mpz.set(b, m3__constant137);        (* load 0 into GMP *)
    m3__impl_if303 := (Mpz.cmp(temp318, b) # 0);  (* compare *)

Seven GMP operations per set membership test. There are 7 dispatch
categories (rtype, branch, jump, load, store, itype, cop0), so the
dispatch alone costs approximately 49 GMP operations per instruction.

The native equivalent would be:

    m3__impl_if303 := Word.And(Word.Shift(mask, -m3__op), 1) # 0;

One native `Word.Shift` + one `Word.And` + one comparison.

## 4. Side-by-Side Comparison: ADDU

### FCSP (2 native operations)

    temp := rs_val + rt_val;                      (* native add *)
    result := Word.And(temp, 0xFFFFFFFF);         (* native mask *)

### CHP-3 (7 operations, 5 via GMP)

    Mpz.set_si(a, rs_val);                        (* copy to GMP *)
    Mpz.set_si(b, rt_val);                        (* copy to GMP *)
    Mpz.add(temp, a, b);                          (* GMP add *)
    Mpz.and(c, temp, mask_constant);              (* GMP mask *)
    r.value := Word.And(Mpz.ToInteger(c), Mask);  (* GMP->native *)

## 5. Mpz vs Word Call Counts

### CHP-3 (single module, m3__MipsSeq.m3)

    Mpz.* calls:       679
    Word.* calls:      201
    Mpz.New():         169
    DynamicInt refs:    220

### FCSP (all 7 modules combined)

    Mpz.* calls:       127
    Word.* calls:      135
    Mpz.New():          12 (Execute only)
    DynamicInt refs:     29 (Execute only)

CHP-3 uses 5.3x more Mpz calls and 14x more Mpz.New() allocations.

## 6. Set Membership Implementation Analysis

The CHP-3 adapter (`cast3c-adapter.scm:251-318`) correctly converts
`op in set_name` to a bitmask test: `(>> mask op) & 1 != 0`.

The bitmask values for the MiniMIPS opcode sets:

| Set | Bitmask (hex) | Bits needed | Fits in Word? |
|-----|---------------|-------------|---------------|
| rtype_ops | 0x1 | 1 | Yes |
| branch_ops | 0xF2 | 8 | Yes |
| jump_ops | 0xC | 4 | Yes |
| load_ops | 0x3B00000000 | 38 | Yes |
| store_ops | 0xB0000000000 | 44 | Yes |
| itype_ops | 0xFF00 | 16 | Yes |

All bitmasks fit within 44 bits -- well below the 63-bit native
threshold. The problem is that the expression `(>> 0x3B00000000 op)`
contains a large integer literal. The code generator's type proposer
classifies the expression result as unbounded `(integer #f #f () ())`
because the CHP-3 pipeline does not run `propose-types!` range
analysis.

## 7. Proposed Type Widths

### CHP-3 Variable Types

| Variable | Declared type | M3 type | Native? |
|----------|---------------|---------|---------|
| pc | addr (32-bit) | UInt32.T | Yes |
| instr | word (32-bit) | UInt32.T | Yes |
| reg[] | word (32-bit) | UInt32.T | Yes |
| mem[] | bits[8] | UInt8.T | Yes |
| op | opfield (6-bit) | UInt7.T | Yes |
| exc_code | exception_enum | UInt3.T | Yes |
| temp (rs+rt) | unbounded | DynamicInt.T | **No** |
| set-member result | unbounded | DynamicInt.T | **No** |
| shift intermediary | unbounded | DynamicInt.T | **No** |

The declared variables are correctly typed as native. The problem is
exclusively in compiler-generated temporaries: the CHP-3 pipeline
emits `(integer #f #f () ())` (unbounded) for all intermediate
expression results.

### FCSP Variable Types (for comparison)

| Variable | M3 type | Native? |
|----------|---------|---------|
| rs_val, rt_val | UInt33.T | Yes |
| result | UInt33.T | Yes |
| temp (rs+rt) | UInt34.T | Yes |
| prod (64-bit mul) | UInt65.T | **No** (>63 bits) |

FCSP's `propose-types!` assigns concrete widths. Only 64-bit multiply
products exceed native range.

### Native threshold

From `codegen-m3.scm` (`m3-natively-representable-type?`):

- Signed integer: width <= 64 bits (native)
- Unsigned integer: width <= 63 bits (native)
- Everything else: DynamicInt.T (Mpz/GMP)

`*target-word-size*` = 64 (line 80).

## 8. Per-Instruction Timing

### FCSP

The FCSP simulator runs count10k (approximately 50,000 MIPS
instructions) in approximately 73 seconds.

    73s / 50,000 instructions = 1.46 ms/instruction

### CHP-3

The CHP-3 simulator runs count10k in approximately 83 minutes
(4,980 seconds).

    4,980s / 50,000 instructions = 99.6 ms/instruction

### Slowdown per instruction: 68x

The 68x per-instruction slowdown is consistent with the 5.3x more
Mpz calls, considering that each Mpz call involves:

- GMP memory allocation/management overhead
- Function call overhead (C library calls)
- Loss of CPU register optimization (GMP uses heap-allocated limbs)
- Conversion overhead (native -> GMP -> native on every operation)

## 9. Root Cause Identification

### Primary cause: Missing type inference on temporaries

The CHP-3 compilation pipeline (`cast3c-driver.scm`) does NOT call
`propose-types!` (from `vars.scm`) or `get-smallest-type` (from
`integer-types.scm`). These functions perform range analysis to assign
concrete bit widths to every variable and temporary.

Without type inference, every compiler-generated temporary gets type
`(integer #f #f () ())` -- an unbounded integer. The code generator
(`codegen-m3.scm:1510-1525`) classifies this as `DynamicInt.T` and
emits GMP operations.

### Secondary cause: Set membership via GMP

The set membership bitmask test `(>> mask op) & 1` uses large integer
literals (up to 44 bits). Even though these fit in native Word, the
expression inherits the unbounded type from the intermediate
computation.

### Tertiary cause: Mpz.New() allocation per procedure call

Every procedure call in CHP-3 allocates fresh `Mpz.New()` objects for
its temporaries. The `decode_and_execute` procedure alone allocates
19 Mpz objects per call (lines 4371-4389). Over 50,000 instructions,
that is approximately 950,000 GMP allocations just for dispatch.

## 10. Recommended Fix

### Fix 1: Run propose-types! in the CHP-3 pipeline (primary)

The CHP-3 pipeline must call `propose-types!` after converting the
CHP-3 S-expression to the cspc representation. This will assign
concrete bit widths (e.g., UInt34 for 32+32 addition) to all
temporaries, enabling native code generation.

**Where**: `cast3c-driver.scm`, in the compilation pipeline between
adapter conversion and M3 code generation.

**What**: Call `propose-types!` and ensure the range table
(`*the-rng-tbl*`) is populated from the CHP-3 variable declarations
and expression analysis.

### Fix 2: Use native set membership (secondary)

Even after Fix 1, verify that set membership bitmask tests use
`Word.Shift` instead of `Mpz.ShiftNegMpz`. The bitmask literals
should be classified as native integers since they fit in 63 bits.

If `propose-types!` does not handle this case, the adapter should
emit set membership tests using the `bits` operator:
`(bits mask op op)` extracts a single bit natively.

### Fix 3: Hoist Mpz.New() allocation (tertiary)

Move `Mpz.New()` allocations from per-call to per-process
initialization. The `a`, `b`, `c` scratch variables can be allocated
once and reused across all procedure calls within a process.

### Expected improvement

With Fix 1 alone, the CHP-3 version should approach FCSP performance:
most operations become native Word/INTEGER operations, eliminating
the 5.3x Mpz overhead and the GMP allocation pressure. Expected
speedup: 50--100x, bringing count10k from approximately 83 minutes
down to approximately 1--2 minutes.
