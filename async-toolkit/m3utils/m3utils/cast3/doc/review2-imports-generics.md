# Review 2: Imports, Generics, and Scoping — CHP-3 vs M3

Reviewer: Agent D
Date: April 17, 2026
Source documents:
- CHP-3 manual: `cast3/doc/cast3-manual.tex` (April 17, 2026 draft)
- M3 language definition: SRC-RR-52
- Triage: `cast3/doc/review-triage-findings.md`

---

## Part A: Imports

### A-1: Qualified import — documented, complete

**M3 says**: `IMPORT I;` makes I's exports available as `I.x`.

**CHP-3 says** (§10.1, lines 1336–1343): `import HalfFP;` — exports
available as `HalfFP.T`, etc.

**Verdict**: Complete.  Matches M3.

---

### A-2: Multi-module import — documented

**M3 says**: `IMPORT A, B, C;` — one statement, multiple interfaces.

**CHP-3 says** (§10.1, line 1340): `import MipsTypes, MipsExecute;`
shown in example.  Grammar (§18.5, line 2624) confirms:
`<import_stmt> ::= 'import' <import_item> { ',' <import_item> } ';'`.

**Verdict**: Complete.  Matches M3.  This was triaged as L8
(previously missing, now implemented).

---

### A-3: Import with renaming — documented, complete

**M3 says**: `IMPORT I AS J;` — renames the interface qualifier.

**CHP-3 says** (§10.2, lines 1345–1351): `import HalfFP as H;` —
same semantics.  Grammar (§18.5, line 2627):
`<import_item> ::= <ident> ['as' <ident>]`.

**Verdict**: Complete.  Matches M3.

---

### A-4: Selective import (FROM) — documented, multi-name supported

**M3 says**: `FROM I IMPORT x, y, z;` — brings multiple names
into scope unqualified.

**CHP-3 says** (§10.3, lines 1353–1361): Shows both single and
multi-name forms:
```
from HalfFP import fp_struct;
from HalfFP import fp_struct, BIAS;
from HalfFP import BIAS as HALF_BIAS;
```
Grammar (§18.5, line 2625):
`'from' <ident> 'import' <import_name> { ',' <import_name> } ';'`.

**Verdict**: Complete.  This was triaged as L7 (previously missing,
now implemented).

---

### A-5: Selective import with renaming — documented

**M3 says**: `FROM I IMPORT x AS y;` — imports x under the name y.

**CHP-3 says** (§10.3, line 1358): `from HalfFP import BIAS as
HALF_BIAS;`.  Grammar (line 2629):
`<import_name> ::= <ident> ['as' <ident>]`.

**Verdict**: Complete.  Matches M3.

---

### A-6: File lookup rule — documented, gap on multi-unit files

**M3 says**: One interface or module per file.  File name must match
unit name.

**CHP-3 says** (§10.4, line 1366): `import X` looks for `X.cast3`.
No case conversion.  (§17, line 2520): Multiple interfaces and
modules may appear in the same file.

**Gap**: The manual doesn't explain what happens when `X` is defined
inside `Y.cast3` alongside `Y`.  Can `import X` find it?  Triage
finding 14 addresses this: "Default rule — `import X` looks for
`X.cast3`.  The implementation may provide additional methods."

The manual states the lookup rule but does not address the edge case.
The triage decision is clear, but it has not been incorporated into
the manual text.

**Proposed fix**: Add: "The default file lookup rule is that
`import X` searches for `X.cast3`.  If the file `X.cast3` does not
exist, the import fails.  An implementation may provide additional
search mechanisms (e.g., search paths, file lists)."  This closes
the multi-unit question implicitly: if X is in Y.cast3 and there
is no X.cast3, the default lookup will fail.

---

### A-7: Circular imports — documented

**M3 says**: Circular imports are illegal (SRC-RR-52 §4).

**CHP-3 says** (§10.4, line 1370): "Circular imports are rejected."

**Verdict**: Complete.

---

### A-8: Dot disambiguation — mentioned but under-specified

**M3 says**: Dot is used for qualified names (`I.x`) and record
field access.  Since M3 interfaces and variables live in separate
namespaces, disambiguation is straightforward: if the prefix is an
interface name, it's qualification; otherwise, it's field access.

**CHP-3 says** (§10.4, line 1371): "Dot . is used for both interface
qualification and record field access; context resolves."

**Gap**: "Context resolves" is not a specification.  The manual
doesn't state the disambiguation rule:
- Is the leftmost name looked up in the value namespace first?
- What if a local variable shadows an imported interface name?
- Can chained dots occur (`A.B.C`)?

**Proposed fix**: Add the disambiguation rule explicitly.  Suggested
wording: "When parsing `a.b`, the compiler first checks whether `a`
names an imported interface in the current scope.  If so, `a.b` is
a qualified name accessing `b` in interface `a`.  Otherwise, `a.b`
is a field access on the value `a`.  If `a` names both an interface
and a local variable, the variable takes precedence and `a.b` is
field access.  To force interface qualification in case of shadowing,
use a renamed import (`import I as I_mod`)."

---

## Part B: Generics

### B-1: No GENERIC keyword — documented

**M3 says**: Generic interfaces and modules use `GENERIC INTERFACE`
and `GENERIC MODULE` with explicit formal parameter modules
(SRC-RR-52 §12).  Instantiation produces concrete units.

**CHP-3 says** (§8.1, lines 1190–1193): "Interfaces and modules with
parameter lists are generic.  No separate generic keyword."

**Verdict**: Documented as an intentional departure.  Clear.

---

### B-2: Parameter kinds — documented, differs from M3

**M3 says**: Generic formals are modules (not types or values).
A generic module is parameterized on formal modules, and
instantiation provides actual modules.

**CHP-3 says** (§8.2, lines 1201–1222): Six parameter kinds:
`nat`, `nat[lo..hi]`, `int`, `int[lo..hi]`, `bool`, `interface`.
Value parameters are elaboration-time constants.  Interface
parameters carry types and operations.

**Gap**: This is a significant departure from M3 that is not
explicitly called out as a departure.  M3 generics are parameterized
only on modules; CHP-3 generics accept value parameters (nat, int,
bool) directly, which M3 would handle through a formal module's
constants.

**Proposed fix**: Add a note: "CHP-3's value parameters (nat, int,
bool) replace M3's mechanism of passing constants through formal
modules.  Interface parameters serve the role of M3's formal modules.
This simplification is possible because CHP-3 generics use semantic
substitution (§8.5) rather than M3's textual substitution."

---

### B-3: Instantiation syntax — documented, differs from M3

**M3 says**: `INTERFACE I = G(ActualModule) END I.` — instantiation
uses module names as actuals.

**CHP-3 says** (§8.3, lines 1224–1239):
```
interface WordFIFO = FIFO(WordData, 4) end WordFIFO.
interface WordFIFO = FIFO(Elem := WordData, Depth := 4) end WordFIFO.
```
Both positional and named parameters supported.  All parameters
must be provided (no defaults).

**Verdict**: Well documented.  Named parameters are a CHP-3 addition
over M3.

---

### B-4: Module instantiation — NOT documented

**M3 says**: Both generic interfaces and generic modules are
instantiated.  `MODULE M = G(ActualModule) END M.`

**CHP-3 says**: Only interface instantiation is shown.  The grammar
(§18.3, line 2611) shows only `<interface_inst>`.  There is no
`<module_inst>` production.

**Gap**: Can modules be instantiated?  Per triage M15, modules have
no parameter list — parameters come from the like-named interface.
So module "instantiation" is implicit: when you instantiate interface
`Buffer(8)`, the module `Buffer` is automatically instantiated with
`W = 8`.

This is a significant departure from M3 that should be made explicit:
in M3, both the generic interface AND the generic module must be
explicitly instantiated.  In CHP-3, only the interface is
instantiated; the module is instantiated automatically.

**Proposed fix**: Add a paragraph in §8: "CHP-3 has no module
instantiation syntax.  When an interface is instantiated (e.g.,
`interface Buf8 = Buffer(8) end Buf8.`), the backing module is
instantiated automatically with the same parameters.  This follows
from the rule that modules have no parameter list (§8.4) — the
module's parameters come from its like-named interface."

---

### B-5: Composable instantiation — documented, well-explained

**M3 says**: M3 does not directly allow nested generic instantiation
in the formal parameter position.

**CHP-3 says** (§8.3.1, lines 1241–1271): Full explanation of how
instantiation produces a concrete interface that can be passed as
an interface parameter.  Example: `Pipeline(8, SkidBuffer(8, 2))`.

**Verdict**: Well documented.  This is a CHP-3 innovation.

---

### B-6: Semantic substitution — documented

**M3 says**: Generic instantiation is textual substitution followed
by type-checking (SRC-RR-52 §12).

**CHP-3 says** (§8.5, lines 1322–1328): "CHP-3 uses semantic
substitution (not textual substitution as in M3).  Actual parameters
are bound to formals; the resulting scope is type-checked."

**Verdict**: Documented.  Correctly identified as necessary for
composable interface parameters.

**Minor gap**: The section is only three sentences.  It doesn't
explain what "semantic substitution" means in practice:
- Does the generic body see the actual parameter's full interface?
- Can a generic body call procedures on an interface parameter?
  (Yes — line 1220 says so, but §8.5 doesn't cross-reference it.)

**Proposed fix**: Expand §8.5 with one example showing that inside
a generic body parameterized on `Elem : interface`, the body can
reference `Elem.T`, `Elem.WIDTH`, etc., and these references are
resolved to the actual interface's exports at instantiation time.

---

### B-7: Modules have no parameter list — documented

**M3 says**: Generic modules have their own formal parameter list.

**CHP-3 says** (§8.4, lines 1273–1319): "Modules have no parameter
list.  A module's parameters come from its like-named interface."
Full example with Buffer and SkidBuffer.

**Verdict**: Well documented.  The extra-parameter pattern (declare
new interface with more parameters, export the original) is shown
with a working example.

---

### B-8: Module parameters in exports clause — documented

**CHP-3 says** (§8.4, lines 1298–1317): `module SkidBuffer exports
Buffer(W);` — W and Depth come from interface SkidBuffer.

**Gap**: The manual doesn't state what happens if the exports
clause references a parameter that doesn't exist on the like-named
interface.  E.g., is `module Foo exports Bar(X);` legal if X is
not a parameter of interface Foo?

**Proposed fix**: Add: "Parameters in the exports clause must be
names declared in the module's like-named interface."

---

## Part C: Scoping

### C-1: Declaration ordering — documented, complete

**M3 says**: "The declarations of a scope are unordered."
All declarations in a scope are visible throughout the scope
regardless of textual order (SRC-RR-52 §4).

**CHP-3 says**: Stated in three places:
- §11.7 (mutual recursion, line 1476): "All declarations in a
  scope are visible throughout that scope regardless of textual
  order (M3 rule, SRC-RR-52 §4)."
- §13.12 (blocks, line 2400): "All declarations are visible
  throughout their enclosing scope regardless of textual order
  (M3 rule)."
- §17 (compilation unit, line 2521): "Declarations are visible
  throughout their enclosing scope (no ordering requirement
  within a scope)."

**Verdict**: Complete.  Thoroughly documented.

---

### C-2: Mutual recursion — documented, complete

**M3 says**: No forward declarations needed.  Procedures in the
same scope can reference each other (follows from unordered
declarations).

**CHP-3 says** (§11.7, lines 1474–1491): Full example with
`is_even`/`is_odd`.  Explicitly states no forward declarations.

**Verdict**: Complete.

---

### C-3: Nested procedures and closures — documented, complete

**M3 says**: Nested procedures close over their enclosing scope.
Implementation uses static link (display).  Inner procedures can
read and write variables from any enclosing scope.

**CHP-3 says** (§11.8, lines 1493–1518): Full explanation with
example.  States: "Procedures close over their enclosing scope,
following Pascal and Modula-3."  Describes static link
implementation.  Shows a nested procedure referencing a variable
declared textually after it (valid because declarations are
unordered).

**Verdict**: Complete.

---

### C-4: Block structure — documented, complete

**M3 says**: A block has a declaration section (TYPE, CONST, VAR,
PROCEDURE in any order) followed by BEGIN...END with statements.
No declarations after BEGIN.

**CHP-3 says** (§13.12, lines 2377–2429): Same structure.
Four declaration kinds (var, procedure, type, const).  Any order,
freely interleaved.  "No declarations may appear after begin."
Three contexts: procedure/task body, CHP process body, inline
within CHP.

**Verdict**: Complete.  Matches M3.

---

### C-5: Revelation scope — documented (newly added)

**M3 says**: A revelation in an interface is visible to any module
that imports that interface.  Revelations are not transitive.

**CHP-3 says** (§7.2.3, lines 1090–1110): "Revelations are allowed
at the top level of both interfaces and modules.  A revelation in
an interface can be imported into any scope where the additional
type information is needed."  And: "Revelations are not transitive
(following M3): if interface A imports interface B which reveals T,
A sees the revelation only if A imports B directly."

**Verdict**: Complete.  This was Gap D-12 and triage finding 15;
now incorporated into the manual.

---

### C-6: Type equivalence — documented

**M3 says**: M3 uses structural equivalence for most types but
nominal equivalence for branded types (SRC-RR-52 §2.1).

**CHP-3 says** (§4.10, lines 665–673): "CHP-3 uses structural
equivalence: two types with the same structure are the same type.
There is no branded keyword, so structural equivalence is the
only rule.  Generics are not types — generics produce types.
Types produced by different generic instantiations are compared
structurally like any other types."

**Verdict**: Complete.  This was triage finding 16; now in the
manual.

**Minor note**: The implications for generic instantiation could
be spelled out more clearly.  If `FIFO(WordData, 4)` is
instantiated in two different files, are the resulting types
identical?  The structural equivalence rule says yes (same
generic + same actuals → same structure → same type), but an
explicit statement would prevent confusion.

---

### C-7: Variable scope in CHP loops — not explicitly stated

**M3 says**: Variables declared in a FOR loop body are scoped
to the body.  The loop variable itself is read-only and scoped
to the loop.

**CHP-3 says** (§12.13, lines 1995–2005): For counted loops:
"i is read-only, scoped to body."  For repetition loops
(§12.8, lines 1900–1918): variables declared in guarded commands
"are local to that branch" (line 1771).

**Gap**: The manual doesn't explicitly state scoping for inline
`var...begin...end` blocks inside CHP loops.  The blocks section
(§13.12) says "Variables and procedures declared in a block are
scoped to that block" (line 2427), which covers this implicitly.
But the interaction with repetition is worth clarifying: does a
`var` inside `*[ ... var x; begin ... end ]` get a fresh `x` on
each iteration?

**Proposed fix**: Add a sentence in §13.12 or §12.8: "A variable
declared inside a repetition body is freshly allocated on each
iteration of the loop.  Its value does not persist across
iterations."  This matches M3's scoping rule (each entry to a
block creates a new activation) and is important for hardware
(each iteration is a fresh handshake).

---

### C-8: Import scope — not explicitly stated

**M3 says**: An import brings names into the scope of the unit
(interface or module) containing the import statement.  Imports
at interface level are visible throughout the interface.  Imports
at module level are visible throughout the module but not
exported.

**CHP-3 says**: The manual shows imports at the top of interfaces
and modules but doesn't explicitly state where imports can appear
or their scope.

**Gap**: Can imports appear inside blocks?  Inside procedures?
The grammar (§18.1, lines 2574–2578 for interfaces; §18.2, lines
2585 for modules) shows imports only at the top level of
interfaces and modules, not inside blocks.  But this is not
stated in prose.

**Proposed fix**: Add: "Import statements appear only at the top
level of interfaces and modules, after the header and before
declarations.  They cannot appear inside blocks or procedure
bodies."

---

### C-9: Name shadowing — not documented

**M3 says**: A declaration in an inner scope may shadow a name
from an outer scope.  The inner declaration takes precedence
within its scope (SRC-RR-52 §4).

**CHP-3 says**: Not mentioned.

**Gap**: Can a local variable shadow an imported interface name
or a type name from an outer scope?  This matters for
disambiguation (see A-8) and for error detection.

**Proposed fix**: State the shadowing rule: "A declaration in an
inner scope shadows any same-named declaration in an outer scope.
The inner declaration takes precedence within its scope (following
M3).  The elaborator may warn when shadowing occurs."

---

## Part D: Cross-Cutting Concerns

### D-1: Module begin..end body — documented (newly added)

**M3 says**: The section between BEGIN and END in a module contains
executable statements run once at initialization time.

**CHP-3 says**: Not explicitly documented in the current manual
draft (the compilation-unit chapter mentions the syntax but not the
semantics).  Triage finding M13 specifies: "executed exactly once,
before first access, not re-executed on subsequent imports, may
call procedures, assign to module-level variables, run assertions."

**Gap**: The triage decision has not yet been incorporated into the
manual.  The manual shows `begin end Buffer.` in examples but never
explains what goes between `begin` and `end`.

**Proposed fix**: Add a subsection in §7 (Modules): "The
`begin...end` section of a module contains elaboration-time
initialization code.  It is executed exactly once, before the first
access to any export of the module's like-named interface.  It is
not re-executed on subsequent imports.  If no initialization is
needed, write `begin end Name.`"

---

### D-2: Constant visibility — documented (newly added)

**CHP-3 says** (§7.4, lines 1170–1182): "A const defined only
in a module is private to that module.  Interface constants have
their value at the declaration site; a module cannot provide a
value for a const declared in an exported interface."

**Verdict**: Complete.  This was triage L10; now in the manual.

---

### D-3: Procedure signature matching — documented (newly added)

**CHP-3 says** (§7.4, lines 1179–1182): "Procedure signatures in
the module must match the exported interface exactly: same parameter
types, same directions, same return type.  Procedures not declared
in any exported interface are module-private."

**Verdict**: Complete.  This was triage L11; now in the manual.

---

### D-4: Exports rules — documented, clear

**CHP-3 says** (§7.3, lines 1115–1156): Thorough documentation
including: always exports like-named interface (implicit), exports
adds to (not replaces) self-export, one module per interface, all
procedures and opaque types must be provided.

**Verdict**: Complete.

---

### D-5: Exports vs reveal — documented, clear

**CHP-3 says** (§7.3.1, lines 1158–1168): Clear distinction
between exports (backing module obligation) and reveal (subtype
claim).

**Verdict**: Complete.  This was a triage concern; now well
documented.

---

## Summary

| # | Topic | Status |
|---|-------|--------|
| A-1 | Qualified import | Complete |
| A-2 | Multi-module import | Complete (was L8) |
| A-3 | Import with renaming | Complete |
| A-4 | Selective import (FROM) | Complete (was L7) |
| A-5 | FROM with renaming | Complete |
| A-6 | File lookup rule | Documented, multi-unit edge case unstated |
| A-7 | Circular imports | Complete |
| A-8 | Dot disambiguation | Under-specified |
| B-1 | No GENERIC keyword | Complete |
| B-2 | Parameter kinds | Documented, departure from M3 not noted |
| B-3 | Instantiation syntax | Complete |
| B-4 | Module instantiation | Not documented (implicit) |
| B-5 | Composable instantiation | Complete |
| B-6 | Semantic substitution | Documented, could use example |
| B-7 | Modules have no parameters | Complete (was M15) |
| B-8 | Exports clause params | Source constraint not stated |
| C-1 | Declaration ordering | Complete |
| C-2 | Mutual recursion | Complete |
| C-3 | Closures | Complete |
| C-4 | Block structure | Complete |
| C-5 | Revelation scope | Complete (was D-12/15) |
| C-6 | Type equivalence | Complete (was 16) |
| C-7 | Variable scope in CHP loops | Not explicitly stated |
| C-8 | Import scope | Not explicitly stated |
| C-9 | Name shadowing | Not documented |
| D-1 | Module begin..end body | Triage decided but not in manual |
| D-2 | Constant visibility | Complete (was L10) |
| D-3 | Procedure signature matching | Complete (was L11) |
| D-4 | Exports rules | Complete |
| D-5 | Exports vs reveal | Complete |

**Previously-open items now resolved**: 9 items from the first review
and triage are now incorporated into the manual (A-2, A-4, B-7, C-5,
C-6, D-2, D-3, D-4, D-5).

**Remaining gaps** (7 items):
- **A-6**: Multi-unit file lookup edge case (low — triage decided)
- **A-8**: Dot disambiguation rule (medium)
- **B-2**: Generic parameter departure from M3 not called out (low)
- **B-4**: Implicit module instantiation not explained (medium)
- **C-7**: Variable re-initialization in CHP loops (medium)
- **C-8**: Import scope restriction not stated (low)
- **C-9**: Name shadowing rule not documented (medium)
- **D-1**: Module begin..end semantics not yet in manual (medium)
