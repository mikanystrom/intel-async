# CHP-3 Interpreter Performance Analysis

**Date**: 2026-04-10
**Branch**: cast3-agent-b
**Test platform**: ARM64_DARWIN (Apple Silicon), mscheme interpreter

## The Problem

The MIPS interpreter is too slow for count10k (compiled C, ~10000
loop iterations, ~200K MIPS instructions). count10 (10 iterations,
~108 MIPS instructions) takes 1.5 seconds. Extrapolating, count10k
would take ~3 minutes.

The root cause is **triple interpretation**: Apple Silicon hardware
interprets the mscheme bytecode interpreter, which interprets the
CHP-3 interpreter Scheme code, which interprets MIPS instructions
from S-expression trees.

## Profiling Results

Instrumented eval-expr and interp-stmt with call counters.

### trivial.hex (5 MIPS instructions: ADDIU, ADDU, SYSCALL×2, exit)

| Metric | Count | Per MIPS instr |
|--------|-------|----------------|
| eval-expr calls | 892 | 178 |
| interp-stmt calls | 242 | 48 |
| env lookups (ident) | 278 | 56 |
| array accesses | 8 | 1.6 |
| procedure calls | 5 | 1.0 |
| det-sel evaluations | 30 | 6 |

### count10.hex (10 iterations, ~108 MIPS instructions)

| Metric | Count | Per MIPS instr |
|--------|-------|----------------|
| eval-expr calls | 18,208 | 169 |
| interp-stmt calls | 4,025 | 37 |
| env lookups (ident) | 5,821 | 54 |
| array accesses | 205 | 1.9 |
| procedure calls | 108 | 1.0 |
| det-sel evaluations | 593 | 5.5 |

### Extrapolation to count10k

| Parameter | Value |
|-----------|-------|
| MIPS instructions | ~200,000 |
| Expected eval-expr calls | ~34,000,000 |
| Expected interp-stmt calls | ~7,400,000 |
| Measured count10 time | 1.5 seconds |
| Expected count10k time | **~200 seconds** (~3.3 minutes) |
| Eval-expr throughput | ~12,000 evals/second |

## Bottleneck Analysis

### 1. Expression evaluation overhead: ~170 evals per MIPS instruction

This is the dominant cost. Each MIPS instruction goes through:

1. **Fetch phase**: 10 assignments (instr, op, rs, rt, rd, shamt_v,
   funct_v, jtarget, raw_imm16, imm) — each is `(assign (ident "x")
   (bit-and (rshift (ident "instr") (int-lit N)) (int-lit M)))` which
   evaluates 5+ S-expression nodes per assignment.

2. **Execute dispatch**: a `det-sel` with ~15 top-level guards (for
   opcode ranges), each guard evaluates `(eq (ident "op") (int-lit N))`
   or `(&& (ge ...) (le ...))`. The matching branch then has another
   nested `det-sel` with ~30 guards for function codes. On average,
   the interpreter evaluates ~50 guard expressions to find the right
   branch.

3. **Exception handling**: another `det-sel` with 2 branches.

4. **Memory access**: another `det-sel` with ~10 branches.

5. **Writeback**: simple-if checks.

Total: ~10 + ~50 + ~20 + ~30 + ~10 = ~120 expression evaluations
for the dispatch logic alone, plus ~50 for operand reads and result
computation.

### 2. Environment lookup: O(n) alist scan

The environment is an alist with ~30 bindings (all MIPS state
variables). Each `(ident "x")` lookup scans up to 30 cons cells.
With 54 lookups per MIPS instruction, that's ~54 × 15 (average
scan) = ~810 cons cell comparisons per instruction.

This is **not** the dominant bottleneck (< 5% of total work) but
would become significant with deeper scoping or more variables.

### 3. Array access: O(1) with vectors (was O(n) with alist)

After the vector optimization, array accesses (reg[], mem[], imem[],
cp0[]) are O(1) via `vector-ref`/`vector-set!`. With only ~2 array
accesses per MIPS instruction, this is negligible.

**Measured speedup from vector optimization: ~0%** on count10 (1.46s
vs 1.49s). The arrays are not the bottleneck — count10 has very few
memory operations. The speedup would be more visible on memory-heavy
programs.

### 4. Procedure call overhead: 1 call per MIPS instruction

The sign_ext16 procedure is called on every instruction (for the
immediate field). Each call:
- Looks up the procedure in `*proc-table*` (alist scan)
- Builds a new call environment
- Evaluates the body (a det-sel with 2 guards)
- Extracts the return value

This is ~30 eval-expr calls per procedure call, or ~5% of the total.

### 5. Selection cascade: 5.5 det-sel evaluations per MIPS instruction

The main dispatch is a cascade of nested deterministic selections.
Each det-sel evaluates ALL guards (for mutual-exclusion checking),
even though only one will match. For the outer opcode dispatch with
~15 guards, all 15 are evaluated even when the first one matches.
This is correct semantically but wasteful for known-exclusive
integer comparisons.

## Proposed Fixes (not implemented)

### Tier 1: Quick wins (< 1 day each)

**A. Short-circuit det-sel for integer equality guards.**
If all guards in a det-sel are `(eq (ident X) (int-lit N))` with the
same X, the interpreter can use a hash lookup or sequential scan with
early exit instead of evaluating all guards.

Expected speedup: ~1.5x (eliminates half the guard evaluations).

**B. Cache procedure bodies.**
Replace `proc-table-lookup` (alist scan) with a hash table or direct
binding in the environment. Pre-resolve the procedure body at
registration time.

Expected speedup: ~5% (small fraction of total cost).

**C. Inline sign_ext16 as a built-in.**
The sign extension procedure is called on every MIPS instruction.
Implementing it as a native Scheme function (not an interpreted
CHP procedure) would save ~30 evals per instruction.

Expected speedup: ~15-20%.

### Tier 2: Medium effort (1-3 days each)

**D. Pre-compile the MIPS CHP to Scheme closures.**
Instead of walking the S-expression tree at each step, compile the
CHP body into a Scheme closure tree at load time. Each statement
becomes a lambda that directly calls the next. This eliminates the
S-expression dispatch overhead (tag comparison, cdr/cadr navigation).

Expected speedup: ~3-5x.

**E. Environment as a vector, not an alist.**
Map each variable name to a fixed slot index at compile time. Replace
env-lookup with vector-ref. This eliminates the O(n) string comparison
per lookup.

Expected speedup: ~1.5x (combined with D).

**F. Specialize the opcode dispatch to a case/jump table.**
Instead of a general det-sel with N guards, generate a Scheme `case`
or vector-dispatch for the opcode field. The 6-bit opcode maps to
at most 64 entries.

Expected speedup: ~2x on the dispatch phase.

### Tier 3: Fundamental redesign (> 1 week)

**G. Direct Scheme compilation.**
Compile the entire mips_seq CHP body into a single Scheme function
that runs without any interpreter overhead. Variables become Scheme
`let` bindings, arrays become vectors, selections become `cond`.
The result is a native mscheme program, eliminating one entire
layer of interpretation.

Expected speedup: ~10-20x.

**H. Write the interpreter in M3 instead of Scheme.**
The CHP interpreter is ~2000 lines of Scheme running on mscheme.
Rewriting it in Modula-3 (compiled to native code) would eliminate
two layers of interpretation. Array accesses become direct memory
operations. Env lookups become record field accesses.

Expected speedup: ~50-100x. count10k would run in < 1 second.

**I. JIT compilation via mscheme.**
Add a JIT mode to mscheme that compiles hot loops to native code.
This is the most general solution but by far the most complex.

## Quick Win: Vector Arrays (Implemented)

Replaced alist-backed sparse arrays with Scheme vectors for all
fixed-size arrays (reg[32], mem[65536], imem[4096], cp0[32]).

- Array access is now O(1) instead of O(n) where n = number of
  written entries.
- For the MIPS interpreter, n grows to 4096 (imem) and 65536 (mem)
  over time, so the alist scan was increasingly expensive.
- Measured speedup on count10: **~0%** (1.46s → 1.46s). The test
  is too small and does few memory operations.
- Expected speedup on memory-heavy tests (memory.hex, sort.hex):
  **moderate** (alist scan of 65536 entries is very slow).
- All 7 hex tests pass with vectors: trivial, arith, branch, loop,
  jal, memory, count10.

## Core Interpreter: Vector Arrays + Array Lvalue (Agent D, 2026-04-10)

Moved vector optimization from interp-mips.scm into core interp.scm.
Also added array-element lvalue assignment (`a[i] := v`).

### Changes to interp.scm

1. **`make-vec-array`, `vec-array-ref`, `vec-array-set!`** — O(1)
   vector-backed arrays for fixed-size arrays up to 70K elements.

2. **`type-default` for `array-type`** — `var a : array[0..N] of T`
   now creates a vector-backed array automatically.

3. **`eval-expr` array-access** — checks `vec-array?` first, then
   falls through to list-based path.

4. **`interp-stmt` assign** — supports `(assign (array-access ...) rhs)`
   lvalues with `vec-array-set!` for vectors and `list-set!` for lists.

### Impact

- `interp_array` and `interp_memory_ops` tests now PASS (were errors).
- All 31 interpreter tests pass.
- Array-element assignment works end-to-end through parse → elaborate → interp.

### MIPS test timings (all 7 pass)

| Test | User time | Output |
|------|-----------|--------|
| trivial | 0.61s | 42 |
| arith | 0.93s | correct |
| branch | 0.77s | correct |
| loop | 0.97s | 15 |
| jal | 0.68s | 7 |
| memory | 0.73s | 42, 100 |
| count10 | 1.58s | 0-9 |
| count10k | >300s (timeout) | — |

No measurable speedup on count10 from moving vectors to the core
(1.58s vs 1.46s baseline, within noise). count10k still exceeds 5
minutes. The bottleneck remains expression evaluation overhead
(~170 evals per MIPS instruction), not array access.

## Recommendation

For the near term, combine fixes **A** (short-circuit det-sel) and
**C** (inline sign_ext16). Together these should give ~1.7x speedup,
bringing count10k from ~200s to ~120s.

For the medium term, fix **D** (pre-compile to closures) would bring
count10k under 1 minute.

For true production use, fix **H** (M3 interpreter) is the right
answer: compile the interpreter to native code. This is the path
that the existing FCSP simulator takes — it's a compiled M3 program,
not an interpreted Scheme script.
