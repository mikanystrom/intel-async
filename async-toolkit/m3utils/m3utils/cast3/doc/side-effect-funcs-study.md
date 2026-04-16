# Design Study — Side-Effecting Functions vs Procedure/Task Split

**Date:** April 16, 2026
**Author:** Agent B
**Task:** T6 — analyze CHP-3's split of FCSP functions into pure
procedures and side-effecting tasks

## Executive Summary

CHP-3 splits FCSP's single `function` construct into two distinct
forms: pure `procedure` and side-effecting `task`.  This loses some
ergonomics (no `R!helper(x)` if `helper` does channel ops) but gains
clearer compilation semantics (procedures are recursive and
elaboration-time evaluable; tasks inline and may block).
**Recommendation: keep the current split.**  The expressiveness loss
is small in practice; the principle is sound; opening side-effects to
arbitrary expression positions invites subtle bugs.

---

## 1. FCSP's model

### Syntax (csp.tex §sec:functions)

```
function F (formal_0 ; ...; formal_n-1) : R = ( body );
```

A single `function` construct.  Body is an arbitrary statement.
Result returned by assigning to the function's own name (Pascal
convention).  Omitting `: R` gives a "proper procedure" (no return
value).  Parameter modes `-` (in), `+` (out), `+-` (in-out).

### What FCSP functions can do

The body is an *arbitrary statement* — there is no syntactic
restriction.  In particular, FCSP functions may:

- Read and write local variables.
- Call other functions (recursively).
- **Send and receive on channels** (the body is a CHP statement).
- **Probe channels** (`#L` in expression position).
- Print, assert.
- Mutate `+`/`+-` parameters.

### Real FCSP examples

**Pure arithmetic** (most common):
```
function sign_ext16(int -x) : int = (
  [ x >= 0x8000 -> sign_ext16 = (x | 0xFFFF0000) & 0xFFFFFFFF
  [] else -> sign_ext16 = x
  ]
);
```
(`csp/mips/mips_seq.csp` — six pure arithmetic helpers; no channel
ops.)

**Probe in function** (`csp/src/tests/select_p.scm`):
```
function f(int -i) : bool = ( f = #L[i] );
```
Used in selection guards: `*[ [ f(0) -> L[0]?x : f(1) -> L[1]?x ] ]`.

**Print + arithmetic** (`csp/src/tests/functions_p00.scm`):
```
function f(int -x; int -y) : int = (
  print(x & y);
  f = 1
);
```
`f` returns 1 every time but as a side effect prints.

**Builtin with side effect:** `time()` returns walltime — pure-looking
signature, side-effecting implementation.

**`print()`/`assert()`** are FCSP functions, not statements.

---

## 2. CHP-3's split

### `procedure` — pure (cast3-manual.tex ch:procs)

```
procedure min(a : -nat; b : -nat) : nat =
begin
  [ a <= b -> min := a
  : a > b  -> min := b
  ]
end;
```

Constraints:
- **No port access** (no send, receive, probe).
- May recurse.
- **Evaluable at elaboration time** (callable in `const` exprs).
- Compiles to a Modula-3 `PROCEDURE` on the runtime stack.

### `task` — side-effecting (cast3-manual.tex §848)

```
task drain(L : -nat[8]; count : +nat) =
begin
  count := 0;
  *[ #L -> var x : nat[8]; L?x; count := count + 1 ]
end;
```

Constraints:
- **Can access ports** (send, receive, probe).
- **Cannot recurse.**
- **Not elaboration-time evaluable.**
- Inlines at the call site (FCSP-style).
- Output via `+`/`+-` parameters, **not** a return value.

### What's missing in CHP-3

A **task with a return value** — i.e., something callable in
expression position that may also do channel ops.  CHP-3's tasks
return via out-parameters only; they are STATEMENT-only.

### Reasoning per the manual

> "FCSP's single function construct mixes two distinct call styles:
>  tail-call inlining (for short computations) and direct compilation
>  (for non-blocking helpers).  Splitting them gives the compiler
>  clearer compilation choices and the programmer clearer intent.
>  Procedures compile to Modula-3 `PROCEDURE` on the runtime stack;
>  tasks inline at the call site (FCSP-style)."  (cast3-manual.tex
>  lines 149–155)

---

## 3. What's lost (vs FCSP)

### A. Side-effecting calls in expression position

FCSP:
```
R!f(L?x)              -- recv x from L, call f(x), send result on R
R!(probe(L) ? 1 : 0)  -- can compose probe with arithmetic
y := time() + delta   -- expression with side effect
```

CHP-3 must split:
```
L?x;
var v : nat;
v := f(x);     -- if f is pure
R!v
```
or, for true side-effecting helpers, refactor into a task:
```
task f(in : -nat[8]; out : +nat[8]) = begin out := in + 1 end;
var v : nat;
f(x, v);
R!v
```

### B. Print and assert as expressions

FCSP allows `if (a > b) -> print(a)` and treats `print` as a function
(returns nothing, side-effect printing).  CHP-3 has `print` as a
**statement** only — fine for most cases, but disallows
`R!{print(x); x + 1}` patterns.

In practice CHP-3's choice is cleaner: print is always a discrete
action, never embedded in evaluation order ambiguity.

### C. Probe-in-function

FCSP's idiom:
```
function ready(int -i) : bool = ( ready = #L[i] );
*[ [ ready(0) -> L[0]?x : ready(1) -> L[1]?x ] ]
```

CHP-3 must inline the probe at every guard:
```
*[ [ #L[0] -> L[0]?x : #L[1] -> L[1]?x ] ]
```

This is fine for a few channels but does not scale parametrically.
A symbolic helper would require port arrays + generic guards,
both separate features.

### D. Source-code portability

FCSP code that uses side-effecting functions cannot be textually
ported to CHP-3.  Each call site must be analyzed: pure → procedure;
side-effecting → task with extra statement.  The `csp/src/tests/`
corpus has dozens of files that would need rewrites.

---

## 4. What's gained

### A. Compiler clarity

**Procedures** compile to ordinary stack-frame `PROCEDURE` calls in
M3.  They can be recursive without bound, can be evaluated at
elaboration time (`const LIMIT = min(100, 255)`), and have
straightforward register-allocation models.

**Tasks** inline at the call site.  They cannot recurse (would
require infinite inlining).  They may block on channel ops.  This
matches FCSP's actual implementation strategy for functions: cspc
inlines functions at every call site and disallows recursion in
practice (the FCSP manual permits recursion textually but cspc
does not implement stack-frame call/return for functions).

The CHP-3 split makes this implementation distinction *visible in
the source*: a programmer reading `procedure foo(...)` knows it
has a stack frame and can recurse; reading `task bar(...)` knows it
inlines and may block.

### B. Mutual exclusion of effects

A `procedure` is guaranteed pure (modulo `+`/`+-` params).  A pure
function model enables:
- Constant folding across call boundaries.
- Inlining without ordering concerns.
- Trivial proof obligations (no I/O effects to track).
- Elaboration-time computation (`const LIMIT = min(100, 255)`).

In FCSP, the elaboration-time computability of a function depends on
its body — the compiler must analyze whether any I/O happens
transitively.  In CHP-3, it's stated in the keyword.

### C. Verification benefits

For the formal-verification work (Lean extraction):
- Procedures map directly to mathematical functions (no I/O monad).
- Tasks need an effects model (CSP traces).
- Splitting makes the extracted spec cleaner.

### D. Recursive procedure depth

Procedures may recurse.  This enables:
```
procedure log2(n : -nat) : nat =
begin
  [ n <= 1 -> log2 := 0
  : n > 1  -> log2 := 1 + log2(n / 2)
  ]
end;
```
FCSP technically allows recursion, but cspc inlines functions and
hits inlining-limit errors on real recursion.  CHP-3's procedures
can use a runtime call stack.

### E. Hardware synthesis hint

For RTL synthesis, **task** ≈ "inline this datapath at every call";
**procedure** ≈ "synthesize as a shared module, time-multiplexed
across callers."  The keyword is a synthesis directive.

---

## 5. Real designs that need a single function with both

Survey of `csp/src/tests/` and `csp/mips/`:

| Pattern | Count in FCSP corpus | CHP-3 fix |
|---|---|---|
| Pure arithmetic helpers (sign_ext, abs, max, etc.) | dominant | `procedure` (1:1) |
| Probe wrapped in helper (`f(i) = #L[i]`) | 2 tests | inline probe, or task with out-param |
| Print + arithmetic (logging helpers) | several test files | split: pure proc + separate `print()` stmt |
| Mutating `+`/`+-` params (no I/O) | common | `procedure` (works fine) |
| **Send/recv inside a function returning a value** | **0 found** | n/a — FCSP allows it but no real code uses it |

**Key finding:** in the FCSP corpus I surveyed, NO real design has a
function body that does send/receive AND returns a value used as an
expression.  Pure arithmetic dominates.  The exceptions (probe,
print) are easily handled by the CHP-3 split.

The hypothetical use case ("a single function with both arithmetic
and channel ops") *exists in the language* but is *not used in
practice*.  The split is therefore mostly a documentation /
discipline change with little real expressiveness loss.

---

## 6. Options analyzed

### Option 1 — Keep the current split (status quo)

**Pros:**
- Principled, matches actual cspc inlining behavior.
- Clear synthesis intent.
- Pure-procedure abstraction is valuable for verification.
- Real designs don't need merged form.

**Cons:**
- Probe-in-function pattern requires inlining or a task.
- FCSP source code with side-effecting functions cannot be
  textually ported.
- Slightly more verbose for "function returning a probe value".

### Option 2 — Allow side-effecting procedures (drop the distinction)

**Pros:**
- Full FCSP source compatibility.
- One construct, less to learn.
- Allows `R!helper(x)` where `helper` does I/O.

**Cons:**
- Compiler must analyze every procedure body to decide
  inlining/recursion/elaboration.
- Verification harder: every "procedure" potentially has effects.
- Surprises: `const LIMIT = min(100, 255)` may suddenly fail if
  someone adds a `print` to `min`.
- Loses the synthesis hint — compiler must guess inline vs shared.
- Reverts CHP-3's documented design improvement (manual line 144).

### Option 3 — Unify under FCSP's `function`, keep `procedure`/`task`
as compiler annotations

**Pros:**
- One source-level construct.
- Programmer can hint with annotations.

**Cons:**
- Semantics depend on annotation, not body.  Confusing.
- Same verification problems as Option 2 if annotation is wrong.
- New keyword (`function`) joins the language.

### Option 4 — Allow tasks to return values (closest to FCSP)

A task that returns a value would be callable in expression position
and could do channel ops.

**Pros:**
- Recovers the FCSP convenience without giving up the
  procedure/task distinction.
- Pure procedures remain pure (verification, elaboration unchanged).
- Side-effecting helpers usable in expression position.

**Cons:**
- Expression-with-side-effects breaks evaluation order reasoning.
  `R!(task1() + task2())` — which task runs first?
- Non-recursive constraint must apply: a task in expression position
  cannot transitively call itself.
- Inlining a value-returning task into an expression is more
  complex than inlining as a statement (need a temp).

### Option 5 — Add `function` as a third form (function-procedure with
restricted effects)

A `function` that may probe (read-only port access) but not send/
receive.  Returns a value.  Inlines.

**Pros:**
- Captures the `f(i) = #L[i]` idiom common in FCSP.
- Clear semantics: read-only, value-returning, inlined.
- Doesn't compromise procedure purity or task discipline.

**Cons:**
- Three forms to learn.
- Probe is the only side effect this enables — narrow benefit.
- Overlaps with task; programmer must choose.

---

## 7. Recommendation: keep the current split

CHP-3's `procedure` + `task` split (Option 1) is the right design.
The reasons:

1. **The expressiveness loss is small in practice.**  The FCSP
   corpus shows pure functions dominate; side-effecting functions
   are rare and the few that exist (`probe` wrapper, `print`+
   arithmetic) have natural CHP-3 idioms.

2. **The compiler clarity gain is real.**  Procedures get a stack
   frame and elaboration-time evaluation; tasks inline.  These are
   the ACTUAL implementation strategies; making them explicit at
   the source level is helpful.

3. **Verification cost is reduced.**  Pure procedures extract to
   pure Lean functions; tasks extract to CSP processes.  Mixing
   them would force every helper to be modeled with effects.

4. **Hardware synthesis benefits.**  Task = inline-everywhere;
   procedure = shared-module.  The keyword is a synthesis directive.

5. **The patterns it disallows are anti-patterns.**  Embedding
   channel ops inside expression evaluation introduces order-of-
   evaluation bugs (`R!(L?x + L?y)` — which `L?` runs first?).
   FCSP allows this; CHP-3 forbids it.  This is a feature, not a
   bug.

6. **Migration is bounded.**  Each FCSP function maps to either
   `procedure` (most cases) or `task` (rare).  The split is
   mechanical.

### What to clarify in the manual

The current manual is precise but a few points would help users
porting FCSP code:

1. Add a "Migration table" near §procedures explaining how to map
   each FCSP function pattern:
   - Pure → `procedure` (no body changes)
   - With probe in expr → inline at call site OR task with out-param
   - With print + value → procedure for the value, separate `print`
     statement
   - With send/recv → task with out-param (call site adds a temp)

2. Document that `print` and `assert` are statements in CHP-3,
   not expressions.

3. Add an example of a task with `+` out-parameter being used
   in a sequence (probably already there but worth checking).

### When to revisit

If a real CHP-3 design surfaces a pattern that genuinely needs
side-effecting expressions, consider Option 4 (value-returning
tasks) as a targeted extension.  Don't pre-emptively add
flexibility that current designs don't need.

### What NOT to do

- **Don't unify.**  Reverting to a single `function` construct
  loses verification clarity and synthesis hints.
- **Don't add a third form casually.**  Each new form is one more
  thing for users to learn; the bar should be a documented real-
  world need.
- **Don't allow procedures to have side effects.**  This silently
  breaks `const`-expression evaluation and verification.

---

## 8. Out of scope

This study addresses the FUNCTION DECLARATION model.  Not addressed:

- Recursion implementation in procedures (already specified).
- Compiler choice between inlining and stack-frame call (already
  specified: tasks inline, procedures get a frame).
- Cross-module function calls (separate study).
- Higher-order functions (CHP-3 doesn't have them; FCSP doesn't
  either).

---

## 9. Related

- `cast3/doc/recv-syntax-study.md` — analyzes the `recv(L)`/`peek(L)`
  vs FCSP postfix `?`.  Related because both deal with the
  expression vs statement boundary for I/O.
- `cast3/doc/fcsp-chp3-gap-types.md` — type-system delta study.
  Procedures/tasks split is mentioned briefly there.
- `cast3/doc/chp-style-guide.tex` — encourages factoring
  repetitive logic into procedures (section 3, "factor into
  procedures").
