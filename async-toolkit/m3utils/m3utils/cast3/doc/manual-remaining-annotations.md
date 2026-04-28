# Manual Annotations — Remaining Items

From manual-annotations-20260426.md, these have NOT been applied
to cast3-manual.tex as of commit fa367eb3c.

## 1. Cover: Move parenthetical to Conventions

The cover page has a parenthetical remark. Move it to Chapter 21
(Conventions). This was the first annotation on the printed copy.

## 2. §6.2 Declarations in Interfaces: process type declarations

The list of things an interface may contain (items 1-9) does not
explicitly mention process type declarations. Item 1 says "type
declarations — concrete or opaque" which covers it implicitly,
but the annotation specifically asked: "Should `type T <: process
(...)` be listed as item 10?"

Add a note or sub-bullet under item 1 clarifying that opaque
process types are the most common use of opaque type declarations
in interfaces.

## 3. §7.3.1 Exports vs. Reveal: revelations not restricted to backing module

The annotation says: "Types/consts: these revelations need not
come from the 1:1 matching intf:module." Type revelations and
const definitions can come from any module that exports the
interface, not just the like-named backing module.

This is not stated in the manual. Add it to §7.3.1.

## 4. §10.1.5 Return Value: relocate

The annotation says: "It doesn't belong here." The return value
section should be relocated — perhaps to §10.1.3 Body or merged
with the procedure signature description, since the return value
is part of the signature, not a separate concept.

## 5. §11.2 Process Implementation: module-only rule

The annotation says: "chp, subcells, prs should be stated as
module-only (interfaces declare, modules implement — process
bodies are implementation). env is less clear."

Add an explicit statement that chp{}, subcells{}, prs{}, and
env{} blocks may only appear in modules (inside a reveal of a
process type). They are implementation constructs and cannot
appear in interfaces.

## 6. §11.4.4-6 Shared arrays: three forms + synthesis restriction

The annotation describes three forms of shared arrays that need
to be explained:

1. `shared array [0..N-1] of bits[W]` — whole array shared,
   one writer/reader at a time for the whole thing.
2. `array [0..N-1] of shared bits[W]` — each element
   independently shared, per-element atomicity.
3. `array [0..N-1] of shared bits[1]` — the FCSP case,
   single-bit atomicity, the only synthesizable form today.

CHP-3 semantics allows shared of any type. The single-bit
restriction is an implementation/synthesis constraint, not a
language constraint. Document it that way.

Also add to §11.4.6 Synthesis: "Synthesis of shared variables
will only target designs that follow FCSP's shared variable
semantics or a restricted style subset."

## 7. §12.8.1 Selection Statement: else is semantic

The annotation says: on `else` being interpreted as
¬G₀ ∧ ¬G₁ ∧ ... ∧ ¬Gₙ — annotate "semantically." The else
guard is semantically (not syntactically) the conjunction of
negated guards. Add the word "semantically" or a note
clarifying that else is not a syntactic expansion but a
semantic equivalence.

## 8. §20.3.2 Compiler/Interpreter Relationship: font issue

The annotation notes a font issue in the text on this page.
Check for inconsistent font usage in §20.3.2 and fix.

## 10. §9.4 Import Semantics: circular dependency definition

The manual says "Circular imports are rejected" but doesn't
define what makes a dependency circular. The doc agent's F19
fix says file-level, but this is too coarse.

The circularity check should be on the INTERFACE DECLARATION
dependency graph, not the file import graph. Specifically:

- Fetch's interface can reference types from Decode's interface,
  and Decode's module can reference Fetch's interface — this is
  NOT circular. It's mutual implementation dependency, which
  is fine.
- Fetch's interface referencing Decode's interface, which
  references Fetch's interface for a type definition — this IS
  circular (type dependency loop).

The elaborator must process interface declarations first
(types, constants, signatures), then module bodies. A cycle
in the interface-level type dependency graph is a static error.
Mutual imports at the file level are legal as long as the
interface declarations don't form a cycle.

This follows M3's model: interfaces are elaborated before
modules, and only declaration-level dependencies matter for
cycle detection.

The dependency graph is on FULLY INSTANTIATED interface names.
A generic interface may depend on itself at a different
instantiation:

  interface Pipeline(N : nat);
    import Pipeline(N-1);  (* legal: Pipeline(5) -> Pipeline(4) -> ... -> Pipeline(0) *)
    ...
  end Pipeline.

This is a finite chain, not a cycle. The elaborator unrolls it.
If the chain doesn't terminate (no base case), the elaborator
loops — that's acceptable (no termination proof obligation).
But Pipeline(5) depending directly or indirectly on Pipeline(5)
— the same instantiation — is a cycle and must be rejected.

Document this in §9.4 with examples:

Legal:
- Pipeline(N) imports Pipeline(N-1) (recursive descent)
- Fetch and Decode both importing PipelineTypes, and each
  other's interfaces for port compatibility (mutual import,
  no interface-level type cycle)

Illegal:
- Pipeline(N) imports Stage(N) which imports Pipeline(N)
  (same instantiation in the cycle)

## 11. §4.1.1: "All expressions compute in unbounded integer" misplaced

The statement "All expressions compute in unbounded integer; the
storage type at assignment determines checking" appears at line
616-617, inside §4.1.1 (Checked Naturals: nat[lo..hi]). This
rule applies to ALL types, not just nat. It is correctly stated
in the chapter introduction (line 595-596) and in §4.1.7
Expression Semantics (line 720-721).

Remove the copy from §4.1.1 (nat). Move it to §4.1.7 Expression
Semantics (which already has the detailed version) or to a
position after the int subsection, since int is the unbounded
type that all expressions compute in. Not in the nat subsection
— nat is a checked subrange, not the type expressions compute in.

## 12. Default initializer: state the rule ONCE, correctly

The default initializer for any type is determined by the
standard initialization rules. These rules must be stated
ONCE in the manual, in §4.2 (Default Initializers), and
every other location must cross-reference §4.2 instead of
restating the rules.

Currently the rules are restated (incorrectly) in at least:
- §4.5 Record Types, line 852: "0 for integers"
- §12.1 Variable Declaration (inside \replaced{} old text)

All inline restatements must be replaced with a cross-reference
to §4.2: "the type's default value (see §4.2)."

The §4.2 table itself must state the rule correctly:

  Default initializer is 0 if the type includes 0.
  Otherwise it is first(T).

That is the complete rule. Examples:
- nat[8] (= nat[0..255]): includes 0 → default is 0
- bits[32]: includes 0 → default is 0
- int: includes 0 → default is 0
- bool: includes false (= 0) → default is false
- nat[5..10]: does NOT include 0 → default is first(T) = 5
- enum { red, green, blue }: first(T) = red (ord 0) → default is red
- string: default is "" (not numeric, separate rule)

All inline restatements of the rule must be replaced with a
cross-reference to §4.2: "the type's default value (see §4.2)."

Known wrong instances:
- §4.5 Record Types, line 852: "0 for integers, false for bool,
  "" for string, first(T) for enumerations" — replace entire
  inline list with cross-reference to §4.2.
- §12.1 Variable Declaration, line 2304 (inside \replaced{}
  NEW text): says "first(T)" which is ALSO WRONG. The correct
  rule is: 0 if the type includes 0, otherwise first(T).
  Replace the entire inline restatement with a cross-reference
  to §4.2.

PERSISTENT PROBLEM — this has been discussed multiple times
and the corrections keep not sticking. The doc agent must get
this right.

## 13. §4.6 Enumeration Types: add number(T)

The enumeration types section lists first(T) and last(T) but
does not list number(T). Add it — number(T) returns the number
of values in the enumeration. This is needed for array indexing
by enum type (e.g., array Color of T has number(Color) elements).

## 14. §4.7 Set Types: integer subranges as base type

Line 924 says "A subset of an enumeration" — this omits
integer subranges. The added text (line 929-930) correctly
says "ordinal type (enumeration or integer subrange)" but
the original sentence on line 924 contradicts it.

Fix line 924: replace "A subset of an enumeration" with
"A subset of an ordinal type (enumeration or integer subrange)."

This was specifically requested before (F9 disposition) and
the added text partially fixed it, but the original sentence
was not updated.

## 15. Remove "ports normally carry scalars or records"

Line 1114-1115: "ports normally carry scalars or records, so
this is uncommon." This is an editorial opinion, not a language
rule. Remove it — it's not relevant to the LRM.

## 16. Remove "The preferred style is to return result records"

Line 1728-1729: "The preferred style is to return result records
rather than + parameters for multi-valued results." This is
style advice, not a language rule. Remove it from the LRM.

## 17. §10.2 Tasks: dangling "This" on page 36

Line 1972: "This is a requirement of the compilation model,
not an optimization choice." — "This" is ambiguous. It follows
a sentence about designator aliasing but refers to task
inlining. Rewrite to: "Task inlining is a requirement of the
compilation model, not an optimization choice."

## 18. §10.1.6: remove "helpers"

Procedures declared inside CHP are described as runtime
"helpers." Remove "helpers" — it's informal and diminutive.
They are runtime-only procedures (as opposed to module-level
procedures which are elaboration-time evaluable).

## 19. Task declaration site: top of CHP body only

The grammar (line 4030-4035) currently allows task_decl inside
block_decls, which can appear inside any block within a CHP
body. This means tasks can be declared deep inside nested
blocks, alongside var declarations.

This is wrong. Following FCSP (where tasks are "functions"
declared at the top of the process body):

- Tasks MUST be declared at the very top of a chp{} body,
  BEFORE any var declarations.
- Tasks CAN see the ports of the enclosing process.
- Tasks CAN see generic parameters (from the enclosing
  interface).
- Tasks CAN see module-level types and constants.
- Tasks CANNOT see var declarations.

The grammar needs a separate production for the top of a CHP
body that allows task and procedure declarations but separates
them from the runtime var declarations:

  <chp_body> ::= { <chp_top_decl> } <chp_runtime>

  <chp_top_decl> ::= <task_decl>
                    | <proc_decl>
                    | <type_decl>
                    | <const_decl>

  <chp_runtime> ::= { <var_decl> } 'begin' <chp_stmt_seq> 'end'
                   | <chp_stmt_seq>

This enforces the ordering: tasks/procedures/types/consts first,
then vars and executable code. No task_decl inside block_decls.

The manual (§10.2 Tasks) must state this restriction clearly:
"Tasks are declared at the top of the chp{} body, before any
variable declarations. They cannot reference runtime variables
from the enclosing scope."

## 20. Process type subtyping: T <: U, not just T <: process (...)

Currently the only legal opaque process bound is the anonymous
form `type T <: process (-L : port ...; +R : port ...);`. This
is nonsensical — it declares an anonymous process type inline
just to serve as a bound. There is no way to say "T is a
subtype of an existing process type U" and inherit U's ports
and tasks.

Fix: allow `type T <: U` where U is an existing process type
(concrete or opaque). T inherits:
- U's ports
- U's tasks (analogous to M3 method inheritance)

The module providing T's body can:
- Add new ports (if the type is concrete, not opaque)
- Add new tasks
- Override inherited tasks (like M3 method overrides)

This makes tasks analogous to M3 methods: they are declared
in the interface as part of the process type contract, and
the module provides (or overrides) the bodies.

The anonymous `process (...)` form is still legal — it's the
base case (like M3's ROOT). But most process types should
subtype from a named parent.

Questions that need to be addressed in the manual:
- Can you ADD ports in a subtype?
- Can you OVERRIDE tasks? Rules?
- Where are task declarations placed — interface level?
- Interaction with generics?

## 21. §11.3.2: "The type system is orthogonal to the module system" misplaced

Line 2112-2115: this sentence is in §11.3.2 (Reveal with Inline
Port List), which is about a specific syntactic form. The
statement about type/module orthogonality is a general design
principle — it belongs in the Types chapter (§4) or in the
Introduction (§1.3 Key Design Decisions), not buried in a
subsection about reveal syntax.

Move it to §1.3 or §4.4 (Type Equivalence).

## 22. §11.4.4 No Stability Guarantee: single-bit atomicity

The annotation about atomicity never made it into the manual.
The only data type that can be depended on to be atomic is a
single bit. All wider types (multi-bit integers, records,
arrays) have NO atomicity guarantee — a reader may see a
partially-updated value if the writer changes it concurrently.

This must be stated explicitly in §11.4.4. It is the
fundamental hardware reality that shared variables model.

## 23. §12.2 Assignment: remove "lvalue"

The word "lvalue" appears in §12.2. CASTCHP-3 follows M3
terminology: "writable designator", not "lvalue" (which is
C terminology). Replace all occurrences of "lvalue" in prose
with "writable designator."

(Note: "lvalue" in the grammar nonterminal name is a different
matter — that's an internal parser name, not user-facing prose.)

## 24. §2.3 / §12.14: Replicated selection does NOT require constant bound

Also fix §12.14 (Replicated Selection) which mentions the
elaboration-time constant requirement. Wrong — see below.

## 25. §13.17 Type Operations: number() missing from table

The type operations table (lines 3058-3073) lists bitsize,
bytesize, first, last, succ, pred, ord, val, rep, abstract,
decode — but NOT number(). Add:

  number(T)    Number of values in ordinal type T
  number(a)    Number of elements in array a

This was added to the built-in functions table elsewhere but
is missing from the type operations table where it belongs.

## 26. Ghost types: rename and clarify

Rename the ghost-only types to have ghost_ prefixes:
ghost_set, ghost_seq, ghost_map, ghost_option. These are
explicitly different types from non-ghost `set of T`.

The ghost types are:

  ghost_seq of T     ordered sequence (trace)
  ghost_set of T     mathematical set with = membership
  ghost_map from K to V   key-value mapping
  ghost_option T     nullable value (some/none)

ghost_set membership is defined by the `=` operator.
`ghost_set of T` is legal when T has decidable equality —
which is all concrete types in CASTCHP-3:
- integers (nat, int, bits, sbits): numeric equality
- bool: true/false
- enums: same ordinal value
- records: structural (field-by-field, all fields equatable)
- arrays: element-by-element, all elements equatable

Types WITHOUT decidable equality (process types, channel
types) cannot be elements of ghost_set. This is a static
error.

ghost_map requires decidable equality on K (for lookup).
No restriction on V.

ghost_seq has no equality restriction on T (sequences are
ordered; membership is not the primary operation).

ghost_option has no restriction on T.

The non-ghost `set of T` is unchanged — T must be ordinal
with bounds known at elaboration time.

Ghost variables can also use all regular types without
synthesis restrictions: `ghost var total : nat` is unbounded.

Update the ghost chapter, the grammar (replace `set` with
`ghost_set` etc. in ghost contexts), and the reserved word
list.

## 27. References: strengthen bibliography

The bibliography has 9 entries. The FCSP manual has 13,
several of which are missing from the CASTCHP-3 manual.

Missing references (from the FCSP bibliography):

- Martin 1985: "The probe: An addition to communication
  primitives." Information Processing Letters 20, pp 125-130.
  (Defines probe semantics — CHP-3 uses probes extensively.)

- Martin 1986: "Compiling communicating processes into
  delay-insensitive VLSI circuits." Distributed Computing 1.
  (The foundational CHP-to-circuits paper.)

- Martin 1991: "Synthesis of Asynchronous VLSI Circuits."
  Caltech CS-TR-93-28.
  (The comprehensive CHP reference — this is THE CHP paper.)

- Nelson 1991: "Systems Programming with Modula-3."
  Prentice-Hall.
  (The M3 book, more detailed than SRC-RR-52.)

- Hoare 1978: "Communicating sequential processes."
  CACM 21(8).
  (The original CSP paper. The manual cites Hoare 1985 book
  but not the original 1978 paper.)

- Dijkstra 1975: "A Discipline of Programming."
  (The book, not just the CACM guarded commands paper.)

Also: many sections say "following FCSP" or "per M3" without
specific section references. Each such reference should cite
the specific section: "following FCSP [1] §2.7" not just
"following FCSP [1]".

## 28. Remove §12.15 Scheduling Pragmas

The entire "Scheduling Pragmas" section (lines 2710-2748) is
hallucinated. Remove it. The pragma names (schedule_together,
insert_skid, max_cycles, serialize) are not part of the
language specification.

The earlier annotation (and the current manual text) classified
replicated selection `([] i:N: guard)` as elaboration-time,
requiring a constant bound. This is wrong.

Only parallel replication `(, i:N: body)` requires a constant
bound — it creates N concurrent processes, which must be known
before execution starts (the scheduler allocates them).

Replicated selection generates a guard list. There is no reason
the bound must be constant. The runtime counted loop
`(; i:N: body)` already allows runtime N (evaluated once at
entry). Replicated selection should work the same way: evaluate
N once, generate N guards, evaluate them.

Fix:
- §2.3 The Boundary: remove replicated selection from the
  elaboration-time construct list. Only parallel replication
  requires constant N.
- §12.12 or wherever replicated selection is documented:
  state that N is evaluated once at entry and need not be
  a constant. Same as counted loops.

## 14. Overlapping array assignment with slicing: interpreter note

The M3 rule (SRC-RR-52 §3 p.18) that overlapping subarray
assignment behaves "as if" a temporary copy is made is
guaranteed in the compiled code by M3's `Copy_n(overlap := TRUE)`
which generates `memmove` semantics at the backend level
(see m3front/src/misc/CG.m3 line 3167).

The interpreter does NOT go through M3's backend. When the
interpreter assigns one array slice to an overlapping slice
of the same array (e.g., `a[0..5] := a[3..8]`), it must
implement the overlap guarantee itself — either by copying
through a temporary, or by choosing the copy direction
(forward vs backward) based on whether source and target
overlap.

Add a footnote or implementation note in the manual at §4.3
(Assignability, where the overlapping subarray rule is stated)
noting that this is an implementation obligation for all
backends, not just the M3 native backend. The interpreter
must handle it explicitly.

## 9. §20.7 External Processes: ref. cspc compiler internals

The annotation says: "ref. cspc compiler internals" — the
external process mechanism should reference or be consistent
with how cspc handles external processes. Add a note or
cross-reference explaining the implementation mechanism
(how the scheduler calls the foreign entry point, how
yield/resume works for external processes).
