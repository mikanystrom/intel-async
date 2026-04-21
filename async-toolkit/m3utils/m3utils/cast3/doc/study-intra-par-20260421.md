# Study: Intra-Process Parallelism in the CHP-3 Interpreter

**Date**: 2026-04-21
**Author**: Agent A

## Problem

The CHP parallel composition operator `,` creates concurrent
branches within a single process. The manual (§12.8) says:

> Commas separate statements that execute in parallel. Branches
> may be interleaved or run concurrently.

The interpreter (`interp-par` in interp.scm, line 2104) executes
branches **sequentially left-to-right**. This is correct ONLY when
branches don't communicate. When branches share channels, sequential
execution deadlocks:

```
L!42, L?x    (* send blocks — no receiver running *)
```

## Current Implementation

### interp-par (line 2104)

```scheme
(define (interp-par branches env channels trace)
  ;; Single branch: just run it
  ;; Multiple: run first, if done → continue to rest
  ;;           if blocked → wrap continuation to resume rest later
  (let par-loop ((remaining branches) (e env) (t trace))
    (let ((result (interp-stmt (car remaining) e channels t)))
      (cond
        ((done) → par-loop remaining-rest)
        ((blocked) → return blocked with continuation)))))
```

The key flaw: it runs branch 1 **to completion or blocking** before
touching branch 2. If branch 1 blocks on a send that branch 2
would receive, deadlock.

When a branch blocks, `interp-par` returns `(blocked action env k)`
to the **outer exec-loop** (for single-process mode) or the
**multi-process scheduler** (for subcells mode). The outer loop
auto-accepts the send/recv. But the matching recv is in branch 2,
which hasn't started yet — it's buried inside the continuation `k`.

### Multi-process scheduler (line 2338)

For **inter-process** parallelism (subcells), the scheduler works
correctly:

1. Each process is an `sproc` with its own env, status, pending
   action, and continuation.
2. `step-sproc!` runs each process until it blocks or completes.
3. `try-rendezvous!` scans all blocked processes for matching
   send/recv pairs on the same channel, executes the transfer,
   and resumes both.
4. Round-robin loop until all done or deadlock.

This works because processes are **independent**: each has its own
env, and the scheduler can interleave them freely.

## Can the Multi-Process Scheduler Handle Intra-Process Par?

**Yes, with modifications.** The approach: fork each parallel
branch as a lightweight sub-process within the same scheduler.

### What works directly

- The `sproc` structure (name, body, env, status, pending, k)
  applies to branches.
- `step-sproc!` runs a branch until it blocks — same semantics.
- `try-rendezvous!` matches send/recv across branches — exactly
  what we need for `L!42, L?x`.
- The round-robin scheduler loop is reusable.

### Complications

#### 1. Shared mutable state

Inter-process parallelism has **separate envs** per process.
Intra-process parallelism has a **shared env** — both branches
see and modify the same local variables.

The current env is an alist with `env-update!` for mutation
(`set-cdr!` on the pair). If branch 1 does `x := 10` and branch 2
reads `x`, the mutation is immediately visible. This is correct
CHP semantics: shared variables within a process are shared.

**But**: `env-set` (used by `var-decl`) conses a NEW pair to the
front. If branch 1 declares a new var, branch 2 doesn't see it
(they have different list heads). This is actually CORRECT for
scoped variables (vars declared inside a branch are private to
that branch).

**Implementation**: create sub-sprocs with the SAME env object
(shared reference). `env-update!` mutations are visible across
branches. New `env-set` bindings are branch-local (which is
correct for var-decl inside branches).

#### 2. Env divergence after var-decl

If branch 1 does `var a := 10`, its env becomes
`(("a" . 10) ...shared...)`. Branch 2 still has `...shared...`.
After both branches complete, what is the final env?

CHP semantics: variables declared inside a parallel branch are
**scoped to that branch** (they die when the branch completes).
Only mutations to pre-existing variables survive. So the final env
is the shared base with all mutations applied.

**Implementation**: use `env-scope-marker` before forking. After
all branches complete, `env-pop-to-marker` to clean up
branch-local vars.

#### 3. Nested parallelism

```
(L!1, L!2), (L?a, L?b)
```

The outer par has 2 branches. Each branch is itself a par (the
parser may or may not group `L!1, L!2` as a par). If the parser
groups the outer comma as par with 2 branches, and each branch is
a flat seq, then the inner `L!1, L!2` is NOT a nested par — it's
two separate sends within one branch's body.

Actually, looking at the grammar: comma binds tighter than
semicolon, so `L!1, L!2` is a par of two sends. The outer level
`(L!1, L!2), (L?a, L?b)` is a par of two groups.

For nested par: the inner par creates sub-sub-processes. The
scheduler must handle MULTIPLE LEVELS of sub-processes. The
simplest approach: flatten all branches into one scheduler run.

#### 4. Blocking propagation

If a parallel composition as a whole needs to block (all branches
are blocked and no internal rendezvous is possible), the entire
par must return `(blocked ...)` to its parent. But which action
and continuation?

For inter-process, this is "deadlock" — fatal. For intra-process
par, the parent might be able to resolve the block (e.g., if the
par is inside a larger par that has a matching send/recv).

**Implementation**: when the intra-par scheduler detects deadlock
among its branches, check if any pending action is on an EXTERNAL
port (not matched by any sibling branch). If so, propagate that
block to the parent with a continuation that, when resumed,
re-enters the scheduler with the resumed branch.

#### 5. The continuation problem

The current multi-process scheduler uses MUTABLE sproc records.
It's a top-level loop that modifies records in place. For
intra-process par, the scheduler must be NESTABLE (par inside seq
inside par inside loop). The scheduler can't be a simple loop —
it must return `(blocked ...)` with a proper continuation.

This is the hardest part. The current `interp-par` already handles
this for the sequential case (wrapping continuations). The
concurrent version needs to wrap the ENTIRE scheduler state as a
continuation.

## Test Cases

Three tests in `cast3/tests/interp/` demonstrate the problem:

### InterpParChanDeadlock.cast3

```
L!42, L?x
```

Two branches sharing channel L. Sequential: send blocks (no
receiver). **Expected**: x = 42 after rendez-vous. **Actual**:
"L? — no more input data" (deadlock).

### InterpParSeqBranch.cast3

```
(L!1; L!2), (L?a; L?b)
```

Two sequential branches that must interleave. Send L!1 matches
L?a, then L!2 matches L?b. **Expected**: a=1, b=2.
**Actual**: a=0, b=0 (sends auto-accepted by exec-loop, recvs
get no data).

### InterpParNested.cast3

```
(L!10, L!20), (L?a, L?b)
```

Nested par: two sends in parallel matched by two receives in
parallel. All four branches must interleave. **Expected**: a and b
are 10 and 20 (in some order). **Actual**: a=0, b=0.

## Proposed Implementation Plan

### Phase 1: Fork-join scheduler for par

Replace `interp-par` with a function that:

1. Takes the shared env and list of branch bodies.
2. Creates a lightweight sub-sproc for each branch, all sharing
   the SAME env object.
3. Runs the existing round-robin scheduler (`step-sproc!` +
   `try-rendezvous!`) on the sub-sprocs.
4. When all branches complete: return `(done shared-env trace)`.
5. When all branches are blocked with no internal rendezvous:
   pick one external-facing blocked action and return
   `(blocked action env k)` where `k` resumes the scheduler.

### Phase 2: Continuation wrapping

The key challenge: when the par returns `(blocked ...)`, the
continuation must capture the ENTIRE scheduler state (all
sub-sprocs, their statuses, pending actions, continuations).

Approach: represent the scheduler state as a closure. When an
external block is resolved, the closure re-enters the scheduler
loop at the right point.

This is similar to how `make-loop-cont` and `make-seq-cont` wrap
nested blocking — the par needs a `make-par-cont` that wraps the
scheduler state.

### Phase 3: Nested par flattening

For `(L!1, L!2), (L?a, L?b)`, the outer par has 2 branches.
Each branch contains an inner par. Options:

**(a) Recursive**: each branch's inner par creates its own
sub-scheduler. The outer scheduler sees 2 branches; when one
blocks, it blocks the outer branch.

**(b) Flatten**: detect nested pars and flatten all leaf
statements into one scheduler run. `(L!1, L!2), (L?a, L?b)` →
4 branches: `L!1`, `L!2`, `L?a`, `L?b`.

Option (b) is simpler and handles more cases. Option (a) is more
modular but requires multi-level blocking propagation.

**Recommendation**: Start with (a) for correctness, optimize to
(b) if needed.

### Estimated complexity

- Phase 1: ~50 lines (reuse existing sproc/scheduler)
- Phase 2: ~30 lines (make-par-cont)
- Phase 3: ~20 lines (recursive par-in-par)
- Total: ~100 lines, touching only `interp-par` and adding helpers

### Risk

The main risk is shared-env mutation. If branch 1 writes to `x`
while branch 2 reads `x`, the result depends on interleaving
order. This is CORRECT CHP behavior (shared variables within a
process have interleaving semantics), but it makes testing
order-dependent. Tests should use channels (deterministic rendez-
vous) not shared variables for cross-branch communication.
