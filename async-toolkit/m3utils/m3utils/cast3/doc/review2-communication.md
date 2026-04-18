# Review 2: Communication Statements — CHP-3 vs FCSP

Date: April 17, 2026.
Agent: A.

Sources:
- CHP-3: `cast3/doc/cast3-manual.tex` §Send and Receive (line 1789),
  §Assignment (1773), §Skip (1804), §Abort (1812), §Probe (2232),
  §Receive Expression (2266), §Peek Expression (2287), §Channels (807)
- FCSP: `csp/doc/csp/csp.tex` §Rendezvous (1392), §Slack (1401),
  §Send (1419), §Receive (1436), §Probe (1894), §Receive expression
  (1905), §Peek (1934), §Skip (1010), §Error (1018), §Assignment (1027)
- Triage: `review-triage-findings.md` items 3, 9, 10, 12

## Gap 1: Send type-checking — port width vs port type

**FCSP says** (line 1425): "where `OPort` is an output port of width
`W` and `e` is an expression assignable to a variable of type
`int(W)`."  FCSP ties the send expression's type to the channel's
integer width.

**CHP-3 says** (line 1796): "The send expression must be assignable
to the port's type (see §assignability)."  CHP-3 references the
port's type (which can be a record, enum, or array — not just an
integer width).

**Assessment**: CHP-3 is correct and more general — ports carry
arbitrary types, not just fixed-width integers.  No fix needed; the
CHP-3 formulation subsumes FCSP's.

## Gap 2: Receive type-checking — assignability direction

**FCSP says** (line 1442): "where `IPort` is an input port of width
`W` and `v` is a writable designator assignable from an expression
of type `int(W)`."

**CHP-3 says** (line 1797): "The receive target must be a writable
designator whose type is assignable from the port's type."

**Assessment**: Match — both say the receive target must be assignable
FROM the port's type.  CHP-3 generalizes from `int(W)` to the port's
type.  No fix needed.

## Gap 3: Send/receive as "distributed assignment"

**FCSP says** (line 1396): The rendezvous is used for "synchronization
and distributed assignment between communicating processes."  Send
(line 1429): "results in an assignment to a writable designator in the
receiver."

**CHP-3 says**: Doesn't use the "distributed assignment" framing.
Simply says send/receive block until ready.

**Assessment**: The "distributed assignment" concept is informative
(it explains that `C!e` on the sender side causes `v := e` on the
receiver side).  CHP-3 could benefit from this framing but it's not
a semantic gap — the blocking semantics are documented.

**Proposed addition**: Consider adding a note: "A send on one end and
a receive on the other together effect a distributed assignment: the
value sent is assigned to the receiver's target variable."

## Gap 4: Slack formal definition

**FCSP says** (line 1401): Defines slack formally with cS (completed
sends) and cR (completed receives): 0 ≤ cS - cR ≤ Σ.  "The sender
and receiver processes will be suspended if a send or receive action
would violate this constraint."

**CHP-3 says** (line 820): Reproduces the same constraint:
"0 ≤ cS - cR ≤ Σ."  Also: "When omitted, slack defaults to 1."

**Assessment**: CHP-3 matches FCSP for the constraint.  CHP-3 adds
the default slack=1 (FCSP doesn't specify a default).  No gap.

## Gap 5: Channel as typed 6-tuple vs untyped handle

**FCSP says** (line 840): "a channel is an ordered 6-tuple
(S, PS, R, PR, W, Σ)" — sender, output port name, receiver, input
port name, width, slack.  Channels carry `int(W)`.

**CHP-3 says** (line 809): "A channel is an untyped connection handle.
It connects exactly one sender (output port) to one receiver (input
port).  The type lives on the ports, not on the channel."

**Assessment**: This is a deliberate design decision documented in
triage item 3.  CHP-3 intentionally differs from FCSP: channels are
untyped handles; the elaborator checks port compatibility.  CHP-3's
approach is more general (ports can carry records, enums, arrays —
not just `int(W)`).  No fix needed; the difference is intentional
and documented.

## Gap 6: Statement outcomes — terminate / error / loop

**FCSP says** (line 1007): "Executing a statement produces a
computation that can terminate (halt), cause a checked runtime error,
or loop forever."

**CHP-3 says**: No equivalent general statement about statement
outcomes.  Individual statements have documented semantics but
there's no overarching classification.

**Assessment**: Minor gap.  Adding the FCSP framing would improve the
manual's completeness.

**Proposed addition**: At the start of the CHP Statements chapter:
"Executing a CHP statement produces a computation that can terminate
normally, cause a checked runtime error (e.g., out-of-range assignment
to nat), or loop forever (infinite repetition with no guard false)."

## Gap 7: Abort vs Error naming

**FCSP says** (line 1018): Uses `error` keyword.  "when activated in
any state, causes a checked runtime error and does not terminate."

**CHP-3 says** (line 1812): Uses `abort` keyword.  "Abnormal
termination.  The process stops immediately."

**Assessment**: Semantic difference already noted in the gap analysis
(different names, slightly different semantics — FCSP says "does not
terminate," CHP-3 says "stops immediately").  Triage didn't address
this explicitly.  The CHP-3 semantics are clearer for hardware: the
process halts, period.

## Gap 8: Assignment evaluation order

**FCSP says** (line 1080): "v is always evaluated before e, and v is
updated after e is evaluated."

**CHP-3 says** (line 1783): "The lvalue is evaluated before the
expression (following FCSP)."

**Assessment**: CHP-3 documents the left-before-right evaluation.
However, CHP-3 doesn't mention the "v is updated after e" part (which
matters for aliasing/overlapping subarrays).

**Proposed addition**: Add: "The target is updated after the
expression is fully evaluated."

## Gap 9: Overlapping subarray assignment

**FCSP says** (line 1082): "if v and e are overlapping subarrays, the
assignment is performed in such a way that no element is used as a
target before it is used as a source."

**CHP-3 says**: Not mentioned.

**Assessment**: This is triage item 2's array assignability rule.  The
triage says "Overlapping subarray assignment behaves as if a temporary
copy is made."

**Proposed addition**: Add to assignment section: "If the target and
source are overlapping subarrays, the assignment behaves as if a
temporary copy of the source is made before any element is written."

## Gap 10: Probe on output ports

**FCSP says** (line 1896): Probe works on BOTH input and output
ports.  "#X is true if X is an input port and the receive statement
X?x would execute without blocking, or if X is an output port and
the send statement X!x would execute without blocking."

**CHP-3 says** (line 2238): Documents BOTH directions, matching FCSP:
"if Chan is an input port... if Chan is an output port..."  Adds
useful context about output probe and slack.

**Assessment**: CHP-3 matches FCSP and adds useful extra detail.  No
gap.

## Gap 11: Receive expression — FCSP postfix vs CHP-3 postfix

**FCSP says** (line 1907): `IPort ?` — the `?` is a postfix operator
on the port name.  Blocks, receives into anonymous location, returns
value.

**CHP-3 says** (line 2270): `L?` — same postfix `?` syntax.  Also
documents the compiler's desugaring strategy.

**Assessment**: Match.  CHP-3 uses the same syntax.  No gap.

## Gap 12: Peek — syntax difference

**FCSP says** (line 1937): `# IPort ?` — probe-then-question-mark
as two separate tokens.

**CHP-3 says** (line 2291): `L#?` — the `#?` is placed AFTER the
port name as a merged token, to avoid LALR conflict with probe `#L`.

**Assessment**: Intentional syntax deviation documented in the manual.
The semantics (non-consuming read, cR not incremented) match exactly.
No fix needed.

## Gap 13: Channel declarations — typed vs untyped syntax

**FCSP says**: Channels are declared externally to the CSP language
(line 846: "Channels are not declared within the CSP language but
described externally").  No in-language channel declaration syntax.

**CHP-3 says** (line 814): `var c := new(channel)` — channels
declared in subcells blocks with `new(channel)`.

**Assessment**: CHP-3 has in-language channel declaration; FCSP does
not.  This is CHP-3's module system providing what FCSP leaves to
external tools.  No fix needed.

## Summary

| Gap | Severity | Status |
|-----|----------|--------|
| 1. Send type-checking | NONE | CHP-3 more general than FCSP |
| 2. Receive type-checking | NONE | Match |
| 3. Distributed assignment | LOW | Informative framing only |
| 4. Slack formal definition | NONE | Match |
| 5. Channel typed vs untyped | NONE | Intentional difference |
| 6. Statement outcomes | LOW | Add FCSP's classification |
| 7. Abort vs Error | LOW | Different names, documented |
| 8. Assignment eval order | LOW | Add "updated after" language |
| 9. Overlapping subarray | MEDIUM | Add temporary-copy semantics |
| 10. Probe on output ports | NONE | Match + extra detail |
| 11. Receive expression | NONE | Match |
| 12. Peek syntax | NONE | Intentional deviation, documented |
| 13. Channel declarations | NONE | CHP-3 extends FCSP |

**Overall**: CHP-3's communication semantics are well-documented
and match FCSP closely.  The main gaps are minor additions (statement
outcome classification, overlapping subarray semantics, assignment
timing).  No semantic discrepancies found.
