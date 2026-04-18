# Review Triage Findings

Date: April 17, 2026.

These are the triaged findings from the four review reports
(types vs FCSP, expressions vs FCSP, statements vs FCSP,
modules vs M3).  Each finding has a decision.

---

## 1. Fixed-width types

**Source**: A-8, B-6 (related).

**Gap**: CHP-3 has no definition of "fixed-width type."  FCSP
defines this clearly (§"Packed and fixed-width types").

**Decision**: Lift the fixed-width concept from FCSP.  Document
it as a type property, not a port restriction.

- A type is fixed-width if its bitsize is statically known.
- Fixed-width: `bits[W]`, `sbits[W]`, `nat[lo..hi]`,
  `int[lo..hi]`, `bool`, enumerations, records and arrays
  composed entirely of fixed-width types.
- Not fixed-width: `string`, unbounded `int`.
- `pack`/`unpack` require fixed-width types.
- `represents` encodings require fixed-width types.
- Synthesis requires all port types to be fixed-width.
- The language does NOT restrict ports/channels to fixed-width
  types.  A spec-level design may use unbounded integers on
  channels.  The synthesizer enforces the restriction, not
  the elaborator.
- Behavior of fixed-width types (bitsize computation, packing
  layout) follows FCSP exactly.

---

## 2. Assignability rules

**Source**: A-10.

**Gap**: No unified "what assigns to what" section.  FCSP has
explicit rules (§Assignment).  CHP-3 describes semantics
per-type but never collects the rules in one place.

**Decision**: Add an assignability section.  Lift from FCSP
throughout; array-array is the tricky case (shape matching,
element assignability) — follow FCSP exactly.

- All integer types are mutually assignable.  The target
  type determines overflow behavior (checked for nat/int,
  truncating for bits/sbits).  Two's-complement bitwise
  assignment per FCSP.
- `bool` is NOT implicitly assignable to/from integer.
  Use `b2i()`/`i2b()` explicitly.
- Integer is assignable to `string` (decimal representation).
- Record assignment: same type only (field names and types
  must match).
- Array assignment: follow FCSP — same rank and assignable
  element types in function prologs; same shape and
  assignable element types elsewhere.  Overlapping subarray
  assignment behaves as if a temporary copy is made.
- Enumeration assignment: same enum type only.

---

## 3. Channels are untyped handles

**Source**: design discussion (not from review reports).

**Gap**: The manual shows `var c : channel(bits[8])` in subcells,
suggesting channels have types.  But in CHP-3, channels are
connectivity handles — the type lives on the ports, not the
channel.  The elaborator checks that the two port ends are
compatible.

**Decision**: Document that channels are untyped connection
points.  The type annotation on a channel declaration (if any)
is a constraint that the elaborator checks against the port
types at each end.  This differs from FCSP where channels are
formally typed 6-tuples.

**Decision on syntax**: Channels are untyped handles.
Declaration: `var c : channel := new(channel)` or
`var c := new(channel)` (M3 type derivation rule).
No type parameter on channel — the type comes from the
connected ports.

---

## 4. Bitwise operator type rules

**Source**: B-3.

**Gap**: CHP-3 lists `&`, `|`, `^`, `~` in the precedence
table with no type signatures.  FCSP has explicit signatures
for both integer and boolean operands.

**Decision**: Follow FCSP exactly.

- `& (Integer -x, -y) : int` — bitwise AND
- `& (bool -x, -y) : bool` — logical AND
- `| (Integer -x, -y) : int` — bitwise OR
- `| (bool -x, -y) : bool` — logical OR
- `^ (Integer -x, -y) : int` — bitwise XOR
- `^ (bool -x, -y) : bool` — logical XOR (not-equal)
- `~ (Integer -x) : int` — bitwise NOT (two's complement)
- `~ (bool -x) : bool` — logical NOT

---

## 5. Bit-range semantics

**Source**: B-6.

**Gap**: CHP-3 shows `x{hi:lo}` syntax only.  FCSP defines
result type, writability, empty range, two's-complement
semantics.

**Decision**: Follow FCSP exactly.

- `e{Hi:Lo}` has type `bits[Hi-Lo+1]`.
- Writable designator if `e` is writable.
- Empty range (Hi < Lo) evaluates to 0.
- Operates on two's-complement representation.

---

## 6. Expression type rule

**Source**: B-19.

**Gap**: The manual says "all numerical expression evaluation
is in unbounded integer" (line 567) but doesn't spell out the
consequences.  FCSP states "every integer expression has type
int regardless of the types of its operands."

**Decision**: Expand the existing text to be 100% clear:

All integer subexpressions evaluate in unbounded integer
arithmetic.  No intermediate result overflows or truncates.
The operand types (`nat`, `int`, `bits`, `sbits`) do not
affect expression evaluation — only assignment to a storage
location applies the target type's semantics (range check
for `nat`/`int`, truncation for `bits`/`sbits`).

This supersedes FCSP's "every expression has type int" —
same principle, adapted to CHP-3's richer type system.

---

## 7. Evaluation order

**Source**: B-21.

**Gap**: Not mentioned in CHP-3.

**Decision**: Lift from FCSP exactly.  Left-to-right at equal
precedence, every subexpression evaluated exactly once, except
the second operand of `&&`/`||` which may be skipped.

---

## 8. FCSP built-in functions

**Source**: B-22.

**Gap**: CHP-3 does not document `min`, `max`, `abs`, `log2`
which are available in FCSP.

**Decision**: Lift from FCSP.  Document these as inherited
built-in functions.

---

## 9. Send/receive type checking

**Source**: C-2, C-3.

**Gap**: CHP-3 documents send/receive in two lines each.
No type checking rules.  FCSP explicitly ties send type
to channel element type and references assignability rules.

**Decision**: Lift from FCSP.  The send expression must be
assignable to the channel's element type.  The receive target
must be a writable designator whose type is assignable from
the channel's element type.  (Adapt for untyped channels:
the port type determines the constraint.)

---

## 10. Parallel composition semantics

**Source**: C-4.

**Gap**: CHP-3 says "all branches must complete."  FCSP
specifies interleaving semantics, error propagation, and
that comma binds tighter than semicolon.

**Decision**: Lift from FCSP.  Branches may be interleaved
or truly parallel.  If one loops forever, others still
execute.  If one aborts, implementation may terminate others.
Comma binds tighter than semicolon.

---

## 11. Guard evaluation order

**Source**: C-7.

**Gap**: Not mentioned in CHP-3.

**Decision**: Lift from FCSP exactly.  Order and number of
guard evaluations is indeterminate.  Only guarantee: if S_i
executes, G_i was true on at least one evaluation preceding
S_i's execution.

---

## 12. Deadlock

**Source**: C-15.

**Gap**: Not mentioned in CHP-3.

**Decision**: Lift from FCSP.  Deadlock is a state where
processes are permanently blocked.  The implementation may
treat it as a runtime error.  Partial deadlock may be benign;
the implementation should offer an option to tolerate it.

---

## 13. Opaque type bounds

**Source**: D-4.

**Gap**: CHP-3 shows `type T <: process(...)` but doesn't
say whether process is the only legal bound.

**Decision**: State explicitly that the only legal opaque
type bound is `process(...)`.  Non-process opaque types are
not supported.

---

## 14. Multi-unit file lookup

**Source**: D-11.

**Gap**: CHP-3 allows multiple interfaces/modules per file.
`import X` looks for `X.cast3`.  But what if `X` is defined
in `Y.cast3` alongside `Y`?  Can `import X` find it?

**Decision**: Default rule — `import X` looks for `X.cast3`.
The implementation may provide additional methods (e.g., file
lists, search paths).  Multipass resolution is acceptable.
The language spec defines the default; tools may extend it.

---

## 15. Revelation scope and transitivity

**Source**: D-12.

**Gap**: CHP-3 doesn't explain visibility of reveals.

**Decision**: Follow M3.  A reveal in interface I is visible
to any scope that imports I.  Revelations are not transitive:
if A imports B which reveals T, A sees the revelation only
if A imports B directly.

---

## 16. Type equivalence

**Source**: D-18.

**Gap**: The manual doesn't state the type equivalence rule.

**Decision**: Structural equivalence.  Two types with the
same structure are the same type.  There is no `branded`
keyword, so structural equivalence is the only rule.  This
is independent of generics — generics are not types.  A
generic produces types; those types are compared
structurally like any other.
