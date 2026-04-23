# CHP-3 Runtime Type Interfaces

Modula-3 interfaces for the CHP-3 runtime value hierarchy.
External procedures and processes receive and return
`CastObject.T` values.  See `DESIGN.md` for full details.

## Type Hierarchy

```
CastObject.T (root)
├── CastOrdinal.T             — ord, val, succ, pred, compare
│   ├── CastEnum.T            — enumeration (ordinal, not numeric)
│   └── CastNumeric.T         — arithmetic, bitwise, shifts
│       ├── CastInt.T         — int[lo..hi], checked signed
│       │   └── CastNat.T    — nat[lo..hi], checked natural
│       ├── CastBits.T        — bits[W], truncating unsigned
│       └── CastSbits.T       — sbits[W], truncating signed
├── CastBool.T                — true / false
├── CastString.T              — character sequence
├── CastRecord.T              — named fields (Atom.T keys)
├── CastArray.T               — indexed by CastOrdinal.T
├── CastSet.T                 — set of enumeration
├── CastNil.T                 — sync-only channels
├── CastRepresentation.T      — enum encoding
├── CastSeq.T                 — ghost: ordered sequence
├── CastMap.T                 — ghost: key-value map
└── CastOption.T              — ghost: nullable value

CastChannel.T <: CastObject.T — channel handle (opaque)
```

## Design Principles

- CHP-3 types throughout.  No Mpz.T or M3 INTEGER in base interfaces.
- CastM3.i3 is the ONE interface where M3 native types cross the boundary.
- All CastNumeric operations return unbounded results.
- Arrays indexed by CastOrdinal.T, not M3 INTEGER.
- Values, not type descriptors.
- Atom.T for all name lookups.

## Build

```sh
cd cast3/runtime/src && cm3 -override
```

## Files

| Interface | Purpose |
|-----------|---------|
| CastObject.i3 | Root: typeName(), toText() |
| CastOrdinal.i3 | Ordinal ops: Ord, Val, Succ, Pred, comparison |
| CastNumeric.i3 | Arithmetic, bitwise, shifts |
| CastM3.i3 | M3 boundary: ToInteger, FromInteger, etc. |
| CastInt.i3 | Checked signed integer |
| CastNat.i3 | Checked natural (<: CastInt) |
| CastBits.i3 | Truncating unsigned |
| CastSbits.i3 | Truncating signed |
| CastBool.i3 | Boolean |
| CastString.i3 | String |
| CastEnum.i3 | Enumeration (<: CastOrdinal) |
| CastRecord.i3 | Record (Atom.T fields) |
| CastArray.i3 | Array (CastOrdinal index) |
| CastSet.i3 | Set of enum |
| CastNil.i3 | Nil |
| CastRepresentation.i3 | Enum encoding |
| CastSeq.i3 | Ghost sequence |
| CastMap.i3 | Ghost map |
| CastOption.i3 | Ghost option |
| CastProcess.i3 | Foreign process (blocking send/recv) |
| CastChannel.i3 | Channel handle |
