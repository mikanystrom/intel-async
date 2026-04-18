# Review: CHP-3 Manual Statements vs FCSP Manual

Date: April 17, 2026.
Agent: C.

Comparison of every statement feature in FCSP (`csp/doc/csp/csp.tex`)
against the CHP-3 manual (`cast3/doc/cast3-manual.tex`).

---

## Gap 1: Assignment — evaluation order and overlap semantics
**FCSP says** (lines 1074–1084): "v is always evaluated before e, and
v is updated after e is evaluated.  In particular, if v and e are
overlapping subarrays, the assignment is performed in such a way that
no element is used as a target before it is used as a source."
**CHP-3 says**: Documents `:=` operator and lvalue forms (variable,
field, array, bit-range).  Does not state evaluation order or
overlapping-subarray semantics.
**Proposed fix**: Add a paragraph after the assignment operator
documentation: "The lvalue is evaluated before the expression.
If lvalue and expression designate overlapping array regions,
the assignment behaves as if a temporary copy is made."

## Gap 2: Send — type checking and assignability
**FCSP says** (lines 1419–1433): "e is an expression assignable to a
variable of type int(W)" — explicitly ties send type to the channel
width W and references the expression-assignment rules (§expr-ass).
**CHP-3 says** (line 1647): "Both block until the other end is ready
(rendezvous)."  Two lines.  No mention of type checking, channel
width, or what happens with type-mismatched sends.
**Proposed fix**: Add: "The expression e must be assignable to a
variable of the channel's element type.  If e's type does not match,
the elaborator reports a type error."

## Gap 3: Receive — type checking and assignability
**FCSP says** (lines 1436–1452): "v is a writable designator
assignable from an expression of type int(W)."
**CHP-3 says**: Same two-line treatment as send.  No type checking
details.
**Proposed fix**: Add: "The target v must be a writable designator
whose type matches the channel's element type."

## Gap 4: Parallel composition — independence rules
**FCSP says** (lines 1240–1256): Detailed semantics including: "S1
and S2 may be interleaved in some arbitrary way, or even executed
entirely in parallel.  If either loops forever, the other still
executes.  If either terminates with a runtime error, the
implementation is allowed to terminate the other."  Also:
"Syntactically, `,` binds tighter than `;`."
**CHP-3 says** (line ~1675): "Commas separate statements executing in
parallel.  All branches must complete before the parallel group
completes."  Three lines.  No mention of interleaving semantics,
error propagation, or binding precedence relative to `;`.
**Proposed fix**: Add a subsection expanding parallel composition:
"The implementation may execute branches in any interleaving or truly
in parallel.  If one branch loops forever, the others still execute.
If one branch aborts, the implementation may terminate others.
Comma binds tighter than semicolon: `A; B, C; D` means
`A; (B, C); D`."

## Gap 5: Parallel composition — shared variable restrictions
**FCSP says**: Does not explicitly restrict shared variables in
parallel branches (the node-port mechanism handles shared state).
**CHP-3 says** (lines 1441–1495): Has a `shared` keyword for
inter-process variables with direction markers.  This is a CHP-3
extension beyond FCSP.
**Proposed fix**: None — CHP-3 is MORE detailed here.  Document
that `shared` is a CHP-3 extension not in FCSP.

## Gap 6: Selection — what happens when no guard is true
**FCSP says** (lines 1290–1307): "execution is suspended until at
least one G_i is true."  If no else clause and the implementation can
detect no guard will ever become true (e.g., guards reference only
local variables), "may be treated by the implementation as an error."
**CHP-3 says** (line ~1704): "Execution suspends until at least one
G_i is true."  One sentence.  Does not discuss the error case or
the local-variable detection heuristic.
**Proposed fix**: Add: "If no `else` is present and no guard can ever
become true (e.g., all guards reference only local variables whose
values are known), the implementation may report a static error."

## Gap 7: Selection — guard evaluation order
**FCSP says** (lines 1353–1358): "The order in which the guards are
evaluated is indeterminate, and the number of times that the guards
are evaluated is also indeterminate, but if command S_i executes, the
guard G_i has been evaluated at least once, and this evaluation has
taken place before the evaluation of S_i has begun."
**CHP-3 says**: Not mentioned.
**Proposed fix**: Add a paragraph on guard evaluation: "The order and
number of guard evaluations is indeterminate.  The only guarantee is
that if S_i executes, G_i was true on at least one evaluation that
preceded S_i's execution."

## Gap 8: Nondeterministic selection — fairness
**FCSP says** (lines 282–291, 341–350): The choice is
"nondeterministic and not determined by the syntactic order of the
guards."  No explicit fairness guarantee is stated.  The
implementation is "permitted to use a more expensive implementation
for nondeterministic than for deterministic selections."
**CHP-3 says** (lines 1761–1769): "the programmer guarantees that at
most one guard is true at any time" (deterministic) and "multiple
guards may be true simultaneously and the implementation may choose"
(nondeterministic).
**Proposed fix**: Add: "No fairness guarantee is provided for
nondeterministic selection.  An implementation may always choose the
same guard if multiple are true.  If fairness is needed, use explicit
turn-taking or arbitration."

## Gap 9: Repetition — termination semantics
**FCSP says** (lines 1328–1339): "amounts to the execution of skip if
no G_i is true."  `*[ S ]` is shorthand for `*[ true -> S ]` and
"means repeat S forever."
**CHP-3 says** (line ~1737): "If no G_i is true, the repetition is
equivalent to skip (the loop terminates)."  And `*[ S ]` is shorthand
for `*[ true -> S ]`.
**Proposed fix**: None — CHP-3 matches FCSP exactly here.

## Gap 10: Skip semantics
**FCSP says** (lines 1010–1016): "the no-op skip statement, when
activated in any state, terminates in the same state."
**CHP-3 says** (line ~1657): "Does nothing; completes immediately."
**Proposed fix**: None — functionally equivalent.  Could match FCSP's
phrasing: "terminates in the same state" is more precise than
"completes immediately."

## Gap 11: Variable scoping — block-level vs inline
**FCSP says** (lines 1481–1485): "Variables are declared anywhere in
the program body.  The program body is a scope, and a guarded command
is a scope."
**CHP-3 says** (lines 1598–1625): "Variables may be declared at point
of use, inside loop bodies."  Also documents block scoping with
`begin...end` and notes that "selections, repetitions, counted loops,
and parenthesized groups introduce scopes."
**Proposed fix**: None — CHP-3 is MORE detailed here (with M3-style
block scoping added beyond FCSP).

## Gap 12: Counted loops — loop range semantics
**FCSP says** (lines 1361–1389): Detailed: "Range is an integer range
Lo..Hi or an integer value N, which is interpreted identically to
0..N-1."  "Id takes on the constant int value of the index."
"The empty range is allowed and if present, the loop is equivalent to
skip."  "Lo and Hi need not be compile-time constants, but an
implementation is allowed to require that Lo and Hi be compile-time
constants when Op is `,`."
**CHP-3 says** (lines 1812–1840): Similar but briefer: "N evaluated
once at entry; i is read-only, scoped to body.  N=0 means zero
iterations.  N need not be elaboration-time constant."  Also: parallel
form requires constant N.
**Proposed fix**: Add that Lo..Hi form is allowed (not just N).
Add that the empty range produces `skip`.

## Gap 13: Probe — stability guarantees
**FCSP says** (lines 1894–1903): "#X is true if X is an input port
and the receive statement X?x would execute without blocking, or if X
is an output port and the send statement X!x would execute without
blocking."  No explicit stability guarantee.
**CHP-3 says** (lines 1993–2010): Documents probe and output-probe.
Adds: "On a slack-zero channel with no suspended receiver, probe
returns false."  More specific than FCSP about when probe is false.
**Proposed fix**: None — CHP-3 is MORE detailed.  Could add FCSP's
verbatim condition as a cross-reference.

## Gap 14: Channel slack — default value
**FCSP says** (lines 1401–1417): Defines the constraint
`0 ≤ cS - cR ≤ Σ` but does NOT specify a default value for Σ.
**CHP-3 says** (lines 708–713): "When omitted, slack defaults to 1.
`slack 0` makes the channel fully synchronous (rendezvous)."
**Proposed fix**: None — CHP-3 is more specific (explicit default).
Document that the default Σ=1 is a CHP-3 convention (matching cspc's
cspbuild.scm) not mandated by FCSP.

## Gap 15: Deadlock
**FCSP says** (lines 662–667): "A deadlock is a state in which some
number of processes are permanently blocked from making progress.
An implementation is permitted but not required to treat a deadlock
as a runtime error.  If an implementation is able to detect a
partial deadlock, it should offer an option not to treat such a
deadlock as an error."
**CHP-3 says**: Not mentioned.
**Proposed fix**: Add a section on deadlock: "Deadlock is a state
where processes are permanently blocked.  The simulator may report
deadlock as a runtime error.  Partial deadlock (only some processes
blocked) may be benign — the simulator should offer an option to
tolerate it."

## Gap 16: Divergence
**FCSP says**: Not explicitly addressed in the specification.
**CHP-3 says**: Not mentioned.
**Proposed fix**: None needed — neither manual addresses divergence.
If desired, add: "Divergence (unbounded internal computation with
no observable progress) is not detected by the language."

## Gap 17: Communication semantics — synchronous vs buffered
**FCSP says** (lines 325–357, 836–849): Channels are formally
6-tuples (S, P_S, R, P_R, W, Σ).  The default model is synchronous
rendezvous; buffering is controlled by slack Σ.
**CHP-3 says** (lines 693–714): Documents channel declarations with
optional `slack` annotation.  States: "slack 0 makes the channel
fully synchronous (rendezvous: sender and receiver must both be
ready)."
**Proposed fix**: Add the formal channel definition (6-tuple) as a
footnote or cross-reference: "A channel is formally a 6-tuple
(Sender, SenderPort, Receiver, ReceiverPort, Width, Slack).  See
FCSP manual §Channel."

## Gap 18: Statement outcomes
**FCSP says** (lines 1007–1008): "Executing a statement produces a
computation that can terminate (halt), cause a checked runtime
error, or loop forever."
**CHP-3 says**: Not stated explicitly.  `abort` is documented
separately.
**Proposed fix**: Add: "A CHP statement either terminates normally,
causes a runtime error (checked overflow, array bounds), or
loops forever.  The `abort` statement causes immediate abnormal
termination."

## Summary

| Area | FCSP detail | CHP-3 detail | Gap? |
|------|------------|-------------|------|
| Assignment eval order | Detailed | Missing | **YES** |
| Send type checking | Detailed | Missing | **YES** |
| Receive type checking | Detailed | Missing | **YES** |
| Parallel independence | Detailed | Minimal | **YES** |
| Parallel shared vars | Basic | Extended (CHP-3) | No |
| Selection no-guard-true | Detailed | Minimal | **YES** |
| Guard eval order | Detailed | Missing | **YES** |
| Nondeterministic fairness | Stated (no guarantee) | Missing | **YES** |
| Repetition termination | Match | Match | No |
| Skip | Match | Match | No |
| Variable scoping | Basic | Extended (CHP-3) | No |
| Counted loops | Detailed | Briefer | Minor |
| Probe | Basic | Extended (CHP-3) | No |
| Channel slack default | Not specified | Specified (1) | No |
| Deadlock | Defined | Missing | **YES** |
| Divergence | Missing | Missing | No |
| Communication model | Detailed | Adequate | Minor |
| Statement outcomes | Stated | Missing | **YES** |

**Total gaps where CHP-3 is less detailed than FCSP: 9**
**Areas where CHP-3 is MORE detailed than FCSP: 4**
(shared variables, probe output-port, slack default, block scoping)
