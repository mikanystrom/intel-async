# Review: Composite and Special Types — CHP-3 vs FCSP

**Date:** April 17, 2026
**Author:** Agent B
**Scope:** Records, arrays, enumerations, sets, strings, nil, boolean,
packed/fixed-width — declaration, operations, defaults, assignability.

---

## Gap 1: Empty records

**FCSP says** (line 749): "Empty structure types are not allowed."

**CHP-3 says** (line 685): "Empty records are legal."

**Proposed fix**: This is an intentional CHP-3 extension.  Add a
note: "Unlike FCSP, CHP-3 allows empty records.  An empty record
`type unit = record end;` has zero width and carries no data."

---

## Gap 2: Record field default initializers — syntax differs

**FCSP says** (line 740): Fields use `= initial`:
```
structure T = (
  int(8) a = 0;
  int(8) b;
);
```
Default for uninitialized fields: zero for integers, false for
bool, empty string for string.

**CHP-3 says** (line 686-698): Fields use `:= initial`:
```
type header = record
  opcode : bits[6] := 0;
end;
```
Same default rules (0 for int, false for bool, "" for string,
first(T) for enums).

**Proposed fix**: None needed — the `:=` syntax is intentional
(CHP-3 uses `:=` for all assignment; FCSP uses `=`).  But add a
note: "CHP-3 adds `first(T)` as the default for enumerations,
which FCSP does not have."

---

## Gap 3: Record field access syntax

**FCSP says** (line 1696): `e :: Field` (double colon).

**CHP-3 says** (line 700): `e.field` (dot notation, per Key
Decision §"Dot everywhere", line 161).

**Proposed fix**: None needed — intentional, already documented
in Key Decisions.

---

## Gap 4: Record field writability

**FCSP says** (line 1702): "The struct-access expression is a
designator if `e` is a designator; it is a writable designator if
`e` is a writable designator."

**CHP-3 says**: Not mentioned.

**Proposed fix**: Add to the record section: "A field access
`e.f` is a writable designator if `e` is a writable designator.
The type of `e.f` is the declared type of the field."

---

## Gap 5: Record assignment rules

**FCSP says** (line 1033): Structures are assignment-compatible
only with the same type (no exceptions).

**CHP-3 says** (triage, line 657): "Record assignment: same type
only (field names and types must match)."

**Proposed fix**: The triage decision is correct.  Add to the
manual: "Records are assignable only to variables of the same
type.  Field names and types must match exactly."

---

## Gap 6: Array shape, rank, layout — not defined in CHP-3

**FCSP says** (lines 768-775):
- **Shape**: "the sequence of its lengths in each dimension"
- **Layout**: "the sequence of its lengths and starting indexes"
- **Rank**: "the number of indexes of the array"

These terms are used in the assignability rules ("same rank",
"same shape").

**CHP-3 says**: Not mentioned.  Uses "fixed-range" and "open"
terminology but does not define shape, rank, or layout.

**Proposed fix**: Add definitions: "The *rank* of an array is
the number of dimensions.  The *shape* is the sequence of lengths.
The *layout* includes both lengths and starting indices."

---

## Gap 7: Array bounds checking semantics

**FCSP says** (lines 1677, 1693): "It is a checked runtime error
for any of the indexes to overrun the length."  "It is a checked
runtime error to activate the access of an array outside of the
declared bounds of the array, but it is not a static error to
do so."

**CHP-3 says** (line 785): "Fixed-range indexing.  Bounds are
elaboration-time constants."  No mention of runtime bounds
checking.

**Proposed fix**: Add: "Accessing an array element outside the
declared bounds is a checked runtime error, following FCSP.  The
check is dynamic, not static — the index expression may be
non-constant."

---

## Gap 8: Array partial indexing (subarray access)

**FCSP says** (lines 1674-1691): Partial indexing returns a
subarray: "If n is less than the dimensionality of e, the value
of the expression is the indicated subarray of e."  Range-based
slicing is NOT available: "partial array slices are not available."

**CHP-3 says**: Not mentioned.

**Proposed fix**: Document: "Partial indexing of a multidimensional
array returns a subarray of reduced dimensionality.  Range-based
slicing (e.g., `a[1..3]`) is not supported, following FCSP."

---

## Gap 9: Array assignment rules

**FCSP says** (lines 1051-1054): Two rules:
1. "In function prologs, arrays are assignable if they have the
   same rank and their element types are assignable."
2. "Elsewhere, arrays are assignable if they have the same shape
   and their element types are assignable."

**CHP-3 says** (triage, lines 659-661): "Array assignment: follow
FCSP — same rank and assignable element types in function prologs;
same shape and assignable element types elsewhere."

**Proposed fix**: Add to the manual, citing both rules explicitly.
Also add the triage's note: "Overlapping subarray assignment
behaves as if a temporary copy is made."

---

## Gap 10: Packed and fixed-width types — not defined in CHP-3

**FCSP says** (lines 809-822):
- "The following types are of fixed width: signed integers,
  unsigned integers, and booleans."
- "If a structure type contains only fixed-width fields, then the
  structure type is a 'packed structure type.'"
- "If the element type of an array is of fixed width, then the
  array is a 'packed array type.'"
- "By elimination, the following types are not of fixed width:
  strings, the `int` type, and structure types and arrays
  containing strings or the `int` type."

**CHP-3 says**: Not mentioned.  The triage (item 1) decided to
lift this concept from FCSP and document it.

**Proposed fix**: Add a "Fixed-Width Types" section per the
triage decision:
- Fixed-width: `bits[W]`, `sbits[W]`, `nat[lo..hi]`,
  `int[lo..hi]`, `bool`, enumerations, records and arrays of
  fixed-width types.
- Not fixed-width: `string`, unbounded `nat`/`int`.
- `pack`/`unpack` require fixed-width types.
- Synthesis requires ports to carry fixed-width types.

---

## Gap 11: Enumeration types — CHP-3 only

**FCSP says**: NOT IN FCSP MANUAL.  No enumeration types.

**CHP-3 says** (lines 710-726): Full enumeration support with
`first`, `last`, `succ`, `pred`, `ord`, `val`.

**Proposed fix**: None needed — already documented as CHP-3
addition.  Add a brief note: "Enumerations are a CHP-3
addition; FCSP does not have them."

---

## Gap 12: Set types — CHP-3 only

**FCSP says**: NOT IN FCSP MANUAL.

**CHP-3 says** (lines 747-777): `set of T`, operations +/-/*/in,
set constants with `set of T { ... }`, `in` operator in guards.

**Proposed fix**: None needed.  Add: "Set types are a CHP-3
addition; FCSP does not have them."

---

## Gap 13: Represents types — CHP-3 only

**FCSP says**: NOT IN FCSP MANUAL.

**CHP-3 says** (lines 730-743): Four encoding options (ord,
onehot, gray, explicit).  Conversion operations `rep`, `abstract`,
`decode`.

**Proposed fix**: None needed — documented.

---

## Gap 14: String type — mostly matches

**FCSP says** (lines 718-725): Not fixed-width.  Operations: `+`
(concatenation, with int-to-decimal coercion).  `string(x, base)`
for conversion.  Default: empty string.  "There is no 'null
string.'"

**CHP-3 says** (lines 571-594): Same operations, same default,
same "no null string."  Adds: "not available in port declarations
or synthesizable process types."

**Proposed fix**: None needed.  CHP-3 matches FCSP and adds
the synthesis restriction.

---

## Gap 15: Nil type — CHP-3 only

**FCSP says**: NOT IN FCSP MANUAL.

**CHP-3 says** (lines 796-805): `nil` for zero-data
synchronization channels.  `Interrupt?` consumes the token
without yielding a value.

**Proposed fix**: None needed.  Add: "`nil` is a CHP-3 addition
for synchronization-only channels; FCSP does not have it."

---

## Gap 16: Boolean — implicit conversion differs

**FCSP says** (line 715): "In cases where a boolean variable is
implicitly converted to `int`, `false` is interpreted as 0 and
`true` is interpreted as -1."

**CHP-3 says** (lines 653-654, 2352-2362): "bool is NOT implicitly
assignable to or from integer.  Use `b2i()`/`i2b()` explicitly."
`b2i(true) = 1` (not -1).

**Proposed fix**: Already documented as intentional delta.
The triage (M2) confirms: "No implicit conversion — must use
`b2i()`/`i2b()`."

---

## Gap 17: Structure declaration syntax — different style

**FCSP says**: C-style (type before name, parenthesized):
```
structure T = (
  int(8) fieldName = initial;
);
```

**CHP-3 says**: M3-style (name before type, `record`...`end`):
```
type T = record
  fieldName : nat[8] := initial;
end;
```

**Proposed fix**: None needed — intentional design decision
(Key Decisions §"Records: type T = record ... end").

---

## Gap 18: Multidimensional array declaration

**FCSP says** (line 797): Two equivalent forms:
```
T a[0..2,0..2];
T b[0..2][0..2];
```

**CHP-3 says**: Nests `array of` types:
```
array [0..2] of array [0..2] of T
```
No comma-separated multi-range shorthand.

**Proposed fix**: Document: "CHP-3 uses nested `array of` types
for multidimensional arrays, following M3 style.  FCSP's
comma-separated range shorthand (`T a[0..2,0..2]`) is not
available."

---

## Gap 19: Array as fixed type (FCSP's "arrays are fixed")

**FCSP says** (lines 781-783): "Except for arrays declared as
function parameters, arrays are 'fixed' in CSP, meaning that
the layout of every array is determined before program startup."

**CHP-3 says**: Supports both fixed-range (`array [0..N] of T`)
and open (`array of T`) arrays.  Open arrays have runtime bounds
via `first(a)` and `last(a)`.

**Proposed fix**: Document: "Fixed-range arrays have
elaboration-time constant bounds, like FCSP.  Open arrays
(`array of T`) are a CHP-3 addition following M3; their bounds
are determined at runtime."

---

## Summary

| # | Topic | Status |
|---|-------|--------|
| 1 | Empty records | CHP-3 allows, FCSP doesn't — document |
| 2 | Field defaults syntax | Intentional `:=` vs `=` — OK |
| 3 | Field access syntax | Intentional `.` vs `::` — OK |
| 4 | Field writability | **Missing** — add designator rule |
| 5 | Record assignment | Triage decided — add to manual |
| 6 | Array shape/rank/layout | **Missing** — add definitions |
| 7 | Array bounds checking | **Missing** — add runtime-error rule |
| 8 | Array partial indexing | **Missing** — document subarray access |
| 9 | Array assignment rules | Triage decided — add both rules |
| 10 | Fixed-width types | **Missing** — add section per triage |
| 11 | Enumerations | CHP-3 only — OK |
| 12 | Set types | CHP-3 only — OK |
| 13 | Represents types | CHP-3 only — OK |
| 14 | String type | Matches FCSP — OK |
| 15 | Nil type | CHP-3 only — OK |
| 16 | Boolean conversion | Intentional delta — OK |
| 17 | Structure declaration | Intentional — OK |
| 18 | Multidim arrays | CHP-3 uses M3 nesting — document |
| 19 | Array fixed/open | CHP-3 adds open arrays — document |

**7 items OK (documented or intentional), 6 items need new content,
6 items need small notes.**
