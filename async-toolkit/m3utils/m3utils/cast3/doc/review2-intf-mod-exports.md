# Review: CHP-3 Interfaces/Modules/Exports vs M3 (SRC-RR-52)

Date: April 15, 2026.
Agent: C.

Comparison of every interface/module/exports/reveal feature in
CHP-3 (`cast3/doc/cast3-manual.tex`, Chapter "Interfaces" lines 927–1011,
Chapter "Modules" lines 1014–1183) against Modula-3 as specified in
SRC-RR-52.  Also checks triage findings M14, M15, M16.

---

## Gap 1: Interface declarations — what can appear

**M3 says** (SRC-RR-52 §2.5.1): An interface may contain constant,
type, exception, variable, and procedure declarations.  All
declarations in an interface are implicitly read-only to importers
(except variables, which are writable).

**CHP-3 says** (lines 953–969): An interface may contain:
type, const, var, reveal, procedure signatures, task signatures,
external procedure/task, assume/guarantee/invariant, ghost var.

**Assessment**: CHP-3 is a superset.  CHP-3 adds reveal (partial),
assume/guarantee/invariant (contracts), ghost var, task, and
external declarations — all CHP-3-specific extensions.  CHP-3
omits `exception` (CHP-3 has no exception mechanism).  No gap.

---

## Gap 2: Module syntax — parameter lists

**M3 says** (SRC-RR-52 §2.5.2): `MODULE Name EXPORTS IntfList;
... BEGIN ... END Name.`  Modules have no parameter list; generics
are a separate mechanism (`GENERIC MODULE`).

**CHP-3 says** (lines 1034–1036): "Modules have no parameter list.
Parameters come from the like-named interface."

**Assessment**: CHP-3 matches M3's principle (modules have no
parameters) but uses a different genericity mechanism.  M3 has
`GENERIC MODULE` instantiated separately; CHP-3 inherits parameters
from the like-named interface.  This is a deliberate design choice,
well-documented.  **Triage M15 is resolved** — the manual correctly
states modules have no parameter list.

---

## Gap 3: Implicit self-export

**M3 says** (SRC-RR-52 §2.5.2): "If `EXPORTS` is omitted, it
defaults to `EXPORTS Name`."  The `EXPORTS` clause, when present,
*replaces* the default — `MODULE M EXPORTS I` exports I only, not M.

**CHP-3 says** (lines 1115–1117): "A module ALWAYS exports its
like-named interface.  The `exports` clause adds additional
interfaces; it does not replace the implicit self-export."

**Assessment**: **CHP-3 diverges from M3 intentionally.**  In M3,
`MODULE M EXPORTS I` exports only I.  In CHP-3, `module M exports I`
exports both M and I.  This is the decision documented in
**triage M14** and is correctly reflected in the manual.

**Recommendation**: Add a note: "This differs from M3 (SRC-RR-52
§2.5.2), where the `EXPORTS` clause replaces the default self-export.
In CHP-3, the self-export is always implicit and cannot be suppressed."

---

## Gap 4: Exports exclusivity

**M3 says** (SRC-RR-52 §2.5.2): Multiple modules may export the
same interface.  In practice, the linker resolves which module
provides each symbol, but the language allows it.

**CHP-3 says** (line 1148): "Only one module may export a given
interface in a program."

**Assessment**: **CHP-3 is stricter than M3.**  This is a deliberate
simplification — in a hardware synthesis context, there's no linker
to resolve ambiguity, and exactly-one-backing-module is the right
constraint.  Well-documented.

---

## Gap 5: Opaque types — bound restriction

**M3 says** (SRC-RR-52 §2.2.8): `TYPE T <: U` where U can be
any traced reference type (typically `ROOT`, `REFANY`, or an object
type).  Opaque types participate in the object subtype hierarchy.

**CHP-3 says** (lines 986–994): "The only legal opaque type bound
is `process(...)`.  Non-process opaque types are not supported."

**Assessment**: CHP-3 heavily restricts M3's opaque type mechanism.
M3 has a rich object hierarchy (`ROOT`, `REFANY`, object types with
methods).  CHP-3 has only process types as opaque bounds, reflecting
the hardware domain where the key abstraction is a process with
ports.  This is a fundamental design choice, well-documented.

---

## Gap 6: Reveal — syntax and placement

**M3 says** (SRC-RR-52 §2.4.5): `REVEAL T = U` (definitive) and
`REVEAL T <: U` (partial).  Revelations can appear in any interface
or module.  Revelations are not transitive.

**CHP-3 says** (lines 1046–1110): Same two forms.  Additionally,
partial reveals can include port mapping (`reveal T <: X.T (R =>
ReadPort)`).  Revelations appear in both interfaces and modules.
Revelations are not transitive (line 1096–1098, citing M3).

**Assessment**: CHP-3 matches M3's reveal semantics and adds port
mapping — a CHP-3 extension for hardware port renaming.
Well-documented.  No gap.

---

## Gap 7: Reveal — exactly one definitive

**M3 says** (SRC-RR-52 §2.4.5): "Every program must contain
exactly one REVEAL that reveals the full definition of each opaque
type."

**CHP-3 says** (lines 1069–1071): "There must be exactly one
definitive revelation for each opaque type in the program."

**Assessment**: Exact match.  No gap.

---

## Gap 8: Module begin..end body

**M3 says** (SRC-RR-52 §2.5.2): The module body (`BEGIN ... END`)
contains initialization code executed when the module is first
loaded.  M3 specifies partial ordering of module initialization
based on import dependencies.

**CHP-3 says** (lines 1038–1043): "The begin..end section contains
elaboration-time initialization code (following M3, SRC-RR-52 §5).
It is executed exactly once, before the first access to any name
in the module's exported interfaces."

**Assessment**: CHP-3 matches M3's semantics.  The "executed exactly
once, before first access" language is consistent with M3's
lazy-initialization model.  **Missing**: CHP-3 does not explicitly
state the initialization ordering rule (M3: "a module's body is
executed after the bodies of all modules it imports").

**Proposed fix**: Add: "Module bodies are initialized in
import-dependency order: a module's body executes only after the
bodies of all modules it imports have completed."

---

## Gap 9: Constant visibility and module-provided values

**M3 says** (SRC-RR-52 §2.5): Constants declared in an interface
have their value at the declaration site.  A module can declare
private constants not visible to importers.

**CHP-3 says** (lines 1170–1177): "A `const` defined only in a
module is private to that module.  Interface constants have their
value at the declaration site; a module cannot provide a value for
a `const` declared in an exported interface.  For computed
elaboration-time values, use `var` in the interface and assign
in the module's `begin..end` body."

**Assessment**: CHP-3 matches M3 and goes further by documenting the
`var`-in-interface pattern for computed values.  No gap.

---

## Gap 10: Procedure signature matching

**M3 says** (SRC-RR-52 §2.5.2): The procedure declaration in the
module must be "identical" to the declaration in the interface
(same name, same signature).

**CHP-3 says** (lines 1179–1182): "Procedure signatures in the
module must match the exported interface exactly: same parameter
types, same directions, same return type."

**Assessment**: CHP-3 matches M3 and adds "same directions" (which
is CHP-3-specific, since M3 doesn't have port directions on
procedure parameters).  No gap.

---

## Gap 11: Var in interfaces

**M3 says** (SRC-RR-52 §2.5.1): Variables declared in interfaces
are writable by any importer.  This is generally considered bad
style but is legal.

**CHP-3 says** (lines 960–962): "var declarations (elaboration-time
variables, accessible to importers; initialized in the module's
begin..end body)."

**Assessment**: CHP-3 restricts M3's var-in-interface to
elaboration-time semantics only.  M3 allows runtime variables in
interfaces; CHP-3 limits them to elaboration-time use (computed
constants, parametric values).  This is an intentional restriction
for the hardware domain.  Well-documented.

---

## Gap 12: Import mechanism

**M3 says** (SRC-RR-52 §2.5.1): `IMPORT I` or `FROM I IMPORT x`.
Imports are by interface name only.  No parameterization on import.

**CHP-3 says** (not in the reviewed section, but documented
elsewhere in the manual, lines ~888–925): `import I(args)` imports
a parameterized interface with specific arguments.  The import
also triggers demand-driven elaboration of the backing module.

**Assessment**: CHP-3 extends M3's import with parameterization,
following the integrated generics model (no separate instantiation
step).  CHP-3 does not have `FROM I IMPORT x` — all names are
qualified (`I.x`).

**Proposed fix**: Document explicitly: "CHP-3 does not support
M3's `FROM I IMPORT x` syntax.  All imported names are accessed
via qualified syntax (`I.x`)."

---

## Gap 13: Generic interface/module — M3 vs CHP-3

**M3 says** (SRC-RR-52 §2.5.3): Generics are separate:
`GENERIC INTERFACE I(FormalIntf)` and `GENERIC MODULE M(FormalIntf)`.
Instantiation is explicit: `INTERFACE II = I(ActualIntf) END II.`

**CHP-3 says** (Chapter "Generics and Parameters", lines 1186+):
Parameters on the interface declaration itself make it generic.
No `GENERIC` keyword.  Instantiation is implicit via `import I(args)`.
Module gets parameters from its like-named interface.

**Assessment**: CHP-3 fundamentally redesigns M3's generics.  M3
uses interface-parameterized generics (formal parameters are entire
interfaces).  CHP-3 uses value-parameterized generics (formal
parameters are nat, bool, or interface references).  This is the
most significant divergence from M3 in the module system and is
well-documented.  No gap in documentation, but worth a cross-reference.

**Proposed fix**: Add a note in the generics chapter: "CHP-3's
value-parameterized generics differ from M3's interface-parameterized
generics (SRC-RR-52 §2.5.3).  M3 uses `GENERIC INTERFACE` with
interface formals; CHP-3 uses parameter lists with value formals."

---

## Triage Items

### M14: Module always exports its like-named interface

**Status**: RESOLVED.  The manual (lines 1115–1117, 1145) correctly
states: "A module always exports its like-named interface (implicit).
`exports` adds to, does not replace, the self-export."  This differs
from M3 (Gap 3 above) and is intentional.

### M15: Modules have no parameter list

**Status**: RESOLVED.  The manual (lines 1034–1036) correctly states:
"Modules have no parameter list.  Parameters come from the like-named
interface."

### M16: Worked examples — exports vs subtype

**Status**: RESOLVED.  The manual (lines 1158–1168) includes the
"Exports vs. Reveal" subsection with clear distinctions:
- `exports I(W)` — "I provide procedure bodies..."
- `reveal T <: I(W).T` — "my type T has compatible ports..."

The worked examples from the triage document (MipsCore, SkidBuffer)
are reflected in the manual examples (lines 1119–1141).

---

## Summary

| Area | M3 (SRC-RR-52) | CHP-3 Manual | Gap? |
|------|----------------|-------------|------|
| Interface declarations | types, const, var, exception, procedure | types, const, var, reveal, procedure, task, contracts, ghost | No (CHP-3 superset, minus exceptions) |
| Module parameter list | None (generics separate) | None (params from interface) | No |
| Implicit self-export | `EXPORTS` replaces default | Self-export always implicit | **Intentional divergence** |
| Exports exclusivity | Multiple modules may export same intf | Exactly one module per interface | **CHP-3 stricter** |
| Opaque type bounds | Any traced reference type | Only `process(...)` | **CHP-3 restricted** |
| Reveal syntax | `REVEAL T = U`, `REVEAL T <: U` | Same + port mapping | No (CHP-3 superset) |
| Exactly one definitive | Required | Required | No |
| Module begin..end body | Init code, import-order execution | Init code, "exactly once" | **Minor** (init ordering not stated) |
| Const visibility | Interface = public, module = private | Same + var pattern documented | No |
| Procedure matching | Signatures must be identical | Same + direction matching | No |
| Var in interfaces | Runtime variables | Elaboration-time only | **CHP-3 restricted** |
| Import mechanism | `IMPORT` / `FROM IMPORT` | `import I(args)`, qualified only | **Missing** (`FROM` not documented as absent) |
| Generics | `GENERIC INTERFACE/MODULE` with intf formals | Value-parameterized, no keyword | **Fundamental redesign** |

**Intentional divergences from M3: 5** (self-export, exclusivity,
opaque bounds, var restriction, generics redesign)

**Documentation gaps to fix: 3**
1. Note that self-export behavior differs from M3 (Gap 3)
2. State module initialization ordering rule (Gap 8)
3. Note absence of `FROM I IMPORT x` (Gap 12)
