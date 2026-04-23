# Cast* Runtime Design

Date: April 18, 2026.

## Purpose

The Cast* types are the canonical representation of CHP-3
values at the foreign function boundary.  They are used when
CHP-3 code calls external procedures or communicates with
external processes implemented in M3, Scheme, C, or Python.

## Type Hierarchy

```
CastObject                  — root; typeName(), toText()
  CastOrdinal               — ord, val, succ, pred, comparison
    CastEnum                — name (Atom.T), ordinal position
    CastNumeric             — arithmetic, bitwise, shifts
      CastInt               — unbounded or ranged signed
        CastNat             — unbounded or ranged, lo >= 0
      CastBits              — truncating unsigned
      CastSbits             — truncating signed
  CastBool                  — true, false
  CastString                — character sequence (TEXT internally)
  CastRecord                — named fields (Atom.T keys)
  CastArray                 — indexed by CastOrdinal.T
  CastSet                   — subset of enumeration
  CastNil                   — no data (sync-only channels)
  CastSeq                   — ghost: ordered sequence
  CastMap                   — ghost: key-value map
  CastOption                — ghost: nullable value
```

## Design Principles

### 1. CHP-3 types throughout

The base interfaces (CastObject, CastOrdinal, CastNumeric)
use CHP-3 types exclusively.  Comparisons return BOOLEAN
(which is fine — two values, no precision issue).  Everything
else uses Cast* types.

No Mpz.T, no M3 INTEGER, no M3 CARDINAL in the base layer.

### 2. M3 conversions in one place

CastM3.i3 is the ONLY interface where M3 native types
(INTEGER, CARDINAL, TEXT, BOOLEAN) cross the Cast* boundary.
All other interfaces are pure CHP-3.

### 3. Unbounded arithmetic

All CastNumeric operations return unbounded results (CHP-3
rule: no intermediate overflow).  Truncation or range checking
happens at assignment to a storage variable (CastBits.set
truncates, CastNat.set checks range), not in the arithmetic.

### 4. Ordinal indexing

Arrays are indexed by CastOrdinal.T, not M3 INTEGER.  The
array internally normalizes by subtracting lo to get a
zero-based offset.  This handles indices that exceed machine
word size (e.g., nat[2^64..2^64+5]).

### 5. Thin type interfaces

The type declaration interfaces (CastObject.i3, CastOrdinal.i3,
etc.) are kept minimal to avoid circular imports.  Operations
that need to reference multiple Cast* types go in separate
interfaces (CastM3.i3, or operation-specific interfaces).

### 6. Values, not type descriptors

Cast* types represent runtime values, not type descriptors.
Type information (ranges, field layouts, enum names) lives in
the CAST-3 source and the elaborator.  The Cast* runtime does
not duplicate it.

### 7. Names use Atom.T

All name lookups (record fields, enum values, port names) use
Atom.T for static allocation and pointer comparison.

## Relationship to Compiler/Interpreter

The compiler and interpreter are free to use optimized internal
representations for performance:

| Internal (fast) | Cast* (canonical) |
|-----------------|-------------------|
| NativeInt.T     | CastNumeric.T     |
| DynamicInt.T    | CastNumeric.T     |
| Word.T          | CastBits.T        |
| M3 BOOLEAN      | CastBool.T        |
| M3 TEXT          | CastString.T      |

Conversion happens at the foreign function boundary:
- External procedure calls: convert args to Cast*, convert
  result back
- External processes (CastProcess): the facade wraps
  CspChannel operations, converting between internal channel
  representation and Cast* types at each send/recv

The compiler and interpreter are "invited to use" the Cast*
types internally but are not required to.  Most will use
NativeInt/DynamicInt for arithmetic and only convert when
crossing into Cast* land.

## Interfaces

| Interface | Purpose |
|-----------|---------|
| CastObject.i3 | Root type |
| CastOrdinal.i3 | Ordinal ops: ord, val, succ, pred, comparison |
| CastNumeric.i3 | Arithmetic, bitwise, shifts |
| CastM3.i3 | M3 native type conversions (the ONE boundary) |
| CastProcess.i3 | Foreign process facade (blocking send/recv) |
| CastInt.i3 | Unbounded or ranged signed integer |
| CastNat.i3 | Unbounded or ranged natural (<: CastInt) |
| CastBits.i3 | Truncating unsigned bitvector |
| CastSbits.i3 | Truncating signed bitvector |
| CastBool.i3 | Boolean |
| CastString.i3 | String |
| CastEnum.i3 | Enumeration |
| CastRecord.i3 | Record with named fields |
| CastArray.i3 | Array indexed by CastOrdinal |
| CastSet.i3 | Set of enumeration |
| CastNil.i3 | Nil (sync-only channels) |
| CastSeq.i3 | Ghost sequence |
| CastMap.i3 | Ghost map |
| CastOption.i3 | Ghost option |
| CastPort.i3 | Port handle + multi-port Select for guarded choice |
| CastProcessRep.i3 | Internal process construction API |
| CastScheme.i3 | Scheme bridge: ToScheme, FromScheme, Call |
