# Cast* Type Hierarchy Review -- April 19, 2026

## Summary

- **Files read**: 28 `.i3` files, 3 `.md` files, 1 `m3makefile` (32 total)
- **Issues found**: 7 (3 significant, 4 minor)

## 1. Hierarchy vs DESIGN.md

DESIGN.md hierarchy:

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
  CastSeq
  CastMap
  CastOption
```

| Type | In DESIGN.md | In .i3 files | Parent in .i3 | Match? |
|------|:---:|:---:|---|---|
| CastObject | Y | Y | ROOT (root object) | OK |
| CastOrdinal | Y | Y | `<: CastObject.T` | OK |
| CastEnum | Y | Y | `<: CastOrdinal.T` | OK |
| CastNumeric | Y | Y | `<: CastOrdinal.T` | OK |
| CastInt | Y | Y | `<: CastNumeric.T` | OK |
| CastNat | Y | Y | `<: CastInt.T` | OK |
| CastBits | Y | Y | `<: CastNumeric.T` | OK |
| CastSbits | Y | Y | `<: CastNumeric.T` | OK |
| CastBool | Y | Y | `<: CastObject.T` | OK |
| CastString | Y | Y | `<: CastObject.T` | OK |
| CastRecord | Y | Y | `<: CastObject.T` (via Public) | OK |
| CastArray | Y | Y | `<: CastObject.T` (via Public) | OK |
| CastSet | Y | Y | `<: CastObject.T` (via Public) | OK |
| CastNil | Y | Y | `<: CastObject.T` | OK |
| CastSeq | Y | Y | `<: CastObject.T` (via Public) | OK |
| CastMap | Y | Y | `<: CastObject.T` (via Public) | OK |
| CastOption | Y | Y | `<: CastObject.T` (via Public) | OK |
| CastRepresentation | N | Y | `<: CastObject.T` (via Public) | **MISMATCH** |
| CastChannel | N (DESIGN.md) | Y | `<: CastObject.T` | In README only |
| CastPort | In DESIGN.md table | Y | `<: ROOT` | OK |
| CastProcess | Y | Y | entry type only | OK |
| CastProcessRep | Y (implied) | Y | Rep interface | OK |
| CastM3 | Y | Y | conversion procedures | OK |

**Findings:**
- **CastRepresentation** exists as an `.i3` file and is listed in `m3makefile`, but is absent from DESIGN.md's hierarchy tree and interface table. It does appear in README.md. DESIGN.md should be updated.
- **CastChannel** is absent from DESIGN.md entirely (hierarchy tree and interface table). It is documented in README.md. DESIGN.md should be updated.

## 2. Import Graph

| Interface | Imports |
|-----------|---------|
| CastObject.i3 | *(none)* |
| CastOrdinal.i3 | CastObject |
| CastOrdinalRep.i3 | CastObject, CastOrdinal, Mpz |
| CastNumeric.i3 | CastOrdinal |
| CastInt.i3 | CastNumeric |
| CastIntRep.i3 | CastOrdinalRep, CastNumeric, CastInt, Mpz |
| CastNat.i3 | CastInt |
| CastBits.i3 | CastNumeric |
| CastBitsRep.i3 | CastBits, Mpz |
| CastSbits.i3 | CastNumeric |
| CastBool.i3 | CastObject |
| CastBoolRep.i3 | CastBool |
| CastString.i3 | CastObject |
| CastStringRep.i3 | CastString |
| CastEnum.i3 | CastOrdinal |
| CastRecord.i3 | Atom, CastObject |
| CastArray.i3 | CastOrdinal, CastObject |
| CastSet.i3 | CastEnum, CastObject |
| CastNil.i3 | CastObject |
| CastRepresentation.i3 | CastObject, CastEnum, CastBits |
| CastSeq.i3 | CastObject |
| CastMap.i3 | CastObject |
| CastOption.i3 | CastObject |
| CastM3.i3 | CastOrdinal, CastNumeric, CastObject |
| CastPort.i3 | CastObject |
| CastChannel.i3 | CastObject |
| CastProcess.i3 | AtomCastPortTbl |
| CastProcessRep.i3 | Atom, Mpz, CastProcess, **CastType**, CspCompiledProcess, CspScheduler, DynamicInt |

**Circular dependency check**: No cycles found. The import graph is a strict DAG. All paths flow downward from leaf types toward CastObject at the root, with CastM3 and CastProcessRep as cross-cutting interfaces.

## 3. Subtype Relationships

**CastNat <: CastInt**: Yes. `CastNat.i3` declares `TYPE T <: CastInt.T`, and `CastNat.i3` imports `CastInt`. This correctly establishes CastNat as a subtype of CastInt.

Full subtype chain: `CastNat.T <: CastInt.T <: CastNumeric.T <: CastOrdinal.T <: CastObject.T`

Other subtype relationships (all correct):
- `CastEnum.T <: CastOrdinal.T <: CastObject.T`
- `CastBits.T <: CastNumeric.T <: CastOrdinal.T <: CastObject.T`
- `CastSbits.T <: CastNumeric.T <: CastOrdinal.T <: CastObject.T`
- `CastBool.T <: CastObject.T`
- `CastString.T <: CastObject.T`
- `CastChannel.T <: CastObject.T`
- `CastPort.T <: ROOT` (notably NOT `<: CastObject.T`)

## 4. CastOrdinal Coverage

| Operation | Covered? | Procedure |
|-----------|:---:|---|
| ord | Y | `Ord(a: T): T` |
| val | Y | `Val(n: T; like: T): T` |
| succ | Y | `Succ(a: T): T` |
| pred | Y | `Pred(a: T): T` |
| equal | Y | `Equal(a, b: T): BOOLEAN` |
| less | Y | `Less(a, b: T): BOOLEAN` |
| less-or-equal | Y | `LessEq(a, b: T): BOOLEAN` |
| first | **N** | not present |
| last | **N** | not present |

**Missing**: `first` and `last`. These are standard ordinal operations in CHP-3 (and in Modula-3). However, per Design Principle 6 ("Values, not type descriptors"), first/last are type-level properties, not value-level operations. The current design is arguably correct: first/last belong to the type descriptor or elaborator, not the runtime value. Whether this is intentional should be confirmed.

## 5. CastNumeric Coverage

| Operation | Covered? | Procedure |
|-----------|:---:|---|
| add | Y | `Add(a, b: T): T` |
| sub | Y | `Sub(a, b: T): T` |
| mul | Y | `Mul(a, b: T): T` |
| div | Y | `Div(a, b: T): T` (truncated) |
| mod | Y | `Mod(a, b: T): T` (truncated) |
| neg | Y | `Neg(a: T): T` |
| abs | Y | `Abs(a: T): T` |
| floordiv | Y | `FloorDiv(a, b: T): T` |
| floormod | Y | `FloorMod(a, b: T): T` |
| exp | Y | `Exp(a, b: T): T` |
| and | Y | `And(a, b: T): T` |
| or | Y | `Or(a, b: T): T` |
| xor | Y | `Xor(a, b: T): T` |
| not | Y | `Not(a: T): T` |
| lshift | Y | `Lshift(a, b: T): T` |
| rshift | Y | `Rshift(a, b: T): T` (sign-extending) |
| isZero | Y | `IsZero(a: T): BOOLEAN` |
| isNeg | Y | `IsNeg(a: T): BOOLEAN` |

**All expected operations present.** FloorDiv/FloorMod and Exp are bonuses beyond the minimum set.

## 6. M3 Type Isolation

CastM3.i3 is intended to be the ONLY place M3 native types appear. Checking all `.i3` files for `INTEGER`, `CARDINAL`, or `Word.T`:

| File | M3 Type | Context | Leak? |
|------|---------|---------|:---:|
| CastM3.i3 | INTEGER, CARDINAL | Conversion procs | No (intended) |
| CastArray.i3 | CARDINAL | `length(): CARDINAL` | **YES** |
| CastRecord.i3 | CARDINAL | `numFields(): CARDINAL`, `fieldName(i: CARDINAL)` | **YES** |
| CastSeq.i3 | CARDINAL | `len(): CARDINAL`, `nth(i: CARDINAL)` | **YES** |
| CastSet.i3 | CARDINAL | `card(): CARDINAL` | **YES** |
| CastIntRep.i3 | INTEGER | `NewI(n: INTEGER)` | No (Rep interface, internal) |
| CastBitsRep.i3 | INTEGER | `New(v, w: INTEGER)`, `NewI(n, w: INTEGER)` | No (Rep interface, internal) |
| CastProcessRep.i3 | CARDINAL | `width: CARDINAL` | No (Rep interface, internal) |

**Finding**: Four public interfaces leak M3 `CARDINAL`:
- `CastArray.length()` returns `CARDINAL`
- `CastRecord.numFields()` returns `CARDINAL`, `fieldName(i: CARDINAL)` takes `CARDINAL`
- `CastSeq.len()` returns `CARDINAL`, `nth(i: CARDINAL)` takes `CARDINAL`
- `CastSet.card()` returns `CARDINAL`

These are arguably pragmatic (small counts that always fit in a machine word), but they violate the stated design principle that CastM3 is the ONLY boundary. The question is whether to change these to CastOrdinal.T or accept CARDINAL for counts/indices of container metadata.

## 7. CastPort Analysis

`CastPort.T <: ROOT` (not `<: CastObject.T`). This is intentional -- a port is an operational handle, not a CHP-3 value.

Operations provided:
- `Send(p: T; val: CastObject.T)` -- blocking send
- `Recv(p: T): CastObject.T` -- blocking receive
- `Probe(p: T): BOOLEAN` -- non-blocking probe
- `Peek(p: T): CastObject.T` -- peek at pending value

**No Direction enum in CastPort.i3**. The `Direction = { Input, Output }` enum is defined in `CastProcessRep.i3`, not in CastPort. This makes sense: direction is a construction-time property used by the runtime (in CastProcessRep.NewPort), not needed by foreign code that just calls Send/Recv.

**CastChannel**: CastPort does not reference CastChannel. CastChannel.i3 is a separate opaque type (`T <: CastObject.T`). CastPort operates on ports, not channels directly. The relationship between CastPort and CastChannel is mediated by CastProcessRep (which binds ports to channel operations via ChannelOps).

## 8. CastProcess Analysis

**CastProcess.i3**: Defines a single type:
- `Entry = PROCEDURE (ports: AtomCastPortTbl.T)` -- the entry point signature for foreign process bodies.

**AtomCastPortTbl**: Generated by the `Table("AtomCastPort", "Atom", "CastPort")` line in `m3makefile`. This creates a generic table mapping `Atom.T` keys to `CastPort.T` values. Foreign code looks up ports by name (Atom.T) to get CastPort.T handles.

**CastProcessRep.i3**: The internal/construction interface. Contains:
- `Direction = { Input, Output }` enum
- `ChannelOps` object type for polymorphic channel operations (sendDynamic, recvDynamic, sendProbe, recvProbe)
- `RecvFactory` callback type
- `ScheduleProc` callback type
- `NewPort`, `NewPortTable`, `Start`, `GetFrame` procedures

**Note**: CastProcess.i3 references `CastProcess.Port` and `CastProcess.PortTable` (in CastProcessRep.i3 lines 60, 67-68, 85), but CastProcess.i3 does NOT declare `Port` or `PortTable` types. CastProcess.i3 only declares the `Entry` procedure type. This is a **compilation error** -- `CastProcess.Port` and `CastProcess.PortTable` do not exist. However, CastProcess/CastProcessRep are commented out in `m3makefile`, so this has not been caught by the compiler.

## 9. Mpz.T Leak Check

| File | Mpz.T Usage | Is Rep interface? | Leak? |
|------|-------------|:---:|:---:|
| CastOrdinalRep.i3 | `getMpz(): Mpz.T` | Y | No |
| CastIntRep.i3 | `val: Mpz.T`, `lo, hi: Mpz.T`, `GetMpz()`, `New()` | Y | No |
| CastBitsRep.i3 | `New(v: Mpz.T, ...)` | Y | No |
| CastProcessRep.i3 | `RecvFactory = PROCEDURE (val: Mpz.T; ...)` | Y | No |

**All Mpz.T references are confined to Rep (representation) interfaces.** No leaks into public interfaces.

## 10. CastType References

`CastType` appears in:
- `CastProcessRep.i3` line 13: `IMPORT CastProcess, CastType;`
- `CastProcessRep.i3` line 42: comment mentioning `CastType.T`
- `CastProcessRep.i3` line 46: `RecvFactory = PROCEDURE (val : Mpz.T; width : CARDINAL) : CastType.T;`

**CastType is an old/removed type.** There is no `CastType.i3` file in this directory. CastProcessRep.i3 imports a nonexistent interface. This would be a compilation error, but CastProcessRep is commented out in `m3makefile`.

**Count**: 3 references to CastType, all in CastProcessRep.i3. Should be zero; needs to be replaced (likely with CastObject.T).

## Additional Checks

### m3makefile Completeness

| Interface in m3makefile | Corresponding .i3 exists? |
|---|:---:|
| CastObject (Module) | Y |
| CastOrdinalRep (interface) | Y |
| CastOrdinal (Module) | Y |
| CastNumeric (Module) | Y |
| CastIntRep (interface) | Y |
| CastInt (Module) | Y |
| CastNat (Module) | Y |
| CastBitsRep (interface) | Y |
| CastBits (Module) | Y |
| CastSbits (Module) | Y |
| CastBoolRep (interface) | Y |
| CastBool (Module) | Y |
| CastStringRep (interface) | Y |
| CastString (Module) | Y |
| CastNil (Module) | Y |
| CastEnum (Module) | Y |
| CastRecord (Module) | Y |
| CastArray (Module) | Y |
| CastSet (Module) | Y |
| CastRepresentation (Module) | Y |
| CastSeq (Module) | Y |
| CastMap (Module) | Y |
| CastOption (Module) | Y |
| CastM3 (Module) | Y |
| CastPort (interface) | Y |
| CastChannel (interface) | Y |
| AtomCastPortTbl (Table) | generated |
| CastProcess (commented out) | Y (.i3 exists) |
| CastProcessRep (commented out) | Y (.i3 exists) |

All `.i3` files have corresponding m3makefile entries. CastProcess and CastProcessRep are correctly commented out with an explanatory note.

### Rep Interface Separation

All Rep interfaces are properly separated:
- CastOrdinalRep.i3 -- reveals CastOrdinal.T, adds getMpz method
- CastIntRep.i3 -- reveals CastInt.T with Mpz fields
- CastBitsRep.i3 -- constructor only (New, NewI)
- CastBoolRep.i3 -- constructor only (New, IsTrue)
- CastStringRep.i3 -- constructor only (New, GetText)
- CastProcessRep.i3 -- internal construction and lifecycle

### TODO/FIXME Comments

Only one TODO file (`TODO.md`). No TODO/FIXME/XXX/HACK comments in any `.i3` or `.m3` files.

## Issues Found

1. **CastProcessRep.i3 imports nonexistent CastType** -- `CastType` is referenced 3 times but the interface does not exist. Must be replaced with `CastObject` (or whatever the correct replacement is). Severity: high (would break compilation if uncommented).

2. **CastProcessRep.i3 references nonexistent CastProcess.Port and CastProcess.PortTable** -- CastProcess.i3 only declares the `Entry` type; `Port` and `PortTable` are not defined anywhere. Severity: high (would break compilation if uncommented).

3. **DESIGN.md missing CastRepresentation and CastChannel** -- Both types exist as implemented interfaces but are absent from the DESIGN.md hierarchy tree and interface table. CastChannel is also absent from DESIGN.md entirely. Severity: medium (documentation gap).

4. **CARDINAL leaks in 4 public interfaces** -- CastArray, CastRecord, CastSeq, and CastSet use M3 `CARDINAL` for counts and indices, violating the "CastM3 is the ONE boundary" principle. Severity: low (pragmatic for container metadata, but inconsistent with stated design).

5. **CastPort.T <: ROOT, not <: CastObject.T** -- Intentional but undocumented in DESIGN.md. Should be noted. Severity: low.

6. **Missing CastSbitsRep, CastEnumRep, CastNatRep** -- CastInt, CastBits, CastBool, CastString, CastOrdinal all have Rep interfaces. CastSbits, CastEnum, and CastNat do not. CastNat may inherit from CastIntRep. CastSbits and CastEnum will need Rep interfaces when implemented. Severity: low (implementations not yet written per TODO.md).

7. **No `first`/`last` on CastOrdinal** -- Arguably correct per Design Principle 6, but should be explicitly documented as a design decision. Severity: informational.

## Recommendations

1. **Fix CastProcessRep.i3 before uncommenting** (issues 1, 2):
   - Replace `CastType` import and usage with `CastObject`
   - Add `Port` and `PortTable` type declarations to CastProcess.i3 (or change CastProcessRep to use different types)

2. **Update DESIGN.md** (issue 3):
   - Add CastRepresentation to hierarchy tree and interface table
   - Add CastChannel to hierarchy tree and interface table
   - Document CastPort.T <: ROOT (not CastObject.T) and explain why

3. **Decide on CARDINAL policy** (issue 4):
   - Option A: Accept CARDINAL for container metadata counts/indices (pragmatic) and document this exception to the "CastM3 only" rule
   - Option B: Change to CastOrdinal.T or CastNumeric.T for full purity (adds conversion overhead)
   - Recommendation: Option A with explicit documentation

4. **Add missing Rep interfaces** when writing implementations (issue 6)

5. **Document first/last decision** in DESIGN.md (issue 7)
