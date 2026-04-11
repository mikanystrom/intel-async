# OPEN Decisions Log

Tracking resolutions of open questions from the human review
of 2026-04-09.

## OPEN-1: bits/nat type distinction — RESOLVED

### Background

The human review observed: "It doesn't really make sense that
the values of nat and bits are different from each other.  They
are the same values."  Under M3's structural-equivalence rule,
types with the same members are the same type.

FCSP has `int` (unbounded), `int(W)` (unsigned W-bit, wraps),
and `sint(W)` (signed W-bit, wraps).  FCSP silently truncates
on assignment to a finite-width variable.  The review wants
something "a bit better than that."

### Decision: four storage types, two assignment rules

All four concrete storage types are kept:
- `nat[lo..hi]` — unsigned, CHECKED assignment
- `int[lo..hi]` — signed, CHECKED assignment
- `bits[W]` — unsigned, TRUNCATING assignment (low W bits)
- `sbits[W]` — signed, TRUNCATING assignment

### The expression model

All expressions compute in unbounded int.  Always.  There is
no "bits arithmetic" vs "nat arithmetic."  The expression
`a + b` means mathematical addition regardless of the types of
`a` and `b`.  Intermediate results are unbounded.

The distinction between checked and truncating happens ONLY at
the point of assignment (including send/receive, which are
assignments to/from a channel):

- Assigning to `nat` or `int`: check that the unbounded result
  is in the declared range.  If not, runtime error (in
  simulation) or proof obligation (in verification).
- Assigning to `bits` or `sbits`: take the low W bits of the
  unbounded result.  No check.  Always succeeds.  This is
  mathematically equivalent to reduction modulo 2^W.

### Type identity

`bits[W]` and `nat[0..2**W-1]` have the same values and are
mutual subtypes (same members = same type under structural
equivalence).  The check-vs-truncate distinction is a
property of the LHS storage declaration, NOT a type-level
distinction.  There is no "bits/nat barrier" in the subtype
relation.  They are freely interchangeable as values; the
only difference is what happens when you assign TO a variable
declared as one vs the other.

This resolves the reviewer's concern: we do not need branding
to distinguish nat from bits (OPEN-4 partially resolved).  The
distinction is inherent in the assignment semantics, not in the
values.

### Procedure parameter passing

Three parameter modes:

- `-` (input/value): copy in.  Callee gets a local copy and
  CAN modify it (standard Pascal/M3 value parameter).
  Type coercion at the copy point follows assignment rules
  (checked for nat/int target, truncating for bits/sbits).

- `+` (output): callee must assign before return.  Passed by
  reference.  Exact type match required.

- `+-` (VAR/in-out): standard M3 VAR — call by reference,
  read and write.  Exact type match required.

Rule: if `+` appears in the mode, types must match exactly
(by reference).  `-` only allows coercion (by value, like
assignment).

### Ports and channels

Ports and channels are NOT passable to procedures.  The +/-
annotations in procedure parameter lists are parameter modes
(in/out), not port directions.

Ports have directions (+ for output, - for input) and data
types.  Channels connect ports.  The port type and channel type
must agree.  Whether the data type is checked or truncating
is part of the type — a `bits[8]` channel connected to a
`bits[8]` port, a `nat[0..255]` channel to a `nat[0..255]`
port.  No mixing.

### Tasks vs procedures (see also 1.3 in rework plan)

Tasks (the new FCSP-function replacement) CAN access ports.
Procedures cannot.  Tasks use call-by-reference for + params,
same rule as procedures.

## OPEN-2: Module parameters from interface parameters — IN PROGRESS

### Background

When a module exports a parameterized interface, how does
the module get its parameters?  And can modules have
additional parameters beyond what the interface declares?

### Decisions so far

**Modules inherit interface parameters.**  A module that
exports a parameterized interface has those parameters in
scope implicitly.  `module StackImpl exports Stack` can
use `elem` and `size` because Stack declares them.

**Modules may have their own additional parameters.**
Example: the interface declares the data width; the module
implementation additionally needs a pipeline depth:

```
interface Buffer(W : nat);
  type T <: process (...);
end Buffer.

module BufferImpl exports Buffer (pipeline_depth : nat);
  (* W is inherited from Buffer; pipeline_depth is own *)
end BufferImpl.
```

Syntax for the module's own parameter list is TBD — possibly
after the `exports` clause.

**Name collisions are errors.**  If a module exports two
interfaces that both declare a parameter with the same name,
that is a duplicate-identifier error (same as M3).

**Named parameters at instantiation.**  Named parameter
syntax helps when parameters come from both the interface
and the module:

```
var b : BufferImpl.T(W := 8, pipeline_depth := 2);
```

Positional order: interface parameters first, then module
parameters.

**Interfaces can be partially instantiated (currying).**
Binding some parameters of an interface produces a new
interface with fewer parameters:

```
interface Buffer8 = Buffer(W := 8);
```

A module exporting `Buffer8` no longer needs `W` — it's
already bound.  The module only needs its own parameters.

**Interfaces are for types and parameters; modules are for
instantiation.**  You can pass an interface (like `Buffer8`)
as a parameter to another generic.  But you cannot
instantiate a process from an interface alone — you need a
module that exports that interface.  The interface is the
contract; the module is the implementation.

### Still open

- Exact syntax for module's own parameter list.
- Whether positional-then-named mixing is allowed.
- Currying semantics details: does `Buffer(8)` mean the
  same as `Buffer(W := 8)`?  What if there are multiple
  parameters — is partial application left-to-right only?

## OPEN-3: Named parameters and currying — RESOLVED

### Named parameters

Named parameters are supported throughout.  Positional and
named parameters may be freely mixed in any order — we DROP
the Modula-3 rule that named parameters must come after
positional ones.

The rule: each parameter is bound exactly once.  Positional
parameters bind left-to-right to the next unbound formal.
Named parameters bind by name.  Error if a parameter is
bound twice or left unbound (unless currying, see below).

Examples:
```
Buffer(8, pipeline_depth := 2)          (* positional + named *)
Buffer(pipeline_depth := 2, W := 8)    (* both named, any order *)
Buffer(W := 8, 2)                      (* named then positional *)
```

### Currying / partial instantiation

Currying is syntactic sugar.  If an instantiation leaves
some parameters unbound, the result is a new parameterized
interface (or module) with the remaining parameters:

```
interface Buffer(W : nat; depth : nat);

interface Buffer8 = Buffer(W := 8);
(* equivalent to: interface Buffer8(depth : nat) = Buffer(8, depth); *)

interface ShallowBuffer = Buffer(depth := 1);
(* equivalent to: interface ShallowBuffer(W : nat) = Buffer(W, 1); *)
```

Since named parameters allow binding any subset, currying
falls out naturally — partial application produces a new
parameterized entity with the unbound parameters as its
parameter list (in their original declaration order).

No special currying syntax or mechanism is needed.  This
applies to both interfaces and modules.

## OPEN-4: Branded types / derived types — RESOLVED (dropped)

Branding is no longer needed to distinguish nat from bits
(see OPEN-1).

For the Ada-style "distinct types over same representation"
use case (e.g., virtual address vs physical address): this
doesn't work well in our language because all intermediate
expressions are unbounded int.  Derived type distinctions
leak through intermediate variables — the protection is only
skin-deep.  Not worth the language complexity.

**Decision:** Drop branding from the language.

**Future work:** Build a units-of-measure checking system
in mscheme (the Scheme elaboration layer) as a lint-like
tool.  This can track unit annotations through expressions
at elaboration time without burdening the core language
with a mechanism that doesn't compose well with unbounded
intermediate expressions.  This is relatively easy to do
in mscheme where you have full programmatic access to the
AST.

## NOTE: Foreign language interfaces

Two foreign interfaces exist:

1. **M3 foreign interface**: calling Modula-3 procedures from
   CHP at runtime (the `external` declarations).  FCSP already
   has this.  Needs type mapping between CHP types and M3 types.
   Manual should document the mapping.

2. **Scheme interface**: the elaboration layer (mscheme) is
   already programmable — elaborate.scm, the units checker
   (future), lint passes, etc.  The question is whether to
   expose Scheme as a user-facing extension point for
   elaboration-time computation.  Not sure how to use this
   right now.  Note for future consideration.

## OPEN-5: Dot vs double-colon — RESOLVED

**Decision:** Drop `::`.  Use `.` for both qualified name
access (`Intf.T`) and record field access (`x.field`).

The elaborator resolves the ambiguity from the symbol table:
if the LHS is a module/interface, it's qualified access;
if the LHS is a variable with a record type, it's field
access.  This follows M3 and Java.

Requires M3's single-namespace-per-scope rule: no module
and variable with the same name in the same scope.

## OPEN-6: Multiple inheritance — RESOLVED

**Decision:** Multiple inheritance of interfaces is allowed,
but subtype relationships must be explicitly declared and
port lists must be explicitly re-declared.

No implicit structural subtyping.  If a process type is
intended to be a subtype of multiple parent process types,
the designer explicitly declares the full port list and
explicitly states each `<:` relationship:

```
interface RWCell;
  type T <: process (port +ReadPort : bits[8]; port -WritePort : bits[8]);

  reveal T <: Readable.T (R => ReadPort);
  reveal T <: Writable.T (W => WritePort);
end RWCell.
```

TYPE declares T in exactly one place (M3 rule).  REVEAL
statements reveal additional subtype relationships.
Reveals can appear anywhere in scope, including in
modules — progressively exposing more about a type,
following M3's opaque-type model.

The `<:` declarations include a port mapping: which of the
subtype's ports correspond to which parent ports.  If names
match, the mapping can be elided (matched by name
automatically).  If names differ, explicit mapping is required.

Ghost invariants and contracts from the parent are applied
through this mapping — a parent invariant mentioning port `R`
applies to `ReadPort` in the subtype.

The port ordering is always the one declared in the
subtype's own port list.  No implicit merging, no ambiguity.

**The `<:` declaration is meaningful beyond ports.**  It
is a semantic claim of refinement that may involve:
- Port compatibility (checked by compiler)
- Ghost invariants of the parent
- Assume/guarantee contracts of the parent
- Behavioral refinement under the relevant process algebra

The compiler checks structural compatibility.  The proof
system checks behavioral refinement.  CDB-3 tracks the
trust level.  `<:` is the declaration that triggers these
proof obligations.

**Multiple inheritance of implementations is NOT allowed.**
A module has exactly one implementation (one chp block,
one subcells block, etc.).  No merging of CHP bodies.
extends/replace refines one parent at a time.

## NOTE: "new" for instance creation

Use `new` keyword when creating process instances in subcells:
```
var mid : channel(bits[8]);
var s0 : new Stage(8).T(L, mid);
```
The `new` signals that an instance is being created, not just
a type annotation. Good for readability and disambiguation.

## NOTE: Nondeterministic values

`_` is a general nondeterministic value expression, usable
anywhere an expression is expected:
```
x := _;                    (* any value in x's range *)
R ! _;                     (* send any value *)
var x : int := _;          (* arbitrary initial value *)
```

This is Dijkstra's nondeterminism — underspecification, not
randomness. CDB-3 guarantees constrain which values are
legal. Proofs must work for all values satisfying the
constraints.

Essential for writing environment/testbench processes that
model the real world with known constraints but unknown
specific values.

## NOTE: Process types as M3-style objects

Process types are the CHP-3 analog of M3 OBJECT types.

```
type T = process (port -In : bits[8]; port +Out : bits[8])
  procedure is_idle : bool;          (* method, non-blocking *)
  procedure bytewidth : nat;
  task drain : ();                   (* method, can block *)
  task transform(x : -bits[8]) : bits[8];
end;
```

Mapping to M3 OBJECT:
- `process` keyword replaces `OBJECT`
- Port list replaces field list
- Procedures and tasks are methods (no separate `methods` keyword)
- `procedure` = non-blocking method (probe-only on ports)
- `task` = blocking method (full CHP, send/recv/probe)
- Method bodies are NOT in the type declaration; they are
  revealed in the module's `reveal T = process ... end`

Subtypes use `parent.T process ... end` and per-declaration
`override` keyword:

```
type T = Parent.T process
  override drain = begin ... end;   (* kind inherited from parent *)
  procedure new_helper : nat;        (* new declaration *)
  task reset : ();                   (* new declaration *)
end;
```

The override does not specify `procedure` or `task` because
the kind is taken from the parent declaration.

Casing: lowercase throughout (no ALL CAPS like M3).

## NOTE: Procedures vs tasks — capability matrix

| Capability | procedure | task |
|---|---|---|
| Recurse | yes | no |
| Block (send/recv/wait) | NO | yes |
| Probe ports | yes | yes |
| Read non-port state | yes | yes |
| Mutate state | yes | yes |
| Call other procedures | yes | yes |
| Call tasks | NO (would block) | yes |
| Declared inside another procedure | yes | NO (no port path) |
| Declared at module level | yes | NO (no ports in scope) |
| Declared as method of process type | yes | yes |
| Inlined | NO (real call) | yes (always inlined) |
| Selection with no true guard | ABORT (Dijkstra) | WAIT (CSP) |

## NOTE: Reveal patterns for tasks and procedures

Task signatures and procedure signatures appear in the
process type declaration in the interface (opaque).
Implementations are revealed inside the module's
`reveal T = process ... end` block where ports are in scope:

```
interface Codec;
  type T <: process (port -In : bits[8]; port +Out : bits[8])
    procedure bytewidth : nat;
    task drain : ();
  end;
end Codec.

module Codec;
begin
  reveal T = process
    chp {
      reveal procedure bytewidth = begin
        bytewidth := 1
      end;
      reveal task drain = begin
        var x : bits[8];
        *[ #In -> In?x ]
      end;
    begin
      drain;
      Out!0
    end
  end
end Codec.
```

The reveal of a procedure body can be at module level if
the procedure does not need port access.  The reveal of a
task body must be inside the process body (where ports
are visible).

## DESIGN ITEM: Multi-level representation and refinement

**This is central to the project. Needs a focused design study.**
See `cast3/doc/multi-level-representation-plan.md`.

### Insight

Refinement of types (concrete `bits[32]` "implementing" abstract
`int`) is NOT a subtyping problem. Both are first-class types,
freely convertible at the value level.  The relationship between
them is a **representation**, not a subtype.

### Ghost-ness is relative

From the concrete view, the abstract values are ghosts —
unobservable, existing only for spec/proof.  From the abstract
view, concrete values do not exist yet; the channel just carries
the abstract value as the real thing.

A system can mix levels: some channels concrete, some abstract,
some intermediate, all composing.  This is critical for
compositional reasoning.

### Galois-connection model

Each refinement step is a Galois connection:
- `alpha : concrete -> abstract` (abstraction)
- `gamma : abstract -> concrete` (concretization)

Composition of refinement steps composes the connections.  The
proof at the abstract level transfers down via the maps.

### Tentative syntax

```
abstraction concrete_pc -> abstract_pc by
  alpha(port -c : bits[32]) : int = ...;
  gamma(port -a : int) : bits[32] = ...;
end;
```

Channels can be written at any level.  The system applies the
maps at boundaries between levels.

### Key requirements

1. Same conceptual channel exists at multiple levels.
2. Processes are written at ONE level each.
3. Processes at different levels can be connected via maps.
4. Proofs reference the level of interest.
5. The system tracks which level each process is at.
6. Refinement steps compose.

### Status: HIGH PRIORITY DESIGN STUDY

A separate plan document drives this work.

## NOTE: M3-style block structure in CHP

CHP adopts M3-style block structure with explicit
declaration sections:

```
chp {
  var x : nat[8];
  procedure helper(a : -nat[8]) : nat[8] = begin
    helper := a + 1
  end;
begin
  L?x;
  R!helper(x);
  begin
    var tmp : nat[8];   (* nested block *)
    procedure h = ...;  (* locally scoped procedure *)
  begin
    tmp := x * 2;
    R!h(tmp)
  end
end
```

Rules:
- Declarations (var, procedure, task, ghost var) come BEFORE
  the `begin` keyword (M3 convention).
- A procedure or task can be declared in any declaration
  section, including nested ones.
- Scope of a declaration: from the declaration to the matching
  `end` of the enclosing block.
- The `chp { ... }` braces are language-switch markers, not
  scope boundaries. The chp block has an implicit outer
  declaration-section + begin..end.

## NOTE: Procedures and tasks — blocking semantics

Procedures are NON-BLOCKING:
- May not send, receive, or probe channels
- May not contain non-exhaustive selections that could wait
- If execution hits a selection with no true guard: ABORT
  (Dijkstra-style guarded command failure)
- Can be called at elaboration time
- Can recurse

Tasks are BLOCKING (FCSP function-style):
- May access enclosing process's ports (send, receive, probe)
- May contain selections that wait for guards to become true
- Hitting a selection with no currently-true guard: WAIT
- Cannot recurse, must be inlinable
- Cannot be declared inside a procedure (no port access path)

Selection semantics differ accordingly:
- In a procedure: no-true-guard = abort (FAILURE)
- In a task / chp block: no-true-guard = wait (BLOCK)
- In a task / chp block: if the system can prove no guard
  CAN become true (e.g., deadlock detection), abort with
  diagnostic. This is a runtime/analysis decision, not
  always statically detectable.

## NOTE: bits[W] for any W

bits[W] works for any W, not just powers of 2.  bits[3] is
a 3-bit value (0..7), wraps mod 2^3 = 8.  sbits[3] is a
3-bit signed value (-4..3), wraps into that range.

The wrapping is range-corrected mod: the number line repeats.
For unsigned bits[W]: value mod 2^W.
For signed sbits[W]: map into [-2^(W-1), 2^(W-1)-1] by the
same modular arithmetic (two's complement).

## NOTE: Open arrays (M3-style)

Follow M3 for open arrays.  `array of T` is an open array
(bounds determined at runtime).  `array [0..N] of T` is fixed.
FIRST(a) and LAST(a) give the bounds of an array.

Multi-dimensional arrays can be open in some dimensions and
fixed in others:
```
array of array [0..7] of bits[8]
```
Open in first dimension, fixed 8 elements in second.

Open arrays are important for procedures that operate on
variable-length data and for ghost arrays in specifications.

## NOTE: CHP scoping rules — STUDY FCSP CAREFULLY

FCSP has specific rules about which constructs introduce
new scopes.  Selection brackets [ ] and repetition *[ ]
introduce new scopes — variables declared inside a branch
are local to that branch.

```
*[ [ #L -> var x : bits[8]; L?x; R!x
   : #M -> var x : bits[16]; M?x; S!x   (* different x *)
   ]
 ]
```

Each branch has its own `x`.  The scope ends at the branch
boundary.

The FCSP reference must be studied carefully for the exact
rules on: which constructs introduce scopes, variable
lifetime within selections and loops, whether loop
variables persist across iterations, etc.  These rules
must be copied exactly.

## NOTE: CHP loop semantics

`<i : N : body>` is a counted runtime loop.  N is evaluated
once at loop entry (as in M3 FOR loops).  i runs from 0 to
N-1, is read-only inside the body, and is scoped to the loop.
If N = 0, zero iterations.  N does NOT have to be an
elaboration-time constant.

`<,i : N : body>` (parallel replication) requires N to be an
elaboration-time constant because it creates N parallel
processes.  You cannot create a runtime-determined number of
parallel processes in hardware.

## NOTE: Procedures and tasks

Return value: assign to procedure/task name (Pascal convention,
not M3 RETURN).  No early return.  Procedure always runs to
`end`.  This prevents hidden exit points and incomplete
channel protocols in tasks.

Void procedures: no return type annotation needed, just don't
assign to the name.

Tasks in interfaces: legal but usually uninteresting, since
ports are not in scope at interface level.  Tasks that access
ports are declared in modules inside chp blocks.

## NOTE: Selection syntax clarification

The human review line 266 ("in CAST, [] must be nondeterministic")
is retracted.  The actual rule:

- `[ g1 -> S1 : g2 -> S2 ]` — NONDETERMINISTIC (Dijkstra).
  Multiple guards may be true; any matching branch may execute.
  This is the normal form for specifications.

- `[ g1 -> S1 [] g2 -> S2 ]` — DETERMINISTIC (Martin/FCSP).
  Guards must be mutually exclusive.  Programming error if
  multiple guards are true simultaneously.

Specs should normally use `:` (nondeterministic).
Implementations use `[]` (deterministic, exclusive guards).

## OPEN-7: Formalized contracts — RESOLVED

**Decision:** Contracts (assume/guarantee) are formalized
as boolean expressions, not just strings.  They are
specifications for the proof system, not runtime checks.

Contracts are boolean expressions over ghost variables,
port values, and procedure calls.  They are NOT evaluated
at simulation time — they may reference expensive or
abstract computations that only make sense in a proof
context (e.g., universal quantifiers).

```
ghost var sent_count : nat;
ghost var recv_count : nat;

guarantee no_loss : sent_count = recv_count;
guarantee sorted : forall(i : nat[0..N-2], buf[i] <= buf[i+1]);
```

The proof system must discharge each guarantee.  CDB-3
tracks whether each contract has been proved and at what
trust level.

The interpreter does not check contracts by default.
Cheap, evaluable contracts may optionally be checked at
simulation time as a sanity check, but this is never
required — the contract's purpose is the proof obligation.

Contracts may call procedures.  They typically reference
ghost variables, which carry the temporal/historical
information that makes the contracts meaningful.

**Still open:** Exact syntax for quantifiers and other
proof-oriented constructs in contract expressions.  May
want to study Eiffel, SVA, and TLA+ for syntax ideas,
but the core decision is made: contracts are formal
expressions, not strings.
