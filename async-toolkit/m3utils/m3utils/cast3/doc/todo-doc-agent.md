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

## BNF Chapter

- [ ] Add `none`, `some(expr)` to `<primary_expr>` production.
- [ ] Add set literal constructor `set of T { enum_list }` to
  `<primary_expr>` production.
- [ ] Remove `{ expr_list }` anonymous aggregate from
  `<primary_expr>` (not implemented, ambiguous).
