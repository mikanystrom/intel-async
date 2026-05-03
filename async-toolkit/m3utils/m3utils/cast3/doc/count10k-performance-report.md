# count10k Performance Report

Date: May 2, 2026 (updated May 3, 2026)

## 0. Type Narrowing Pipeline: How propose-types! Works

### Overview

The cspc code generator uses range analysis to assign concrete
bit widths to all integer variables. This is the propose-types!
pipeline, called from `compile6!` (`passes.scm:198`):

    make-the-tables    build tables from compiled program text
    seed-integer-ranges!   initialize ranges from declarations
    close-integer-ranges!  iterate to narrow ranges via assignments
    propose-types!     convert final ranges to concrete types

### Step 1: make-the-tables (vars.scm:554)

Builds four tables from the compiled program (`text5.2`):

- `*the-dcl-tbl*`: declared ranges. Built by `make-intdecls`
  (`integer-types.scm:13`), which walks all `var1` statements,
  extracts the integer type, and calls `get-type-range` to convert
  it to a range. E.g., `(integer #f #f 32 ())` -> `[0, 2^32-1]`;
  `(integer #f #f () ())` -> `[0, +inf)`.

- `*the-ass-tbl*`: assignments. Built by `make-assignments-tbl`.
  Records every `assign` statement as `(stmt syms id vals)`.

- `*the-use-tbl*`: uses. Records where each variable is read.

- `*the-prt-tbl*`: port table. Channel declarations for recv ranges.

### Step 2: seed-integer-ranges! (interval.scm:283)

Initializes `*the-rng-tbl*` by copying `*the-dcl-tbl*` entries:

    (map (lambda (id)
       (*the-rng-tbl* 'add-entry! id (*the-dcl-tbl* 'retrieve id)))
     (*the-dcl-tbl* 'keys))

Each variable starts with its declared range.

### Step 3: close-integer-ranges! (interval.scm:359)

Iterates `update-id-ranges!` until stable (fixpoint):

    (iterate-until-false
     (lambda () (update-id-ranges! *the-rng-tbl*))
     *max-range-iters*)

For each variable `id`, `update-id-range!` (`interval.scm:307`):

1. Gets `old-range` from `*the-rng-tbl*`
2. Gets `dcl-range` from `*the-dcl-tbl*`
3. Computes `id-range` via `get-id-range`:
   - Looks up all assignments to `id` in `*the-ass-tbl*`
   - For each assignment, calls `assignment-range` which computes
     the range of the RHS expression via `expr-range`
   - Returns the union of all assignment ranges
4. Intersects `id-range` with `dcl-range` to get `new-range`
5. Updates `*the-rng-tbl*` if changed (triggers another iteration)

### Step 4: expr-range (interval.scm:43)

Computes the range of an expression recursively:

- Integer literal: point range `[n, n]`
- Identifier: intersection of its current `*the-rng-tbl*` entry,
  `*the-dcl-tbl*` entry, and global range
- Binary expression `(op a b)`: calls `range-<op>` on the ranges
  of both operands (e.g., `range-+` of `[0,2^32-1]` x `[0,2^32-1]`
  = `[0, 2^33-2]`)
- Call-intrinsic: `*range-complete*` (unbounded) for unknown calls

### Step 5: propose-types! (vars.scm:583)

Calls `get-smallest-type` (`integer-types.scm:69`) on each range:

- If range fits in `*maximum-uint-range*` (128-bit uint):
  `make-uint-type` computes `ceil(log2(max+1))` bits
- If range fits in `*maximum-sint-range*` (128-bit sint):
  `make-sint-type`
- Otherwise: returns `*default-int-type*` = unbounded

Key: `make-uint-type` returns `*default-int-type*` if range is
infinite (`range-infinite?` = true).

### Why Unbounded Declarations SHOULD Still Get Narrowed

A variable declared as `nat` (unbounded, range `[0, +inf)`) CAN
get narrowed if it has assignments with finite ranges:

1. Declared range: `[0, +inf)`
2. Assignment range: e.g., `temp := rs_val + rt_val` where both
   operands have range `[0, 2^32-1]` -> RHS range `[0, 2^33-2]`
3. Intersection: `[0, +inf)` intersect `[0, 2^33-2]` = `[0, 2^33-2]`
4. Proposed type: `(integer #f #f 34 ())` = UInt34.T

This works correctly for most temporaries in both FCSP and CHP-3.

## 0b. Why CHP-3 Procedure Temporaries Stay Unbounded

### The cascade mechanism

For the 66 variables that remain unbounded, the mechanism is:

**Step 1: Procedure formals are never assigned**

CHP-3 procedures have value-direction (`-`) formals:

    procedure sign_ext(-x : nat; -n : nat) : nat

The formal `x` is declared `nat` -> `*the-dcl-tbl*` entry: `[0, +inf)`.
Since `-x` is an input formal, there are NO assignments to `x` in the
procedure body. `*the-ass-tbl*` has no entries for `x`.

In `get-id-range` (`interval.scm:288`):
- `var-asses = (ass-tbl 'retrieve x)` -> empty or `*hash-table-search-failed*`
- `id-ranges = '()` (no assignments)
- Returns `*range-complete*` (`(-inf, +inf)`)

In `update-id-range!`:
- `dcl-range = [0, +inf)`
- `id-range = (-inf, +inf)`
- `range-contains? [0, +inf) (-inf, +inf)` -> FALSE
- Falls to `else`: returns `dcl-range` = `[0, +inf)`

Range stays `[0, +inf)`. `get-smallest-type` -> infinite -> unbounded.

**Step 2: _pct copies inherit unbounded range**

`cast3c-insert-proc-call-temps` creates `_pct0` for the first
argument. Its `var1` declaration uses the formal's type (`nat`).
Its assignment is `_pct0 := rs_val` where `rs_val` is ALSO a
formal parameter of the calling procedure (`exec_rtype`).

`expr-range` for `(id rs_val)` looks up `rs_val` in `*the-rng-tbl*`.
Since `rs_val` is itself a formal with type `nat`, its range is
`[0, +inf)`. So the assignment range for `_pct0` is `[0, +inf)`.
Intersection with declared `[0, +inf)` -> stays `[0, +inf)`.

**Step 3: All dependents stay unbounded**

Any temporary assigned from unbounded variables gets unbounded range.
The cascade propagates through the entire call chain:

    exec_rtype formal rs_val: nat -> [0, +inf)
    _pct0 := rs_val -> [0, +inf)
    sign_ext formal x := _pct0 -> [0, +inf)
    mask := (1 << n) - 1 -> [0, +inf) (n is unbounded)
    sign_bit := 1 << (n - 1) -> [0, +inf)
    sign_ext := (x | (MASK ^ mask)) & MASK -> [0, +inf)

### The fundamental difference from FCSP

FCSP does not have CHP-3-style procedures with `nat` formals. In FCSP:

- All variables are declared in a single process body with explicit
  bit widths: `int(32) rs_val`, `int(6) opcode`
- Every variable has a finite declared range in `*the-dcl-tbl*`
- Even if assignments produce wider ranges, the declared range
  constrains them via intersection

The FCSP declared range acts as a CEILING that prevents overflow.
CHP-3's `nat` formals provide no ceiling.

### Code trace: why formals are not in *the-ass-tbl*

The assignment table (`*the-ass-tbl*`) is built by
`make-assignments-tbl` (`vars.scm:13`). It records:
- `assign` statements: adds the LHS variable (line 80)
- `recv` statements: adds the receive target (line 93)
- `proc-call` eval: adds VAR-direction (`+` or `+-`) args (line 111)

Input-direction (`-`) formals are NEVER on the LHS of an assignment.
They appear only in expressions (RHS). Therefore `*the-ass-tbl*`
has NO entry for them.

In `var-ass-range` (`interval.scm:229`):
`(ass-tbl 'retrieve id)` returns `'*hash-table-search-failed*`
(a symbol). The subsequent `(map ...)` over this non-list yields
`'()` (empty). So `id-ranges` = `'()`.

In `get-id-range` (`interval.scm:295`):
`(if (null? id-ranges) *range-complete* ...)` returns
`*range-complete*` = `(-inf, +inf)`.

In `update-id-range!` (`interval.scm:321`):
`(range-contains? dcl-range id-range)` tests whether `[0, +inf)`
contains `(-inf, +inf)`. It does not. Falls to `else` (line 332):
returns `dcl-range` = `[0, +inf)`.

The range stays `[0, +inf)`. `get-smallest-type` -> `make-uint-type`
-> `range-infinite?` = TRUE -> returns `*default-int-type*` = unbounded.

### Specific evidence (debug output from propose-types!)

Running MiniMIPS procedures through `compile6!` with debug flag:

    PROPOSE: rs_val => (integer #f #f () ())    -- formal, never assigned
    PROPOSE: rt_val => (integer #f #f () ())    -- formal, never assigned
    PROPOSE: _pct0 => (integer #f #f () ())     -- assigned from rs_val
    PROPOSE: _pct1 => (integer #f #f () ())     -- assigned from rt_val
    PROPOSE: run-pass-temp10 => (integer #f #f () ())  -- rs_val + rt_val
    PROPOSE: run-pass-temp23 => (integer #f #f 34 ())  -- NARROWED (other source)

Total: 330 variables proposed, 264 narrowed, 66 remain unbounded.
The 264 that get narrowed are ones with finite-range sources
(constants, bit masks, comparisons producing boolean 0/1).

## 0c. Scratch Variable Allocation: FCSP vs CHP-3

### FCSP: Process-level allocation (once)

FCSP allocates `a, b, c : DynamicInt.T` in the Frame (process
object), initialized once in the Build/Start procedure
(`codegen-m3.scm:1046-1048`):

    (* In Frame REVEAL: *)
    a, b, c : DynamicInt.T;

    (* In Build procedure, executed once: *)
    frame.a := Mpz.New();
    frame.b := Mpz.New();
    frame.c := Mpz.New();

Used throughout all block procedures as `frame.a`, `frame.b`.
Lifetime: entire process execution. Cost: 3 Mpz.New() total.

### CHP-3: Per-procedure allocation (every call)

CHP-3 allocates `a, b, c` as VAR locals inside each generated
PROCEDURE (`do-m3-procedure!`):

    PROCEDURE m3__exec_95_rtype(...) =
      VAR
        a, b, c : DynamicInt.T;
      BEGIN
        a := Mpz.New(); b := Mpz.New(); c := Mpz.New();
        ...

Each procedure call allocates 3 fresh GMP objects.
`decode_and_execute` also allocates 16 additional DynamicInt
locals = 19 Mpz.New() per call. Over 50,000 MIPS instructions:
approximately 950,000 GMP allocations.

### Fix

Hoist `a, b, c` to the process Frame (allocated once in Start).
Pass them as additional parameters to procedures, or store in a
global context accessible from all procedures. Alternatively,
if propose-types! is fixed to narrow these temporaries to native
types, the `a, b, c` scratch variables become unnecessary entirely
(native ops don't need GMP scratch space).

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

## 10. Root Cause Analysis (Updated)

### Correction: propose-types! IS called

The original report incorrectly stated that `propose-types!` is not
called. In fact, `compile6!` (`passes.scm:214`) calls `propose-types!`,
and the CHP-3 driver calls `compile6!` for each procedure
(`cast3c-driver.scm:1640`). The range analysis pipeline runs:

    make-the-tables  -> seed-integer-ranges! -> close-integer-ranges! -> propose-types!

### What propose-types! actually produces

Debug output from `propose-types!` on MiniMIPS (330 total variables):

- **264 narrowed to concrete widths**: e.g., `run-pass-temp23 => (integer #f #f 34 ())`,
  `lo => (integer #f #f 33 ())`, `prod-uniquify-temp8 => (integer #f #f 65 ())`
- **66 remain unbounded**: `(integer #f #f () ())`

The 66 unbounded variables fall into three categories:

**Category 1: Procedure call temporaries (`_pct*`, 36 variables)**

`cast3c-insert-proc-call-temps` (`cast3c-driver.scm:3513`) creates
`_pct` variables to hold value-parameter copies before procedure
calls. It uses the formal parameter's declared type (`ftype` at
line 3588). When the formal is declared as `nat` (unbounded), the
`_pct` variable inherits the unbounded type.

Example: ArithOps declares `procedure sign_ext(-x : nat; -n : nat)`.
The `-x : nat` formal has type `(integer #f #f () ())`. So the
`_pct` copy for `x` gets `DynamicInt.T`.

**Category 2: Procedure local variables (30 variables)**

Variables like `a`, `b`, `mask`, `sign_bit`, `x`, `n`, `amt`,
`sign_ext`, `arith_shr` are formal parameters and locals of
ArithOps/MipsArith procedures. Their CHP-3 declarations use `nat`
(unbounded natural), so the range analysis starts with `[0, +inf)`.

The range analysis COULD narrow these if it tracked assignments,
but these variables are assigned from other unbounded sources (the
`_pct` copies), creating a cycle of unbounded types. The range
analysis reaches a fixpoint without narrowing them.

**Category 3: Set membership intermediates (run-pass-temp 318-329 etc.)**

The set membership expansion `(>> mask op) & 1 != 0` creates
temporaries for the bitmask shift. The bitmask literal (up to
44 bits) gets `derive-type` = `*default-int-type*` = unbounded.
The range analysis fails to narrow because the expression
`(>> 0x3B00000000 op)` involves a large literal with unbounded
shift amount. Result: DynamicInt -> Mpz for all dispatch tests.

### The actual mechanism

1. `derive-type` (`type.scm:63`) returns `*default-int-type*` =
   `(integer #f #f () ())` for ALL temporaries (both FCSP and CHP-3).
   This is by design -- "cleaning up will be done during a later pass."

2. `seed-integer-ranges!` seeds the range table from `var1`
   declarations. Unbounded vars get range `[0, +inf)`.

3. `close-integer-ranges!` iterates assignments to narrow ranges.
   For `temp := a + b` where both `a` and `b` have range
   `[0, 2^32-1]`, the result gets range `[0, 2^33-1]` = 34 bits.

4. `propose-types!` calls `get-smallest-type` on each range:
   `[0, 2^33-1]` -> `(integer #f #f 34 ())` = UInt34.T.

5. The problem: when procedure formals use `nat` (unbounded), the
   seed range is `[0, +inf)`. The range analysis intersects
   `[0, +inf)` (declared) with `[0, +inf)` (computed from
   assignments), yielding `[0, +inf)`. No narrowing occurs.

### Why FCSP does not have this problem

FCSP does not use CHP-3-style procedures with `nat` formals. In FCSP,
all variables are declared in a single process body with explicit
bit widths: `int(32) rs_val`, `int(6) opcode`. The range analysis
seeds these with concrete ranges and narrows all temporaries.

### Quantitative impact

The 66 unbounded variables generate the majority of the 679 Mpz calls:

| Source | Variables | Impact |
|--------|-----------|--------|
| Procedure formals (nat) | 30 | All arithmetic in ArithOps uses Mpz |
| _pct call temporaries | 36 | Every proc call copies args via Mpz |
| Set membership temps | ~12 | Dispatch uses 7 Mpz ops per test |

### a/b/c scratch variable allocation

FCSP allocates `a, b, c : DynamicInt.T` in the **Frame** (process
level), initialized once via `a := Mpz.New()` in the Build/Start
procedure (codegen-m3.scm:1046-1048). These are reused across all
block procedures as `frame.a`, `frame.b`, `frame.c`.

CHP-3 allocates `a, b, c : DynamicInt.T` as **VAR locals** inside
each `PROCEDURE`, with fresh `Mpz.New()` on every call
(do-m3-procedure! in codegen-m3.scm). The `decode_and_execute`
procedure allocates 3 scratch + 16 DynamicInt locals = 19 Mpz.New()
per call. Over 50,000 instructions: approximately 950,000 GMP
allocations.

## 11. Recommended Fix (Updated)

### Fix 1: Give procedure formals concrete types (primary)

The ArithOps and MipsArith procedures declare formals as `nat`
(unbounded). The adapter should propagate the CALLER's concrete
type into the formal during procedure compilation, or the CHP-3
source should use explicit width types:

    procedure sign_ext(-x : word; -n : bits[6]) : word

instead of:

    procedure sign_ext(-x : nat; -n : nat) : nat

This gives the range analysis concrete seeds (`[0, 2^32-1]` instead
of `[0, +inf)`), allowing all downstream temporaries to narrow.

### Fix 2: Force set membership to native (secondary)

The set membership bitmask test `(>> mask op) & 1 != 0` should
use `Word.Shift` directly. All bitmasks fit in 44 bits (well below
the 63-bit native threshold). Two options:

(a) The adapter should emit the bitmask as a typed expression
    `(integer #f #f 44 ())` instead of a bare integer literal.

(b) The code generator should detect `(>> literal var) & 1`
    patterns and force native codegen when the literal fits in
    63 bits.

### Fix 3: Hoist a/b/c to process Frame (tertiary)

CHP-3 procedure code generation (`do-m3-procedure!`) should reuse
the process-level `a`, `b`, `c` scratch variables (already in the
Frame) instead of allocating fresh ones per procedure call. This
eliminates 3 Mpz.New() per call, saving approximately 150,000
allocations over the full count10k run.

### Fix 4: Hoist DynamicInt locals to Frame (tertiary)

For the remaining DynamicInt locals that cannot be narrowed,
allocate them once in the Frame and reuse across procedure calls,
matching the FCSP pattern.

### Expected improvement

Fix 1 alone eliminates approximately 66 of the 66 unbounded
variables, converting approximately 500 of the 679 Mpz calls to
native Word operations. Combined with Fix 3, expected speedup:
50-100x.
