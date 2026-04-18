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


---

# MEDIUM Priority Findings

---

## M1. Overflow semantics — two's-complement language

**Source**: A-2.

**Decision**: Lift precise wording from FCSP.  Assignment to
`bits[W]`/`sbits[W]` interprets the RHS as two's-complement
and performs bitwise assignment, discarding bits that do not
fit.  Assignment to `nat[lo..hi]`/`int[lo..hi]` is a checked
runtime error if the value falls outside the range.

---

## M2. Bool-to-int conversion

**Source**: A-3.

**Decision**: Document explicitly: CHP-3 `b2i(true) = 1`
(intentional delta from FCSP's `true = -1`).  No implicit
conversion — must use `b2i()`/`i2b()`.

---

## M3. Default initializers and record field defaults

**Source**: A-6, A-4.

**Decision**: Add a single table of default initializers:
`nat`→0, `int`→0, `bits`→0, `sbits`→0, `bool`→false,
`string`→`""`, `enum`→first value, `record`→per-field
defaults, `array`→per-element defaults.

Records support per-field default initializers using `:=`:

```
type header = record
  opcode : bits[6] := 0;
  funct  : bits[6] := 0;
  rs     : bits[5] := 0;
end;
```

`:=` (not `=`) because these are initial values, not constant
definitions.  If no initializer is given, the field gets the
type's default.  Lifted from FCSP's `Type fieldName = initial`
syntax, adapted to CHP-3's `:=` convention.

---

## M4. Division by zero for / and %

**Source**: B-2.

**Decision**: State that `/` and `%` by zero return 0,
following FCSP exactly.  Already documented for `div`/`mod`
(runtime error).  The two pairs have different zero-division
semantics — this must be explicit.

---

## M5. Relational result type

**Source**: B-4.

**Decision**: Lift from FCSP.  All relational operators return
`bool`.  `=` and `#` accept integer or boolean operands.
`<`, `>`, `<=`, `>=` accept only integer operands.

---

## M6. Reduction identity elements

**Source**: B-14.

**Decision**: Lift the identity-element table from FCSP.
Documents what value a reduction loop produces for an empty
range: 0 for `+`, 1 for `*`, -1 for `&` on int, `true` for
`&` on bool, 0 for `|` on int, `false` for `|` on bool,
0 for `^` on int, `false` for `^` on bool.

---

## M7. Short-circuit &&/|| type rules

**Source**: B-18.

**Decision**: Lift from FCSP.  `&&` and `||` accept `bool` or
integer operands.  For integers, nonzero is treated as true.
Second operand not evaluated if first determines result.
Return type is `bool`.

---

## M8. Assignment evaluation order

**Source**: C-1.

**Decision**: Lift from FCSP.  Lvalue evaluated before
expression.  Overlapping subarray assignment behaves as if a
temporary copy is made.

---

## M9. No-guard-true error case

**Source**: C-6.

**Decision**: Lift from FCSP.  Execution suspends if no guard
is true.  If the implementation can detect that no guard will
ever become true (e.g., guards reference only local variables),
it may treat this as an error.

---

## M10. Nondeterministic fairness

**Source**: C-8.

**Decision**: Lift from FCSP.  No fairness guarantee.  The
implementation may always choose the same guard if multiple
are true.

---

## M11. Statement outcomes

**Source**: C-18.

**Decision**: Lift from FCSP.  A statement either terminates
normally, causes a checked runtime error, or loops forever.

---

## M12. Generic substitution rule

**Source**: D-5.

**Decision**: Add a paragraph explaining that CHP-3 uses
semantic substitution (not M3's textual substitution).
Actual parameters are bound to formals; the resulting scope
is type-checked.  This is necessary because CHP-3 allows
parameterized interfaces as actuals, which requires semantic
(not textual) handling.

---

## M13. Module begin..end body

**Source**: D-15.

**Decision**: Document that the `begin...end` section of a
module contains elaboration-time initialization code.  Rules
(following M3 exactly):

- Executed exactly once.
- Runs before the first access to any object in the module's
  exported interface(s).
- Not re-executed on subsequent imports of the same
  interface.
- May call procedures, assign to module-level variables,
  run assertions.
- If empty, write `begin end`.

Procedures in a module are NOT pure in the functional sense —
they can read and write module-level variables (e.g.,
initialize caches).  They are pure in the channel sense
(no port access).

---

## M14. Module always exports its like-named interface

**Source**: design discussion.

**Gap**: The manual says "if exports is omitted, the module
exports the interface with the same name."  This implies
exports *replaces* the default.

**Decision**: A module ALWAYS exports its like-named interface.
`module M exports A, B` exports M, A, and B — not just A and
B.  The like-named interface is implicit and cannot be removed.

There is no purpose for a module M that doesn't export
interface M.  The like-named interface may be empty (serving
only as an instantiation target), but it always exists and is
always exported.

---

## M15. Modules have no parameter list

**Source**: design discussion (follows from M14).

**Gap**: The manual shows `module Buffer(W : nat)` repeating
the interface's parameters.  The delta document
(manual-delta-interfaces-modules.md) says modules declare
their own parameters explicitly.

**Decision**: Modules have no parameter list.  Parameters
come from the like-named interface, always.

```
interface Buffer(W : nat);
  type T <: process (-L : port bits[W]; +R : port bits[W]);
end Buffer.

module Buffer;              (* W comes from interface Buffer *)
  reveal T = process ...
end Buffer.
```

For extra parameters, declare a new interface:

```
interface SkidBuffer(W : nat; Depth : nat);
end SkidBuffer.

module SkidBuffer exports Buffer(W);
  (* W and Depth from interface SkidBuffer *)
end SkidBuffer.
```

This eliminates the parameter inheritance question entirely.
No repetition, no renaming, no ambiguity.

---

## M16. Worked examples: exports vs subtype

**Source**: design discussion.

These examples clarify the difference between `exports`
(providing procedure/type bodies for an interface) and
`reveal T <: ...` (claiming port compatibility).

### Example 1: Subtype — SkidBuffer compatible with Buffer

SkidBuffer is a different design with the same port signature
as Buffer.  It does NOT export Buffer — it has its own
interface and claims subtype compatibility via reveal.

```
interface Buffer(W : nat);
  type T <: process (-L : port bits[W]; +R : port bits[W]);
end Buffer.

interface SkidBuffer(W : nat; Depth : nat);
  import Buffer(W);
  type T <: process (-L : port bits[W]; +R : port bits[W]);
  reveal T <: Buffer(W).T;
end SkidBuffer.

module SkidBuffer;
  reveal T = process
    chp { ... }
  end;
end SkidBuffer.
```

Both Buffer and SkidBuffer have their own modules.
SkidBuffer can be used wherever Buffer is expected
(by the subtype claim), but it doesn't own Buffer's
implementation.  Multiple modules (WireBuffer, FIFOBuffer,
etc.) can all claim `<: Buffer(W).T` without conflict.

### Example 2: Exports — one module backs multiple interfaces

MipsCore provides procedure bodies for two interfaces that
declare only signatures.  MipsDecode and MipsExecute have
no modules of their own — MipsCore is their backing module.

```
interface MipsDecode(W : nat);
  procedure decode_opclass(-instr : bits[W]) : opclass_t;
  procedure decode_rtype(-instr : bits[W]) : rtype_fields;
end MipsDecode.

interface MipsExecute(W : nat);
  procedure exec_rtype(-f : rtype_fields) : alu_result;
  procedure exec_branch(-f : itype_fields; -pc : bits[W])
    : branch_result;
end MipsExecute.

interface MipsCore(W : nat);
  (* may be empty — exists as instantiation target *)
end MipsCore.

module MipsCore exports MipsDecode(W), MipsExecute(W);
  procedure decode_opclass(-instr : bits[W]) : opclass_t =
  begin ... end decode_opclass;

  procedure decode_rtype(-instr : bits[W]) : rtype_fields =
  begin ... end decode_rtype;

  procedure exec_rtype(-f : rtype_fields) : alu_result =
  begin ... end exec_rtype;

  procedure exec_branch(-f : itype_fields; -pc : bits[W])
    : branch_result =
  begin ... end exec_branch;
begin
end MipsCore.
```

MipsCore exports MipsCore (implicit, M14), MipsDecode(W),
and MipsExecute(W).  No other module may export MipsDecode
or MipsExecute.  The procedures in those interfaces get
their bodies from MipsCore.

### Summary

- **`exports I`**: "I provide procedure bodies and type
  revelations for interface I.  I am I's backing module.
  No one else may export I."
- **`reveal T <: I.T`**: "My process type T has compatible
  ports with I.T.  I am NOT I's backing module.  Many
  modules may claim this."


---

# LOW Priority Findings

---

## L1. VAR in interfaces — NOT a departure

**Source**: D-1.

**Gap**: Agent said CHP-3 doesn't allow `var` in interfaces.

**Decision**: VAR in interfaces IS legal.  Elaboration-time
variables in interfaces are accessible to any importer.
A module's `begin...end` body initializes them.  Follow M3.

This is NOT an intentional departure — strike from the
departures list.

---

## L2. No exceptions

**Source**: D-2.

**Decision**: Note as intentional departure.  CHP-3 does not
support exceptions.  Errors are handled via `abort`,
`assert`, and checked runtime errors (overflow, bounds,
division by zero for `div`/`mod`).

---

## L3. Module extends removed

**Source**: D-3.

**Decision**: Already decided — remove from manual and
reserved words.  Also remove from parser.  Design preserved
in `cast-redesign.tex` §3.6.

---

## L4. No READONLY parameter mode

**Source**: D-6.

**Decision**: Note as intentional departure.  The `-` mode
serves both M3's VALUE and READONLY roles.

---

## L5. No UNSAFE modules

**Source**: D-7.

**Decision**: Note as intentional departure.  All code is
checked.  No LOOPHOLE, ADDRESS, or UNTRACED REF.

---

## L6. No object types

**Source**: D-13.

**Decision**: Note as intentional departure.  Process types
and channel-based communication replace M3's object system.

---

## L7. Multi-name FROM import

**Source**: D-8.

**Decision**: Supported.  `from I import x, y, z;` brings
multiple names from one interface.  Update grammar if needed.

---

## L8. Multi-module IMPORT list

**Source**: D-9.

**Decision**: Supported.  `import A, B, C;` imports multiple
interfaces in one statement.  Update grammar if needed.

---

## L9. Omitting direction is an error

**Source**: D-10.

**Decision**: Direction markers (`-`, `+`, `+-`) are required
on all parameters and ports.  Omitting the direction is a
parse error.  Update grammar to remove the epsilon
production.

---

## L10. Const visibility in modules

**Source**: D-19.

**Decision**: A `const` defined only in a module is private
to that module.  A module cannot provide a value for a
`const` declared in an exported interface (interface consts
have their value at the declaration site).  For computed
elaboration-time values, use `var` in the interface and
assign in the module's `begin...end` body.

---

## L11. Procedure signature matching

**Source**: D-20.

**Decision**: Procedure signatures in the module must match
the exported interface exactly — same parameter types, same
directions, same return type.  Procedures not declared in
any exported interface are module-private.

---

## L12. FCSP type naming mapping

**Source**: A-1.

**Decision**: Add a mapping table: FCSP `int(W)` → CHP-3
`bits[W]`, FCSP `sint(W)` → CHP-3 `sbits[W]`.  CHP-3's
`nat[lo..hi]` and `int[lo..hi]` have no FCSP equivalents.

---

## L13. No FCSP node ports

**Source**: A-11.

**Decision**: Note as intentional departure.  CHP-3 uses
`shared` variables instead of FCSP's node ports.

---

## L14. No implicit variable declarations

**Source**: A-12.

**Decision**: Note as intentional departure.  All variables
must be explicitly declared with `var`.
