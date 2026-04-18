# TODO: Documentation Changes

Date: April 18, 2026.
For: doc agent.
Re-verified against current manual — 8 items remaining.

---

## Chapter: Types

- [ ] Array partial indexing for multidimensional arrays: document.
- [ ] Arrays indexed by enumeration type: `array state of bits[8]`
  where `state` is an enum. The enum is the index range (no
  brackets needed). Follows M3's `ARRAY E OF T` for ordinal types.
  Not available for representation types.

## Chapter: Built-in Functions

- [ ] `pack` array-within-struct packing order: element 0 in LSBs,
  earlier indexes change slowest for multidimensional. From FCSP.
  (MSB-first field layout is documented; array element order is not.)
- [ ] `time` function: document alongside `random`, `simtime`,
  `walltime`. Follow FCSP. Simulation-only.

## Chapter: Modules, Interfaces, Imports

- [ ] Self-export differs from M3: add cross-reference to
  SRC-RR-52 §2.5.2 noting that in M3, EXPORTS replaces the
  default; in CHP-3, self-export is always implicit.

## Appendix: Cast* Runtime Interfaces

- [ ] Write brief sections documenting each Cast* M3 interface.
  **First read** `cast3/doc/SRC-RR-113.pdf` (Horning, Kalsow,
  McJones, Nelson: "Some Useful Modula-3 Interfaces", DEC SRC
  Research Report 113, 1993).  Follow that style exactly: one
  paragraph of context, then the interface listing with one-line
  comments per procedure/method.  Terse, precise, no fluff.
  Interfaces are in `cast3/runtime/src/`:
  CastType, CastNat, CastInt, CastBits, CastSbits, CastBool,
  CastString, CastRecord, CastArray, CastEnum,
  CastRepresentation, CastSet, CastProcess, CastChannel,
  CastSeq, CastMap, CastOption.
  Include the type hierarchy diagram (CastType as root).
  This goes in the M3 Interop appendix.

## BNF Chapter

- [ ] Add `none`, `some(expr)` to `<primary_expr>` production.
- [ ] Add set literal constructor `set of T { enum_list }` to
  `<primary_expr>` production.
- [ ] Remove `{ expr_list }` anonymous aggregate from
  `<primary_expr>` (not implemented, ambiguous).
