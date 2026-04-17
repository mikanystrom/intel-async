# Manual Delta: Interfaces, Modules, and Generics

Date: April 17, 2026.

This document lists what the manual currently says versus what it
should say, based on the design discussions.  Each item has:
CURRENT (what the manual says now) and PROPOSED (what it should say).

---

## 1. Parameter Kinds

**CURRENT** (line 759-772): Five parameter kinds: `nat`, `int`,
`bool`, `interface`, `procedure(...) : T`.

**PROPOSED**: Two parameter kinds only: `nat` and `interface`.

- `int` and `bool` parameters are unnecessary — encode as `nat`
  (a boolean is 0/1, a signed value is an unsigned with
  interpretation).
- `procedure` parameters are over-engineering — pass an interface
  containing the procedure instead.
- Rationale: "you need an interface to make sense of types" — a
  bare type or procedure parameter carries no context.  An interface
  carries types, constants, and operations together.

---

## 2. Currying / Partial Application

**CURRENT** (line 789-798): Currying documented with example
`FIFO4 = FIFO(Depth := 4)`.

**PROPOSED**: Remove currying.  Every instantiation must be complete
(all parameters provided).  Partial application can be expressed
explicitly with a wrapper interface:

```
interface FIFO4(Elem : interface);
  import FIFO;
  reveal T <: FIFO(Elem; 4).T;
end FIFO4.
```

Rationale: currying complicates elaboration (tracking partially-
applied generics as first-class entities) for a convenience feature.
The wrapper pattern is explicit and requires no new mechanism.

---

## 3. Module Parameter Inheritance

**CURRENT** (line 800-816): "A module implementing a parameterized
interface inherits those parameters automatically."  Example shows
`module Stage;` with W silently available from `interface Stage(W)`.

**PROPOSED**: Modules declare their own parameters explicitly.
No silent inheritance.  The module's parameters are its own; it
passes them to exported interfaces via the `exports` clause.

```
interface Buffer(W : nat);
  type T <: process (-L : port bits[W]; +R : port bits[W]);
end Buffer.

module Buffer(W : nat);         (* W declared explicitly *)
  type T = process (...) = chp { ... } end;
end Buffer.
```

For modules with extra parameters:

```
module SkidBuffer(W : nat; Depth : nat) exports Buffer(W);
  reveal T <: Buffer(W).T;
  type T = process (...) = chp { (* uses Depth *) } end;
end SkidBuffer.
```

The module carries ALL its parameters.  The `exports Buffer(W)`
clause shows how its W maps to Buffer's W.

---

## 4. exports Clause

**CURRENT** (line 804, 880-896): `exports` mentioned but not fully
specified with parameterized interfaces.  Example shows
`module Impl exports Compute, Debug;` without parameters.

**PROPOSED**: `exports` carries parameter bindings:

```
module MipsCore(W : nat) exports MipsDecode(W), MipsExecute(W);
  procedure instr_decode(...) = begin ... end instr_decode;
  procedure exec_rtype(...) = begin ... end exec_rtype;
end MipsCore.
```

Rules:
- `exports` goes on the MODULE (not the interface), following M3.
- Parameters in `exports` come from the module's parameter list.
- If `exports` is omitted, the module implicitly exports the
  interface with the same name (M3 default).
- A module may export multiple interfaces.
- Only one module may export a given interface in a program.
- The module must provide bodies for ALL procedures declared in
  the exported interfaces.

---

## 5. Relationship Between exports and reveal

**CURRENT**: Both exist but their relationship is unclear.

**PROPOSED**: They serve different purposes:

- `exports IntfA(W)` — "I provide procedure bodies for IntfA(W)"
- `reveal T <: IntfA(W).T` — "my type T is a subtype of IntfA's T"

Both may be needed when a module implements an interface that
declares both procedures AND opaque types.  Example:

```
module SkidBuffer(W : nat; Depth : nat) exports Buffer(W);
  reveal T <: Buffer(W).T;             (* type relationship *)
  (* procedure bodies from Buffer *)   (* procedure provision *)
  type T = process (...) = ...         (* concrete type *)
end SkidBuffer.
```

- `exports` is for procedures (the module provides their bodies).
- `reveal` is for types (the module provides their definitions).

---

## 6. MipsCore Interface Requirement

**CURRENT**: Not discussed.

**PROPOSED**: If you want to write `interface Mips32 = MipsCore(32)`,
then `MipsCore` must be an interface (you can't instantiate a module
with interface syntax):

```
interface MipsCore(W : nat);
end MipsCore.

module MipsCore(W : nat) exports MipsDecode(W), MipsExecute(W);
  ...
end MipsCore.
```

The MipsCore interface may be empty — its purpose is to be
instantiable.  The module with the same name provides the
implementation and declares which other interfaces it backs.

---

## 7. Instantiation and Completeness

**CURRENT**: Not fully specified.

**PROPOSED**: Every instantiation must provide all parameters
(no currying).  The elaborator checks completeness:

- `interface Mips32 = MipsCore(32);` — valid, all params provided.
- The elaborator finds `module MipsCore(W : nat)`, binds W=32.
- The module exports `MipsDecode(32)` and `MipsExecute(32)`.
- The elaborator verifies all exported procedures have bodies.
- The elaborator verifies all revealed types have definitions.

If any procedure lacks a body or any type lacks a definition:
elaboration error.

---

## 8. Opaque Types and Instantiation

**CURRENT** (line 768-773): Opaque types described but instantiation
rules not specified.

**PROPOSED**: You CAN instantiate (`new`) a process type even if
you only see its opaque bound.  The elaborator resolves the
concrete type by finding the module that reveals it.  If no
revealing module exists: elaboration error.

This follows M3's model (you can `NEW(T)` with an opaque T;
the linker/runtime resolves the concrete type).  In CHP-3 the
elaborator catches missing revelations at elaboration time
rather than at runtime.

---

## 9. reveal Syntax in Modules

**CURRENT** (line 831-838): Shows `reveal T = process chp { ... } end;`
combining revelation and definition.

**PROPOSED**: Separate the revelation from the type definition:

```
module SkidBuffer(W : nat; Depth : nat) exports Buffer(W);
  reveal T <: Buffer(W).T;                  (* subtype claim *)
  type T = process (...) =                  (* concrete definition *)
    chp { ... }
  end;
end SkidBuffer.
```

Two statements: `reveal` for the subtype relationship,
`type T = ...` for the body.  This matches REFERENCE_GENERICS.

---

## 10. File Naming

**CURRENT**: Not specified.

**PROPOSED**: `import X` looks for `X.cast3`.  No case conversion.
The filename matches the module/interface name exactly.

---

## Summary of Removals

- Remove `int`, `bool`, `procedure` parameter kinds (keep only
  `nat` and `interface`)
- Remove currying / partial application
- Remove silent parameter inheritance

## Summary of Additions

- `exports` with parameter bindings on modules
- Empty interfaces as instantiation targets (MipsCore pattern)
- Completeness checking at elaboration time
- Opaque type instantiation rules
- Separation of `reveal` from `type` definition
- File naming convention
