# Manual Delta: Blocking Operations and Procedure Restrictions

April 28, 2026

## 1. New Section: §12.XX Blocking Operations

Add a new section in Chapter 12 (CHP Statements), after the
existing statement descriptions.

### New text:

**§12.XX Blocking Operations**

A *blocking operation* is any operation that may suspend the
executing process until an external condition is satisfied.
The blocking operations in CHP-3 are:

1. **Send** (`R!e`) — suspends if the channel is not ready
   (the receiver has not yet reached its corresponding receive).

2. **Receive** (`L?v`) — suspends if the sender has not yet
   sent a value on the corresponding channel.

3. **Receive expression** (`L?`) — suspends under the same
   conditions as receive.

4. **Selection with no true guard** (`[ g1 -> S1 [] g2 -> S2 ]`)
   — suspends until at least one guard becomes true.  (If the
   selection has an `else` clause, it cannot block.)

5. **Wait** (`wait(n)`) — pauses the executing process for
   `n` units of simulation time.  Other processes continue
   executing during the pause.

6. **Parallel composition** (`S1, S2`) — each branch may
   suspend independently on channel operations.  The parallel
   statement completes when all branches have completed.

The following operations are explicitly **not blocking**:

- **Probe** (`#L`, `#R`) — returns immediately with `true`
  or `false`.  Does not suspend.
- **Assignment** — pure computation, never suspends.
- **Sequential composition** — does not itself suspend
  (though its constituent statements may).
- **Repetition** (`*[ g -> S ]`) — exits when no guard is
  true; does not suspend.  (But the body `S` may contain
  blocking operations.)

## 2. New Section: §12.YY Wait Statement

Add after the existing statement descriptions, before or
after the blocking operations section.

### New text:

**§12.YY Wait Statement**

```
wait(n)
```

where `n` is a non-negative integer expression.

The `wait` statement pauses the executing process for `n`
units of simulation time.  During the pause, other processes
continue executing.  After `n` time units have elapsed, the
process resumes.

`wait(0)` yields to the scheduler without advancing
simulation time.

`wait` is a blocking operation.  It may not appear in
procedures (§10.1).

Following FCSP [1] §2.10.

## 3. Update §10.1 Procedures: Restrictions

**Current text** (approximately lines 1700-1710):
Procedures are pure computation.

**Add after the existing description:**

Procedures may not contain any blocking operation (§12.XX),
directly or transitively.  Specifically, a procedure body
may not contain:

- Send or receive (including receive expressions)
- Probe
- Wait
- Parallel composition
- Task calls

A selection statement inside a procedure is permitted.
However, if no guard is true at the point of execution,
it is a **fatal runtime error** (not a suspension).  The
implementation aborts with an error message.  In a task or
process body, the same situation causes suspension; in a
procedure, there is no scheduler to yield to.

This restriction is what enables procedures to compile to
native M3 `PROCEDURE` calls on the runtime stack.  The CHP
scheduler's yield/resume mechanism does not cross M3 stack
frames.

The elaborator enforces these restrictions statically
(`check-proc-body-blocking!` in `elab-typecheck.scm`).

## 4. Update §10.2 Tasks

**Add to the existing task description:**

Tasks may contain any CHP statement, including all blocking
operations.  This is the distinction between tasks and
procedures: tasks interact with the scheduler, procedures
do not.

Tasks are always inlined at the call site.  This is a
requirement of the compilation model — the CHP scheduler's
yield/resume mechanism requires the task body to execute in
the caller's coroutine context.

## 5. §13.17 Built-in Functions: Add wait and simtime

**Add to the built-in functions table:**

| Function | Description |
|----------|-------------|
| `wait(n)` | Pause process for `n` simulation time units |
| `simtime()` | Current simulation time (integer) |

`simtime()` is already listed.  `wait` must be added.

## 6. Probe Restriction in Procedures

**Add to §10.1 restrictions:**

Although probe (`#L`, `#R`) is non-blocking, it is forbidden
in procedures.  Probe observes the state of concurrent channel
communication, making the procedure's result dependent on
scheduler state.  This violates the "pure computation"
property of procedures.

## Summary of Procedure Restrictions

A procedure body may contain ONLY:

- Assignment (`:=`)
- Sequential composition (`;`)
- Selection (`[ g -> S ]`, `#[ g -> S ]`) — fatal error if no guard true
- Repetition (`*[ g -> S ]`, `*[ S ]`)
- Local variable and constant declarations
- Procedure calls (not task calls)
- Expressions (arithmetic, comparison, bitwise, field access, array access)
- `print` (for debugging)
- `assert` (for verification)
- `skip`

A procedure body may NOT contain:

- Send (`!`)
- Receive (`?`) or receive expression
- Probe (`#`)
- Wait
- Parallel composition (`,`)
- Task calls
