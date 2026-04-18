# Review: Control Flow — CHP-3 vs FCSP

**Date:** April 17, 2026
**Author:** Agent B
**Scope:** Selection, repetition, composition, counted loops,
conditional expression, guard semantics, deadlock.

---

## Gap 1: Guard evaluation order — documented in CHP-3

**FCSP says** (§guards): "The order in which the guards are
evaluated is indeterminate, and the number of times that the guards
are evaluated is also indeterminate, but if command S_i executes,
the guard G_i has been evaluated at least once, and this evaluation
has taken place before the evaluation of S_i has begun."

**CHP-3 says**: Same verbatim (line ~1095): "The order in which
guards are evaluated is indeterminate..."

**Proposed fix**: None — matches FCSP.

---

## Gap 2: No-guard-true behavior

**FCSP says**: "Activation of a selection statement without an else
in a state where none of G_0..G_n-1 holds and the implementation
is able to detect that none of G_0..G_n-1 can ever hold (e.g.,
because they refer only to local variables of the process
containing the statement) may be treated by the implementation as
an error."  Otherwise: "execution is suspended until at least one
G_i is true."

**CHP-3 says**: "Execution suspends until at least one G_i is
true."  Triage M9 confirms: lift the "implementation may treat as
error" clause from FCSP.

**Proposed fix**: Add the FCSP caveat: "If the implementation can
detect that no guard will ever become true (e.g., guards reference
only local variables), it may treat this as a checked runtime
error."

---

## Gap 3: Nondeterministic fairness

**FCSP says**: No fairness guarantee.  "The implementation is
permitted to use a more expensive implementation for
nondeterministic than for deterministic selections."  No statement
about which guard is chosen when multiple are true.

**CHP-3 says**: "No fairness guarantee.  When multiple guards are
true in a nondeterministic selection or repetition, the
implementation may always choose the same guard."

**Proposed fix**: None — CHP-3 documents this explicitly.  Matches
FCSP.

---

## Gap 4: Repetition termination

**FCSP says**: "When the repetition statement is activated, it
amounts to the execution of skip if no G_i is true; otherwise an
arbitrary S_j for which G_j is true is executed, after which the
repetition statement is repeated."

**CHP-3 says**: "If no G_i is true, the repetition is equivalent
to skip (the loop terminates)."

**Proposed fix**: None — matches FCSP.

---

## Gap 5: Parallel composition precedence

**FCSP says**: "Syntactically, , binds tighter than ;."

**CHP-3 says**: "Comma binds tighter than semicolon:
`S0; S1, S2; S3` means 'first S0, then S1 and S2 in parallel,
then S3.'"

**Proposed fix**: None — matches FCSP with an added example.

---

## Gap 6: Parallel error propagation

**FCSP says**: "If either of S1 or S2 loops forever, the other
statement still executes.  If either of S1 or S2 terminates with a
runtime error, the implementation is allowed to terminate the
execution of the other statement."

**CHP-3 says**: "If one branch loops forever, the others still
execute.  If one branch aborts, the implementation may terminate
the others."

**Proposed fix**: None — matches FCSP.

---

## Gap 7: Counted loop range forms

**FCSP says**: "Range is an integer range Lo .. Hi or an integer
value N, which is interpreted identically to 0 .. N - 1."  "Lo
and Hi need not be compile-time constants."

**CHP-3 says**: Only the `N` form shown (`<i : N : body>`).
No explicit `Lo..Hi` form documented.  States: "N evaluated once
at entry; N need not be elaboration-time constant."

**Proposed fix**: Document both range forms: `<i : N : body>`
(equivalent to `0..N-1`) and `<i : Lo..Hi : body>`.  Note that
the grammar already accepts `<i : range : body>` where range is
`Lo..Hi` or `N`.

---

## Gap 8: Counted parallel loop N constant

**FCSP says**: "an implementation is allowed to require that Lo and
Hi be compile-time constants when Op is ,."

**CHP-3 says**: "N must be elaboration-time constant."

**Proposed fix**: None — CHP-3 is more restrictive (mandatory, not
optional), which is correct for hardware synthesis.

---

## Gap 9: Deadlock definition

**FCSP says**: "A deadlock is a state in which some number of
processes are permanently blocked from making progress."
"An implementation is permitted but not required to treat a deadlock
as a runtime error.  If an implementation is able to detect a
partial deadlock, that is, a deadlock involving only a subset of
processes, it should offer an option not to treat such a deadlock
as an error."

**CHP-3 says**: Not mentioned.

**Proposed fix**: Add FCSP's deadlock definition and handling rules.
This is important for simulation — the CSP scheduler detects
deadlocks.

---

## Gap 10: Statement outcomes

**FCSP says** (§statements): A statement either (a) terminates
normally, (b) causes a checked runtime error, or (c) loops forever.

**CHP-3 says**: Not explicitly stated as a formal rule.  Triage
M11 confirms: "Lift from FCSP."

**Proposed fix**: Add: "Every statement activation has one of three
outcomes: normal termination, checked runtime error, or
non-termination (infinite loop)."

---

## Gap 11: Sequential composition error propagation

**FCSP says**: "S1; S2 ... executes S1, and then if the outcome is
normal, executes S2.  If the outcome of S1 is other than
terminating normally, S2 is ignored."

**CHP-3 says**: "Semicolons separate statements executing in
sequence."  No mention of what happens if the first statement
errors.

**Proposed fix**: Add: "If S1 terminates with a runtime error or
loops forever, S2 is not executed."

---

## Gap 12: Simple if statement (#[...])

**FCSP says**: "#[ G0 -> S0 [] G1 -> S1 ]" — "when activated, an
arbitrary Sj for which Gj is true is executed.  If no Gj is true,
the simple if is equivalent to skip."  "An else clause is not
permitted in the simple if statement."

**CHP-3 says**: #[ documented in grammar (`simple_if` production).
No narrative documentation of semantics (falls through to skip
when no guard is true).

**Proposed fix**: Add: "The simple-if `#[ G0 -> S0 [] G1 -> S1 ]`
is equivalent to `[ G0 -> S0 [] G1 -> S1 [] else -> skip ]`.
No `else` clause is permitted."

---

## Gap 13: `else` semantics in nondeterministic selection

**FCSP says**: "`else` is interpreted as the expression
!G_0 & !G_1 & ... & !G_n-1."

**CHP-3 says**: Same.

**Proposed fix**: None — matches.

---

## Gap 14: Shorthand `[G]`

**FCSP says**: "`[ G ]` is short for `[ G -> skip ]` and hence
means 'wait until G holds.'"

**CHP-3 says**: Not mentioned.

**Proposed fix**: Add: "`[ G ]` is shorthand for `[ G -> skip ]`
— wait until G is true."

---

## Gap 15: Assignment semantics (overlapping subarrays)

**FCSP says**: "v is always evaluated before e, and v is updated
after e is evaluated.  In particular, if v and e are overlapping
subarrays, the assignment is performed in such a way that no
element is used as a target before it is used as a source."

**CHP-3 says**: Not mentioned (triage §2 confirms: "Overlapping
subarray assignment behaves as if a temporary copy is made").

**Proposed fix**: Add FCSP's evaluation-order and overlapping-
subarray rules to the assignment section.

---

## Gap 16: Assignment-by-operation shorthands

**FCSP says**: `+=`, `-=`, `*=`, `/=`, `%=`, `&=`, `|=`, `^=`,
`<<=`, `>>=` — "equivalent to v = v Op e with the exception that
v is evaluated only once."

**CHP-3 says**: `+=`, `-=` shown in the grammar (`plus_assign`,
`minus_assign`, etc.).  No narrative documentation.

**Proposed fix**: Add: "CHP-3 supports compound assignment operators
`+=`, `-=`, `*=`, `/=`, `%=`, `&=`, `|=`, `^=`, `<<=`, `>>=`.
Each is equivalent to `v := v op e` except that `v` is evaluated
only once."

---

## Gap 17: Conditional expression — CHP-3 addition

**FCSP says**: No conditional expression.  FCSP has `choose(bool,
x, y)` as a function (line 2171).

**CHP-3 says**: `<? guard -> e1 : else -> e2 >` — bracketed
conditional.  Documented as a primary expression.

**Proposed fix**: None — documented.  Could add a note: "FCSP uses
`choose(cond, then, else)` instead; CHP-3's bracketed form is a
syntactic convenience that compiles to the same `choose` intrinsic."

---

## Gap 18: Abort vs error keyword

**FCSP says**: The keyword is `error`: "The abortion statement
`error` when activated in any state, causes a checked runtime error
and does not terminate.  (It is called `abort` in most other
languages.)"

**CHP-3 says**: The keyword is `abort`.

**Proposed fix**: None — intentional rename (CHP-3 uses `abort`
which is more widely understood).  Add a note: "FCSP uses `error`
for the same construct."

---

## Gap 19: Send/receive slack constraint

**FCSP says**: "The sender and receiver processes will be suspended
if a send or receive action would violate this constraint" (where
slack Σ limits cS - cR ≤ Σ).

**CHP-3 says**: Blocking documented ("sender or receiver is
suspended until the other end is ready").  No mention of slack
constraint semantics (cS, cR, Σ).

**Proposed fix**: Add: "Each channel has a slack Σ ≥ 0 limiting
how far ahead the sender may run.  The sender blocks if
cS - cR > Σ.  A channel with Σ = 0 requires strict rendezvous
(sender and receiver must synchronize simultaneously).
Default slack is 1."

---

## Summary

| # | Topic | Status |
|---|-------|--------|
| 1 | Guard evaluation order | OK (matches FCSP) |
| 2 | No-guard-true error | Add FCSP caveat |
| 3 | Nondeterministic fairness | OK (documented) |
| 4 | Repetition termination | OK |
| 5 | Parallel precedence | OK |
| 6 | Parallel error propagation | OK |
| 7 | Counted loop range forms | **Add Lo..Hi form** |
| 8 | Parallel loop N constant | OK (more restrictive) |
| 9 | Deadlock definition | **Missing** |
| 10 | Statement outcomes | **Missing** |
| 11 | Sequential error propagation | **Missing** |
| 12 | Simple-if narrative | **Missing** |
| 13 | Else in nondet | OK |
| 14 | Shorthand [G] | **Missing** |
| 15 | Assignment overlap | **Missing** |
| 16 | Compound assignments | **Missing** (grammar only) |
| 17 | Conditional expression | OK (CHP-3 addition) |
| 18 | Abort vs error | OK (intentional) |
| 19 | Slack constraint | **Missing** |

**6 items OK, 9 items need content, 4 need small notes.**
