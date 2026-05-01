# LRM Delta: Function Return Values Must Be Consumed

**Issue:** mikanystrom/async-toolkit-private#6
**Date:** 2026-04-30

## Change

Add a semantic rule: if a callable unit has a return type (i.e., it
is a *function procedure*, not a *proper procedure*), its return
value must be assigned to a variable at the call site.  Calling a
function as a bare statement is a fatal semantic error.

Proper procedures (those with no return type) may be called as
statements.

## Rationale

An unconsumed return value is almost certainly a programming error
and should be caught statically.  But sometimes a function is called
for its side effects and the return value is genuinely unneeded.
The language must provide an explicit discard mechanism so the
programmer can express this intent.

`_ := f(x)` serves this role: it says "I have consumed the return
value; I am discarding it deliberately."  This is M3's `EVAL`
expressed as an assignment.  It is explicit and visible in the
source, not silent.

This adds a fourth legal context for underscore.  The existing
three (`R!_`, `x := _`, `L?_`) all relate to nondeterminism.
The fourth (`_ := expr`) relates to explicit discard.  The two
concepts are distinct but the syntax is consistent: underscore
means "I don't care about this value."

This is consistent with the principle that all semantic errors are
fatal: no warnings, no silent continuation.

## Where to add in the manual

### Section on procedures (Chapter 12, "Procedures")

Add after the description of proper procedures vs function
procedures:

> **Return value consumption.**  A function procedure (one with a
> return type) must have its return value assigned at every call
> site.  Calling a function as a bare statement is a semantic error.
> To call a function for side effects and discard the return value,
> use `_ :=`:
>
> ```
> procedure double(-x : nat[8]) : nat[8] = ...
> procedure log(-msg : string) = ...
>
> double(42);         (* ERROR: return value not consumed *)
> var y : nat[8];
> y := double(42);    (* OK: return value assigned *)
> _ := double(42);    (* OK: return value explicitly discarded *)
> log("hello");       (* OK: proper procedure, no return value *)
> ```
>
> Proper procedures (those without a return type) may be called as
> statements.

### Section on underscore `_`

The existing text lists three legal contexts for `_`.  Add the
fourth:

> `_` (underscore) is legal in four contexts:
>
> - As a standalone send value: `R!_` sends an arbitrary
>   (nondeterministic) value of the channel's type.
> - As a standalone assignment target for nondeterminism:
>   `x := _` where `x` has a finite type.
> - As a receive discard: `L?_` discards the received value.
> - As a discard assignment: `_ := expr` evaluates `expr` and
>   discards the result.  This is the only way to call a function
>   procedure as a statement without consuming its return value.

### Section on expressions vs statements

If there is discussion of expression statements or call statements,
add a cross-reference: "See Section 12 for the rule that function
return values must be consumed."

### BNF

Add `_` as a legal assignment target in the assignment production.
The elaborator distinguishes `x := _` (nondeterministic assignment,
existing) from `_ := expr` (discard, new) by checking which side
the underscore appears on.

## Elaborator implementation note

The check belongs in the elaborator during semantic analysis.  When
a `call` or `call-qualified` node appears in statement position:

1. Look up the callee's return type.
2. If the return type is non-void (function procedure), emit a
   fatal error: "return value of *name* must be consumed.
   Use `_ := name(...)` to discard explicitly."
3. If the return type is void (proper procedure), proceed.

For `_ := expr`:

1. The parser accepts `_` as an assignment LHS.
2. The elaborator checks that the RHS is a function call (not an
   arbitrary expression --- `_ := 42` is pointless and should be
   rejected, or at minimum warned).
3. The compiled code evaluates the RHS for side effects and
   discards the result.

This check should fire before the code reaches the cspc pipeline.
