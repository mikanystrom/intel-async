# Review of cast-implementation-plan.tex

April 2026.  Review against the current state of
`cast-redesign.tex` (44 pages) and `cast3-examples.tex` (17
pages) after the design session of April 6–7, 2026.

---

## What's still correct

- **Package structure**: `cast3parse/` + `cast3elaborate/` + cspc
  integration.  Sound.
- **Unified grammar**: one `.y` file for CAST-3 + CHP-3, no
  string-slurping.  Correct.
- **S-expression output**: unified parse tree with CHP AST
  embedded directly.  Correct.
- **Elaboration steps**: import resolution, generic instantiation
  via M3 substitution rule, `exports`/`reveal` binding, constant
  evaluation, loop/conditional unrolling, subcells expansion,
  type-checking.  Mostly correct (but see missing items below).
- **Lean extraction**: separate phase, tree walk over elaborated
  S-expression, NOT in TCB.  Correct.
- **CDB-3 integration**: emit module identifiers, port signatures,
  composition graph, parameter bindings, interface-module
  bindings.  Correct.
- **Testing strategy**: parser tests from examples booklet,
  elaboration tests on representative designs, type-checking
  error tests, end-to-end simulation tests, Lean extraction tests.
  Good structure.
- **Old-CAST translator**: deferred, mechanical mapping.  Correct
  and appropriately scoped.
- **Risks**: grammar size, M3 generic complexity, unified parse
  tree conflicts, S-expression compatibility.  Still valid.
- **Timeline**: 32–47 days.  Plausible for the plan as written
  but likely an underestimate given the missing items below.
- **Keyword lists**: mostly complete.
- **Operator lists**: correct (`:=`, `=`, `#`, `mod`, `div`, etc.).

## What's missing

### 1. `extends` / `replace` (critical)

The core mechanism for compositional refinement.  A module
extends another module, inheriting subcells and selectively
replacing named instances.  Each `replace` is one proof
obligation.  Not mentioned anywhere in the plan.

**Impact on grammar (Phase 2):** new top-level form
`module X extends Y; replace ...; end X.`

**Impact on elaboration (Phase 5):** new step between subcells
expansion and type-checking: resolve `extends`, merge inherited
subcells, apply replacements, check port compatibility at
replacement sites.

**Impact on testing (Phase 8):** test cases for extends/replace
on the pipeline and ring examples.

### 2. `branded` types

Structural equivalence by default; `branded` keyword creates
a distinct type with the same structure.  Not in the grammar
or the elaboration steps.

**Impact on grammar (Phase 2):** `type X = branded T;` as a
type declaration form.

**Impact on elaboration (Phase 5):** type identity checks must
distinguish branded types from structurally equivalent ones.

**Impact on testing (Phase 8):** test that branded types are
not interchangeable.

### 3. Opaque types and partial revelation for data types

The plan has `reveal` for process types only.  The redesign
document extends `<:` and `reveal` to all types (scalars,
structures, enumerations).  Partial revelation
(`reveal X <: nat[64]`) is useful for data types where the
exact subrange is private but the width is public.

**Impact on grammar (Phase 2):** `reveal X <: T;` as a partial
revelation form (not just `reveal X = T;`).

**Impact on elaboration (Phase 5):** subtype checking for
partially revealed types.

### 4. Function parameters in generics

A generic can take a function as a parameter with an explicit
signature: `F : function(x : -bits[W]) : bits[W]`.  The
function is bound at elaboration time and inlined.

**Impact on grammar (Phase 2):** function-type syntax in
generic parameter declarations.

**Impact on elaboration (Phase 5):** bind function parameters
during generic instantiation; inline or evaluate at elaboration
time.

**Impact on testing (Phase 8):** the Mapper example from the
examples booklet.

### 5. Pure-function evaluation at elaboration time

The elaboration-time language is Turing complete: any pure
function (no channel operations) can be called from a `const`
declaration.  The plan mentions constant evaluation but not
function evaluation.

**Impact on elaboration (Phase 5):** step 5 (constant
evaluation) must include calling pure functions to completion,
not just evaluating arithmetic expressions.  The elaborator
needs a function evaluator (interpreter) that runs CHP-3 code
minus communication.

**Impact on testing (Phase 8):** test `const CHECK_BITS =
hamming_r(64)` — a non-trivial computation at elaboration time.

### 6. Firmware as generic parameter

Hardware processes can be parameterized by firmware interfaces
that provide instruction-memory images.  Not in the grammar or
elaboration — but this is mostly a use-case validation, not a
new language feature (it falls out of generics + interfaces
naturally).

**Impact:** a test case, not a grammar change.

### 7. `<:` as subtype relationship on all types

The plan has `<:` only in `type T <: process(ports)`.  The
redesign document uses `<:` for subrange containment on scalars
(`nat[0..255] <: nat[32]`), partial revelation, and process
types uniformly.

**Impact on elaboration (Phase 5):** subtype checking must
handle scalar subranges, not just process port compatibility.

### 8. Design document page count

The plan references `cast-redesign.tex (38 pages)`.  It is
now 44 pages.

## Missing keywords

The following keywords are not in the plan's keyword lists:

- `extends` (structural — incremental refinement)
- `replace` (structural — component substitution in extends)
- `branded` (structural — type distinction)
- `from` (structural — `from X import Y`)

## Suggested additions to elaboration (Phase 5)

The current nine steps should be augmented:

- **Step 3.5: Resolve `extends`/`replace`** — for each module
  that extends another, merge inherited subcells and apply
  replacements.  Check port compatibility at each replacement
  site.

- **Step 5 (constant evaluation): expand to function
  evaluation** — call pure functions to completion.  The
  elaborator needs an interpreter for the CHP-3 expression
  and control-flow language, minus communication.

- **Step 8 (type-check): handle branded types** — structurally
  identical branded types are not interchangeable.  Subtype
  checks follow the `<:` relationship (subrange containment
  for scalars, port compatibility for processes, partial
  revelation for opaque types).

## Timeline impact

The missing items (particularly extends/replace, pure-function
evaluation, and branded types) add an estimated 5–8 days to
Phase 5 (elaboration).  The grammar additions (extends, replace,
branded, function parameters) add 1–2 days to Phase 2.  Revised
total estimate: **38–57 days** (up from 32–47).

## Recommendation

Update the plan to include extends/replace, branded types,
function parameters, and pure-function evaluation.  These are
not optional features — extends/replace is the core mechanism
for compositional refinement (the whole point of the project),
and pure-function evaluation is needed for non-trivial
elaboration-time computation (SECDED, CRC polynomials, etc.).
