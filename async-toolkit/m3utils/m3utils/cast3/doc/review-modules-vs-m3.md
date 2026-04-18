# Review: CHP-3 Module System vs. Modula-3 Language Definition

Reviewer: Agent D
Date: April 17, 2026
Source documents:
- CHP-3 manual: `cast3/doc/cast3-manual.tex` (2614 lines, draft April 17, 2026)
- M3 language definition: SRC-RR-52 (Modula-3 language definition, Luca Cardelli et al.)

This review checks every module-system feature that CHP-3 claims to
inherit from Modula-3, against the M3 language definition.

---

## Gap 1: Variable declarations in interfaces

**M3 says**: Interfaces may contain type, constant, exception,
variable, and procedure declarations (SRC-RR-52 §4).  VAR declarations
in interfaces are legal --- they declare global variables accessible
to any importer.

**CHP-3 says**: §6.2 lists what an interface may contain: type, const,
reveal, procedure/task signatures, external procedure/task,
assume/guarantee/invariant, and ghost var.  Regular `var` is not listed.

**Proposed fix**: Explicitly state that regular `var` declarations are
NOT allowed in CHP-3 interfaces, with a rationale (hardware has no
global mutable state).  This is an intentional departure from M3 and
should be documented as such.

---

## Gap 2: Exception declarations

**M3 says**: Exception declarations may appear in interfaces and
modules.  RAISES clauses are part of procedure signatures.  TRY/EXCEPT
provides structured exception handling (SRC-RR-52 §4, §8).

**CHP-3 says**: Not mentioned anywhere in the manual.  No `exception`
keyword, no RAISES clause, no TRY/EXCEPT.

**Proposed fix**: Add a sentence in the introduction or §1.3 ("Key
Design Decisions") noting that CHP-3 does not support exceptions.
Errors are handled through `abort` (§12.6), assertions (§12.11),
and division-by-zero checked runtime errors.

---

## Gap 3: Module extends (documented in parser, absent from manual)

**M3 says**: M3 has no "extends" concept for modules.  Generic
modules are instantiated via `GENERIC MODULE ... END`, producing
a concrete module.

**CHP-3 says**: The parser (`cast3.y` line 20) accepts
`module Name extends ParentName; extends_body end Name.` with
replace and subcell declarations.  The reserved word `extends`
appears in §3.3.  But neither the manual prose nor the grammar
chapter mentions `module extends`.

**Proposed fix**: Either (a) add a full chapter documenting
`module extends` --- syntax, semantics, replace clauses,
relationship to M3 object types --- or (b) if this feature is
experimental/unstable, add a note that it exists in the parser
but is not yet part of the language specification.  Currently it
is invisible to anyone reading only the manual.

---

## Gap 4: Opaque type bound must be stated

**M3 says**: An opaque type declaration `TYPE T <: S` requires S to
be a reference type or an object type.  The bound constrains what
operations are available on T without knowing its concrete definition
(SRC-RR-52 §4).  M3 allows `T <: REFANY` (minimal bound) or
`T <: SomeObject` (richer bound with methods).

**CHP-3 says**: §6.2 shows `type T <: process (...)` where the bound
is a process type with a port list.  This makes sense for hardware:
the bound carries port signatures.  But the manual does not discuss:
- What bounds are legal besides `process (...)`?
- Can a non-process opaque type exist (e.g., `type T <: record ... end`)?
- Is the process-type bound the ONLY legal bound?

**Proposed fix**: Explicitly state what opaque type bounds are legal.
If only `process(...)` is allowed, say so.  If record types or other
bounds are allowed, show examples.  M3's rule is clear ("must be a
reference type"); CHP-3's rule should be equally clear.

---

## Gap 5: M3 substitution rule for generics not explained

**M3 says**: Generic instantiation works by textual substitution:
the formal parameter is replaced by the actual argument throughout
the generic body.  The resulting code is then type-checked as if
it had been written directly.  This is crucial for understanding
type errors in generic instantiations (SRC-RR-52 §12).

**CHP-3 says**: §8.3 says "Instantiation substitutes actual parameters
for formals throughout the generic body."  This is correct but minimal.
It does not explain:
- When type-checking occurs (before or after substitution?)
- Whether substitution is textual or semantic
- What happens when an actual argument is itself a parameterized
  interface (the composability in §8.3.1 implies semantic, not textual)

**Proposed fix**: Add a paragraph in §8.3 explaining that instantiation
is semantic substitution followed by type-checking of the result.
Mention that this differs from M3's textual substitution: CHP-3 can
compose parameterized interfaces as actuals (§8.3.1), which requires
semantic substitution.  This is a meaningful design choice worth
documenting.

---

## Gap 6: No READONLY parameter mode

**M3 says**: Three parameter modes: VALUE (copy), VAR (reference,
read-write), READONLY (passed by reference for large values, by value
for small; callee cannot modify) (SRC-RR-52 §6).  READONLY is the
preferred mode for input parameters --- it avoids copy cost while
preventing modification.

**CHP-3 says**: §10.1.4 lists three modes: `-` (value/in), `+` (out),
`+-` (VAR/in-out).  The `-` mode makes a copy ("callee gets a local
copy and can modify it").  There is no READONLY equivalent.

**Proposed fix**: Document this as an intentional departure.  In M3,
READONLY matters for performance (avoiding copies of large records).
In CHP-3, elaborate-time procedures operate on small values (integers,
booleans) so the distinction is less important.  If a READONLY mode
is intended for the future, note it.  Otherwise, state that `-` serves
both M3's VALUE and READONLY roles.

---

## Gap 7: No UNSAFE keyword or unchecked features

**M3 says**: M3 has UNSAFE modules and interfaces that can use
LOOPHOLE, ADDRESS, UNTRACED REF, and other unchecked features
(SRC-RR-52 §4).

**CHP-3 says**: Not mentioned.

**Proposed fix**: Add a brief note (one sentence) that CHP-3 has
no unsafe modules.  All code is checked.  This is obvious but
stating it prevents confusion for M3 programmers reading the spec.

---

## Gap 8: Multiple FROM imports not documented

**M3 says**: `FROM I IMPORT x, y, z` brings multiple names from one
interface into scope (SRC-RR-52 §4).

**CHP-3 says**: §9.3 shows only single-name selective import:
`from HalfFP import fp_struct;` and
`from HalfFP import BIAS as HALF_BIAS;`.  The grammar (§18.4) confirms:
`<import_stmt> ::= 'from' <ident> 'import' <ident> ['as' <ident>] ';'`
--- this is one name per `from` statement.

**Proposed fix**: State explicitly whether multiple names per `from`
statement are supported.  If only one name per statement is allowed,
show the workaround (multiple `from` statements).  If multiple names
are intended, update the grammar to accept a list.  M3's multi-name
form is convenient; if CHP-3 omits it, the omission should be noted.

---

## Gap 9: No IMPORT list (M3's multi-module import)

**M3 says**: `IMPORT A, B, C;` imports three interfaces in one
statement (SRC-RR-52 §4).

**CHP-3 says**: The grammar shows one import per statement:
`'import' <ident> ['as' <ident>] ';'`.  No comma-separated list.

**Proposed fix**: Document that each import is a separate statement.
This is a minor syntactic simplification but should be noted since
M3 allows lists.

---

## Gap 10: Default parameter direction not documented

**M3 says**: In M3, omitting the mode keyword gives VALUE mode by
default.

**CHP-3 says**: §10.1.4 says directions precede parameter names,
but the grammar (§18.7) shows `<direction> ::= '-' | '+' | '+-' | ε`.
The epsilon means direction can be omitted.  But the manual text never
says what the default direction is when omitted.

**Proposed fix**: State that the default parameter direction when
omitted is `-` (value/in), matching M3's default VALUE mode.  Or if
the default is different, state what it is.

---

## Gap 11: Compilation unit vs. M3's one-interface-per-file rule

**M3 says**: Each M3 source file contains exactly one interface or
one module.  The file name must match the unit name.  This is a
firm rule in SRC-RR-52 §4.

**CHP-3 says**: §17 states "Multiple interfaces and modules may
appear in the same file."  This is a deliberate departure from M3.
The import rule says `import X` looks for `X.cast3`.

**Proposed fix**: The CHP-3 rule is stated but the implications
need clarification:
- If `A.cast3` contains interfaces A, B, and C, can `import B`
  find B even though it lives in `A.cast3`?
- Or must the file name match at least one of the contained units?
- What if two files both define the same interface name?

Document the file-name resolution rule precisely.  M3's rule is
trivial (name = file); CHP-3's multi-unit rule requires a clear
lookup algorithm.

---

## Gap 12: Reveal in interfaces — scope rules

**M3 says**: A revelation in an interface is visible to any module
that imports that interface.  Revelations are not transitive --- if
module A imports interface I which contains a revelation, A sees the
revelation but A's clients do not unless they also import I
(SRC-RR-52 §4).

**CHP-3 says**: §7.2.3 says revelations can appear in both interfaces
and modules.  It shows the typical pattern (interface declares opaque,
module reveals concrete, optional partial reveal in another interface).
But it does not explain:
- Scope: is a reveal visible only to importers of the containing
  interface/module?
- Transitivity: if A imports B which reveals T, does A see the
  revelation?

**Proposed fix**: Add a paragraph on revelation scope.  State that
a reveal in interface I is visible in any scope that imports I
(matching M3).  State that revelations are not transitive.

---

## Gap 13: M3 object types — not addressed

**M3 says**: Object types are a core part of M3's type system: they
support method dispatch, inheritance, and are the primary mechanism
for polymorphism.  Opaque types are typically bounded by object
types (SRC-RR-52 §4).

**CHP-3 says**: No mention of objects, methods, or inheritance
anywhere.  Process types serve the role of objects (they have state
and behavior), but they use channel-based communication rather than
method dispatch.

**Proposed fix**: Add a note in the introduction or "Heritage" section
explaining that CHP-3 replaces M3's object system with process types
and channel-based communication.  This is a major architectural
decision that should be stated explicitly.  "Module extends" (Gap 3)
appears to serve some of the role of inheritance but is undocumented.

---

## Gap 14: NEW for process instantiation

**M3 says**: `NEW(T)` allocates a new object of type T, initializing
its fields and calling its init method (SRC-RR-52 §4).

**CHP-3 says**: The reserved word `new` is listed (§3.3) and appears
in the grammar as part of subcells instance declarations.  But the
manual does not have a section explaining `new` --- when it can be
used, what types it can instantiate, how ports are bound, or how it
differs from M3's NEW.  The subcells section (§11.6) shows instance
syntax `var inst : Module(args).T(ports);` which implicitly creates
a process instance, but `new` as an explicit operator is unexplained.

**Proposed fix**: Either (a) document `new` as a keyword for explicit
process instantiation, or (b) if `new` is not currently used (all
instantiation happens via subcells `var` declarations), state that
explicitly and note it is reserved for future use.

---

## Gap 15: Module body structure — var declarations

**M3 says**: A module body (the section between BEGIN and END)
contains executable statements.  Declarations (TYPE, CONST, VAR,
PROCEDURE) appear before BEGIN (SRC-RR-52 §4).

**CHP-3 says**: The grammar (§18.2) shows the module body section
between `begin` and `end Name.` with no contents specified —
the body items (reveal, const, type, proc, task) appear BEFORE
`begin`.  But the manual never explains what goes between `begin`
and `end`.  In M3, this is where module initialization code goes
(executed once when the module is loaded).

**Proposed fix**: Explain that the `begin...end` section of a module
contains elaboration-time initialization statements, or is empty.
Show an example of a module with and without initialization.  If
CHP-3 modules have no initialization section (i.e., `begin end` is
always empty), state that explicitly.

---

## Gap 16: Declaration ordering within a scope

**M3 says**: All declarations in a scope are visible throughout the
scope, regardless of textual order.  This is stated clearly in
SRC-RR-52 §4: "The declarations of a scope are unordered."

**CHP-3 says**: This rule appears in three places:
- §10.1.7 (mutual recursion): "All declarations in a scope are
  visible throughout that scope regardless of textual order (M3 rule,
  SRC-RR-52 §4)."
- §12.16 (blocks): "All declarations are visible throughout their
  enclosing scope regardless of textual order (M3 rule)."
- §17 (compilation unit): "Declarations are visible throughout
  their enclosing scope (no ordering requirement within a scope)."

This is adequately documented, spread across three locations.  No gap.

---

## Gap 17: Qualified name dot ambiguity resolution

**M3 says**: M3 uses dot only for record field access and method
calls.  Qualified names use dot with an interface name prefix
(`I.T`).  The parser resolves by checking whether the prefix names
an interface (SRC-RR-52 §4).

**CHP-3 says**: §1.3 item 5 says "Dot everywhere" — dot is used for
both qualified names and record field access.  §9.4 says "Context
resolves."  But the manual does not explain HOW context resolves:
- Is it a parser-time or elaboration-time disambiguation?
- What happens when a local variable shadows an interface name?
- Can chained dots occur (e.g., `A.B.C` where A is an interface,
  B is a record type, C is a field)?

**Proposed fix**: Add a paragraph in §9.4 or the types chapter
explaining the disambiguation rule.  In M3, the prefix is always an
interface name (since modules and interfaces are in their own
namespace).  In CHP-3, where dots serve double duty, the rule must be:
the leftmost name is looked up in the value namespace first; if not
found, it is treated as an interface qualifier.  State this explicitly.

---

## Gap 18: Deeply nested generic composition — type identity

**M3 says**: Two instantiations of the same generic with the same
actual parameters produce the same types.  Type identity for generic
instantiations is structural (SRC-RR-52 §12).

**CHP-3 says**: §8.3.1 shows composable instantiation
(`Pipeline(8, SkidBuffer(8, 2))`) but does not discuss type identity.
Is `FIFO(WordData, 4).T` the same type wherever it appears?  If two
files both write `interface X = FIFO(WordData, 4) end X.`, are X.T
in each file the same type?

**Proposed fix**: State the type identity rule for generic
instantiations.  Either structural (same generic + same actuals =
same type) or nominal (each instantiation site produces a distinct
type).  This matters for port compatibility and assignment.

---

## Gap 19: Const declarations in modules

**M3 says**: CONST declarations in modules are private to the module
(not exported through any interface) unless the interface also
declares them (SRC-RR-52 §4).

**CHP-3 says**: §18.2 shows `<const_decl>` as a `<module_body_item>`.
§6.2 shows `const` in interfaces.  But the manual does not explain
the visibility of module-level constants:
- Is a const in a module visible only within that module?
- Can a const be exported (matching an interface-declared const)?
- Can a module define a const that an imported interface declared?

**Proposed fix**: Add a paragraph in §7 or §6 explaining that a
module may define constants matching those declared in its exported
interfaces, and that constants defined only in the module are private
to the module.

---

## Gap 20: Procedure body obligation for exported interfaces

**M3 says**: A module that exports an interface must provide bodies
for all procedures declared in that interface (SRC-RR-52 §4).  This
is a linker-time (or elaboration-time) check.

**CHP-3 says**: §7.3 item: "The module must provide bodies for all
procedures declared in the exported interfaces, and definitive
revelations for all opaque types."  This is stated correctly.

However, the manual does not address:
- What if a procedure body's signature doesn't match the interface
  signature?  (M3 requires exact match.)
- What if the module provides a procedure body for a name not
  declared in any exported interface?  (In M3, such procedures are
  private.)

**Proposed fix**: Add a sentence clarifying that procedure signatures
must match exactly (same parameter types, same return type) and that
procedures not declared in any exported interface are module-private.

---

## Summary

| # | Topic | Status |
|---|-------|--------|
| 1 | Var in interfaces | Intentional departure — needs documenting |
| 2 | Exceptions | Not supported — needs documenting |
| 3 | Module extends | In parser, absent from manual |
| 4 | Opaque type bounds | Under-specified |
| 5 | Generic substitution rule | Minimal — needs expansion |
| 6 | READONLY mode | Not supported — needs documenting |
| 7 | UNSAFE modules | Not supported — needs noting |
| 8 | Multi-name FROM import | Unclear if supported |
| 9 | Multi-module IMPORT list | Not supported — needs noting |
| 10 | Default parameter direction | Not documented |
| 11 | Multi-unit files — lookup rule | Under-specified |
| 12 | Reveal scope/transitivity | Not explained |
| 13 | Object types | Replaced by processes — needs explaining |
| 14 | NEW keyword | Reserved but undocumented |
| 15 | Module begin..end body | Not explained |
| 16 | Declaration ordering | Adequate (no gap) |
| 17 | Dot disambiguation | Under-specified |
| 18 | Type identity for generics | Not addressed |
| 19 | Const visibility in modules | Not addressed |
| 20 | Procedure signature matching | Partially addressed |

19 gaps found.  None are bugs — they are documentation gaps where the
CHP-3 manual either (a) omits a feature it intentionally does not
support, or (b) under-specifies a feature it does support.  The highest
priority items are Gap 3 (module extends is implemented but invisible),
Gap 4 (opaque type bounds), Gap 11 (multi-unit file lookup), and
Gap 12 (revelation scope).
