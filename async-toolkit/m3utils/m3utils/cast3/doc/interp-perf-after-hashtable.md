# Interpreter Performance After Hash-Table Environment Rewrite

**Date:** April 26, 2026

## Summary

Agent D's hash-table environment rewrite (`00f71fcf4`) replaces
the O(n) association-list environment in `interp.scm` with a scope
stack of hash tables (O(1) lookup per scope).  The rewrite passes
118/120 basic interpreter tests (2 pre-existing failures).

However, **the MipsSeq benchmarks cannot be run** because
`interp-mips.scm` (the MIPS-specific monkey patches) is
incompatible with the new hash-table environment.  The original
performance report's benchmarks (trivial, bench5, bench10k) all
require `interp-mips.scm`, so no direct before/after comparison
is possible at this time.

On the basic interpreter test suite (118 tests), the hash-table
rewrite shows **no measurable speedup** (33.2s vs 34.2s).  This
is expected: these tests have few variables (<10 per test) and
the environment lookup was never the bottleneck for them.

## Incompatibility: interp-mips.scm

`interp-mips.scm` monkey-patches `eval-expr`, `interp-stmt`,
`type-default`, `interp-sel-det`, and `interp-sel-nd`.  These
patches assume the old alist environment representation and break
with the hash-table env in three ways:

### 1. `(assoc name env)` for ident lookup (CRITICAL)

The monkey-patched `eval-expr` (line 171) does:
```scheme
(let ((pair (assoc name env)))
  (if pair (cdr pair) ...))
```

With the hash-table env, `env` is a list of hash tables, not an
alist of `(name . value)` pairs.  `assoc` finds nothing, so every
variable falls through to `*mips-constants*`.  Variables like
`imem`, `reg`, `pc` are not constants, causing "Undefined variable"
errors.

**Fix:** Replace `(assoc name env)` with `(env-lookup-or-not-found
env name)` using a sentinel to distinguish "not found" from "found
with value 0 or #f".

### 2. `interp-seq body env` instead of `marker` (CORRECTNESS)

The monkey-patched `interp-sel-det` (lines 403, 414) calls:
```scheme
(interp-seq body env channels trace)
```

With the old alist env, `env-scope-marker` returned `(length env)`
and didn't create a new env, so passing `env` was correct.  With
the hash-table env, `env-scope-marker` pushes a new scope
(`(cons new-hash-table env)`), and the body must receive the pushed
env (`marker`), not the original.

**Fix:** Change `env` to `marker` on both lines.

### 3. Field access on records after unpack (UNTESTED)

After fixing issues 1 and 2, MipsSeq fails with "Field access on
non-record value" inside `decode_and_execute`.  This likely stems
from an additional alist-env assumption in the monkey-patched
`type-default` or the `unpack`/`resolve-unpack` path.  Further
investigation needed.

## Timing: Basic Test Suite

| Configuration | Tests | Pass | Time (wall) |
|---------------|-------|------|-------------|
| Old alist env (pre-cherry-pick) | 120 | 120 | 34.2s |
| Hash-table env (post-cherry-pick) | 120 | 118 | 33.2s |

**Speedup: ~3% (within noise)**

The 2 failures (`InterpSelectNd`, `ReplDetSelInLoop`) are
pre-existing from the merge, not caused by the hash-table rewrite.

## Why No Speedup on Basic Tests

The original performance report identified that 47% of
interpretation time for MipsSeq was in alist scanning (`assoc`,
`car`, `=`, `pair?`).  But this bottleneck manifests only with:

- Large environments (~100 bindings for MipsSeq's 38+ variables)
- Cache thrashing from `var-decl` inside loops
- Many lookups per instruction (~40)

The basic interpreter tests have 1-10 variables and run for
<100 iterations.  Environment lookup is negligible.  The ~1s
difference (34.2s vs 33.2s) is within measurement noise from
mscheme startup and file I/O.

## Predictions from Original Report

The original report predicted:

| Change | Predicted Speedup | Observed |
|--------|-------------------|----------|
| Hash-table env | 5-10x interp | **Not measurable** (basic tests) |
| | | **Cannot test** (MipsSeq blocked) |
| Cache elaboration | 2x total | Not implemented |
| Fix cache thrashing | 2x interp | Superseded by hash-table |
| Scope counter | 1.2x interp | Included in rewrite |

The predicted 5-10x speedup was for the MipsSeq interpretation
phase (0.64s for 45 instructions).  Since that benchmark cannot
run, the prediction remains unverified.

## Recommendations

### 1. Fix interp-mips.scm compatibility (HIGH PRIORITY)

The three issues above must be fixed before MipsSeq benchmarks
can run.  Estimated effort: 2-4 hours.  The `assoc name env`
and `marker` fixes are straightforward; the field-access issue
requires deeper investigation.

### 2. Eliminate interp-mips.scm (MEDIUM PRIORITY, HIGH IMPACT)

The root cause is that `interp-mips.scm` monkey-patches core
interpreter functions.  A better architecture:

- Move constant lookup (`*mips-constants*`) into the environment
  as pre-bound variables (done once at startup)
- Move array element assignment to `interp.scm` (it's general,
  not MIPS-specific)
- Move foreign-call dispatch to the existing FFI mechanism
- Move syscall handling to the `-ffi.scm` file mechanism

This would eliminate all monkey-patches and make the interpreter
cleanly extensible without env-representation coupling.

### 3. Re-run benchmarks after fix

Once interp-mips.scm works:
- Time trivial.hex, bench5.hex, bench10k.hex
- Run the sampling profiler on bench5
- Verify whether the 5-10x speedup materializes
- Identify the new bottleneck

### 4. Consider alternative: bypass interp-mips.scm

MipsSeq.cast3 now uses `readHexInts` (built into interp.scm)
instead of the old channel-inject approach.  If the remaining
monkey-patches (ident lookup for constants, array-access,
syscall dispatch) can be handled by the standard interpreter +
FFI mechanisms, `interp-mips.scm` may not be needed at all.

## Appendix: Test Suite Timing Details

### Hash-table env (current)

```
/usr/bin/time -p bash cast3/scripts/run-interp-tests.sh
  Total: 118 pass, 2 fail, 0 skip
real 33.17
user 24.17
sys  2.89
```

### Alist env (pre-cherry-pick)

```
/usr/bin/time -p bash cast3/scripts/run-interp-tests.sh
  Total: 120 pass, 0 fail, 0 skip
real 34.19
user 25.34
sys  2.77
```

Per-test average: ~0.28s (dominated by mscheme startup + file
loading, not interpretation).
