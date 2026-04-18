# Manual Delta: Cast* Runtime Interfaces

Date: April 18, 2026.
For: doc agent.

---

## Update the M3 Interop appendix

Read `cast3/runtime/src/DESIGN.md` and the .i3 files in
`cast3/runtime/src/` first.  Then read `cast3/doc/SRC-RR-113.pdf`
(Horning, Kalsow, McJones, Nelson) for the documentation style.

### Replace the current Cast* table and section

The current manual has a flat table listing Cast* types (lines
~3560-3580) and a brief "Cast* Runtime Interfaces" section
(lines ~3607-3660).  Replace both with the following structure.

### 1. Type hierarchy diagram

Show the full hierarchy from DESIGN.md:

```
CastObject
  CastOrdinal
    CastEnum
    CastNumeric
      CastInt
        CastNat
      CastBits
      CastSbits
  CastBool
  CastString
  CastRecord
  CastArray
  CastSet
  CastNil
  CastSeq, CastMap, CastOption (ghost)
```

Note: CastNat <: CastInt (a nat IS an int).

### 2. Design principles (brief)

- CHP-3 types throughout the base interfaces.  No M3 INTEGER
  or Mpz.T in the base layer.
- CastM3 is the ONE interface where M3 native types cross the
  boundary.
- Unbounded arithmetic: all CastNumeric operations return
  unbounded results.  Truncation at assignment only.
- Arrays indexed by CastOrdinal.T, not M3 INTEGER.
- Values, not type descriptors.

### 3. Interface descriptions (SRC-RR-113 style)

One paragraph + listing per interface.  Follow the style
of SRC-RR-113 exactly: terse, precise, one-line comments.

Document these interfaces:

**CastObject** — root type.  Methods: typeName(), toText().

**CastOrdinal** — ordinal operations.  Procedures: Ord, Val,
Succ, Pred, Equal, Less, LessEq.  All use CastOrdinal.T.
Comparisons return BOOLEAN (fine for two values).

**CastNumeric** — arithmetic and bitwise.  Procedures: Add,
Sub, Mul, Div, Mod, FloorDiv, FloorMod, Exp, Neg, Abs,
And, Or, Xor, Not, Lshift, Rshift, IsZero, IsNeg.
All return unbounded T.

**CastM3** — M3 boundary conversions.  The ONLY place M3
INTEGER, CARDINAL, TEXT, BOOLEAN appear.  Procedures:
ToInteger, ToCardinal, FromInteger, FromCardinal, FitsInteger,
IsTrue, FromBool, ToText, FromText.

**CastProcess** — foreign process facade.  Blocking Send,
Recv, Probe, Peek.  Entry procedure type.  PortTable with
Atom.T keys.

**CastInt, CastNat** — CastNat <: CastInt.  Checked range
on assignment.

**CastBits, CastSbits** — truncating on assignment.  Siblings,
not parent-child.

**CastBool, CastString, CastEnum, CastRecord, CastArray,
CastSet, CastNil** — one paragraph each.

**CastSeq, CastMap, CastOption** — ghost-only types.

### 4. Compiler/interpreter relationship

Add a note: the compiler and interpreter are free to use
optimized internal representations (NativeInt, DynamicInt,
Word.T) for performance.  Conversion to Cast* types happens
at the foreign function boundary only.  The Cast* types are
the canonical representation, not the fast path.

### 5. Remove stale content

- Remove the old flat Cast* table
- Remove CastGhost (replaced by separate CastSeq/CastMap/CastOption)
- Remove CastType references (renamed to CastObject)
- Remove any mention of Mpz.T in the appendix (implementation detail)
