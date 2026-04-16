# FCSP vs CHP-3 Gap Analysis — Types, Represents, Pack/Unpack

**Date:** April 15, 2026
**Author:** Agent B
**Sources:**
- FCSP manual: `csp/doc/csp/csp.tex`
- CHP-3 manual: `cast3/doc/cast3-manual.tex`
- CHP-3 sexp schema: `cast3/contracts/sexp-schema.md`
- cspc codegen: `csp/src/codegen-m3.scm` (lines 245-467)
- cspc pack wrappers: `csp/src/pack.scm`
- cspc structs: `csp/src/structs.scm`
- cast3c records: `cast3/cast3c/src/cast3c-records.scm`

---

## 1. Unsigned Integer Types

**SYNTACTIC DIFFERENCE**

| | FCSP | CHP-3 |
|---|---|---|
| Syntax | `int(W)` | `nat[W]` (checked) or `bits[W]` (truncating) |
| Value range | 0 to 2^W - 1 | Same |
| Overflow | Not specified | `nat[W]`: checked error; `bits[W]`: modular wrap |

FCSP's `int(W)` is a single unsigned type.  CHP-3 splits this into two
types with different overflow semantics:

```
(* CHP-3 *)
var a : nat[8];    (* checked: 200 + 100 → ERROR *)
var b : bits[8];   (* truncating: 200 + 100 → 44 *)
```

```
// FCSP
int(8) a;
int(8) b;          // no overflow distinction
```

**Sexp mapping:** FCSP `(integer #f #f W range)` → CHP-3 `(nat-sugar-type W)`
or `(bits-type W)`.  The adapter maps both `nat-sugar-type` and `bits-type`
to cspc's `(integer #f #f W ())`.  Cspc does not distinguish checked vs
truncating at compile time — the distinction is a CHP-3 source-level
guarantee, not a runtime property.

---

## 2. Signed Integer Types

**SYNTACTIC DIFFERENCE**

| | FCSP | CHP-3 |
|---|---|---|
| Syntax | `sint(W)` | `int[W]` (checked) or `sbits[W]` (truncating) |
| Value range | -2^(W-1) to 2^(W-1)-1 | Same |

Same checked-vs-truncating split as unsigned.

```
(* CHP-3 *)
var s : sbits[16];   (* truncating signed *)
var t : int[16];     (* checked signed *)
```

```
// FCSP
sint(16) s;
```

**Sexp mapping:** FCSP `(integer #f #t W range)` → CHP-3 `(sbits-type W)`
or `(int-sugar-type W)`.  Adapter maps both to `(integer #f #t W ())`.

---

## 3. Unbounded Integer

**SYNTACTIC DIFFERENCE**

| | FCSP | CHP-3 |
|---|---|---|
| Syntax | `int` | `nat` (unsigned) or `int` (signed, in elaboration context) |
| Width | Unlimited | Unlimited |
| Usage | Variables, params, return types | Local variables, procedure params, ghost vars, constants only |

FCSP's `int` has no width bound and can be negative.  CHP-3's `nat` is
unbounded but unsigned; CHP-3 does not have a direct equivalent for an
unbounded signed integer in hardware context (only in elaboration-time
expressions).

---

## 4. Subrange Types

**CHP-3 ONLY**

CHP-3 has explicit subrange types:
```
nat[lo..hi]     (* unsigned subrange *)
int[lo..hi]     (* signed subrange *)
```

FCSP does not document subrange types.  The FCSP manual mentions only
`int(W)`, `sint(W)`, and `int`.

**Recommendation:** This is a useful CHP-3 extension for expressing
domain constraints.  The adapter handles it by computing
`ceiling-log2(hi+1)` for the width.

---

## 5. Boolean Type

**SEMANTIC DIFFERENCE**

| | FCSP | CHP-3 |
|---|---|---|
| Syntax | `bool` | `bool` |
| Values | `true`, `false` | `true`, `false` |
| true → int | -1 (all ones) | Distinct type, not nat[0..1] |

FCSP manual (section 3.2): "In cases where a boolean variable is
implicitly converted to int, false is interpreted as 0 and true is
interpreted as -1."

CHP-3 manual (section on bool): "Distinct from nat[0..1]."

The adapter currently converts `(bool-type)` → `(integer #f #f 1 ())`
(1-bit unsigned integer), mapping true → 1, false → 0.

**This is a semantic difference from FCSP's true = -1 convention.**
Cspc internally uses `-1` for true in compiled code (as seen in test
files: `(do (-1 ...))` for always-true loops).  The adapter's `true → 1`
mapping is correct for CHP-3 semantics but differs from FCSP's
convention.  This does not cause problems because cspc's boolean type
handling (`CspBoolean`) manages the mapping internally.

---

## 6. Structure Types

**SYNTACTIC DIFFERENCE**

| | FCSP | CHP-3 |
|---|---|---|
| Keyword | `structure` | `record` |
| Syntax style | C-like (type before name) | M3-like (name : type) |
| Init values | `= value` per field | Not in record type; init in assignment |
| Terminator | `)` + `;` | `end` + `;` |

FCSP:
```
structure header = (
  int(8) src = 0;
  int(8) dst = 0;
  int(32) data;
);
```

CHP-3:
```
type header = record
  src  : nat[8];
  dst  : nat[8];
  data : bits[32];
end;
```

**Sexp mapping:** FCSP `(structdecl name (decl1 ...) ...)` →
CHP-3 `(record-type (field "src" type) (field "dst" type) ...)`.
The adapter converts `(record-type ...)` to cspc's
`(structure #f anon ((decl1 ...) ...))` format.

**Field init values:** FCSP allows per-field init in the type
declaration.  CHP-3 does not — initialization is separate from
type definition (assignment after declaration).  This is a design
choice, not a limitation.

---

## 7. Structure Field Access

**IDENTICAL**

Both use `::` for field access:
```
h::src       // FCSP
h::src       (* CHP-3 *)
```

Parser note: CHP-3 parser actually uses `e::field` as documented.
The sexp is `(field-access expr "name")`.

---

## 8. Represents (Enumeration Encoding)

**CHP-3 ONLY** (language level)

CHP-3 has a `represents` type constructor:
```
type state    = { idle, fetch, execute, writeback };
type s_oh     = represents state as onehot;
type s_ord    = represents state as ord;
type s_gray   = represents state as gray;
type s_custom = represents state as {
  idle = 0, fetch = 1, execute = 3, writeback = 7
};
```

The FCSP manual does NOT document a `represents` keyword or enumeration
encoding syntax.  Enumeration types are not documented in the FCSP
manual at all.

**Implementation comparison:**

cast3c-records.scm implements represents via:
- Sexp: `(represents-type base-type (encoding-named "onehot"|"ord"|"gray"))`
  or `(represents-type base-type (encoding-explicit ("val1" 0) ...))`
- Three built-in encodings: ord (sequential), onehot (powers of 2), gray
- Explicit: arbitrary integer mapping
- Width: `ceiling(log2(max_value + 1))`
- Operations: `rep(e, T)`, `abstract(r)`, `decode(bits, T)`

cspc does NOT have represents handling — it has no enum type at the
compiler level (enumerations would be encoded as integers before
reaching cspc).

**Recommendation:** This is a CHP-3 extension.  It enables the compiler
to generate pack/unpack code for enumeration encoding, which FCSP
handles manually.

---

## 9. Enumeration Types

**CHP-3 ONLY** (language level)

CHP-3:
```
type state = { idle, fetch, execute, writeback };
```

With operations: `first(T)`, `last(T)`, `succ(e)`, `pred(e)`,
`ord(e)`, `val(n, T)`.

FCSP does not document enumeration types.  FCSP programs typically
use integer constants for state encoding.

**Sexp:** `(enum-type "idle" "fetch" "execute" "writeback")`

---

## 10. Set Types

**CHP-3 ONLY**

```
type irq_set = set of irq;
```

Operations: `+` (union), `-` (difference), `*` (intersection),
`in` (membership), `{}` (empty set).  Follows M3 Reference Section 2.2.4.

FCSP does not have set types.

**Sexp:** `(set-type base-type-expr)`

---

## 11. Array Types

**SYNTACTIC DIFFERENCE**

| | FCSP | CHP-3 |
|---|---|---|
| Syntax | `T a[lo..hi]` or `T a[N]` | `array [lo..hi] of T` |
| Multi-dim | `T a[0..2,0..2]` or `T a[3][3]` | `array [0..2] of array [0..2] of T` |
| Open arrays | Not documented | `array of T` |
| Element position | Before name (C-style) | After `of` keyword (M3-style) |

FCSP:
```
int(8) mem[0..255];
int(8) grid[4][4];
```

CHP-3:
```
var mem : array [0..255] of nat[8];
(* No shorthand for multi-dim arrays — nest array types *)
```

**Sexp:** Both produce `(array-type lo hi elem-type)`.

---

## 12. Bit Access / Slicing

**IDENTICAL**

Both use `{ Hi : Lo }` syntax:
```
x{7:0}          // FCSP
x{7:0}          (* CHP-3 *)
```

Single bit: `x{3}` means `x{3:3}`.

Type of result: `int(Hi - Lo + 1)` in FCSP, unsigned integer of same
width in CHP-3.

**Sexp:** `(bit-range expr hi lo)` in CHP-3.

---

## 13. Pack/Unpack

**SEMANTIC DIFFERENCE — NEEDS CAREFUL VERIFICATION**

### FCSP

Documented in manual (section 5.2.8):
```
sss = pack(ss);           // struct → int
unpack(x, sss);           // int → struct
```

Packing order (from FCSP manual):
- **Fields:** higher-order bits first, lower-order bits later
- **Arrays in structures:** lower-order bits first (earlier indices),
  higher-order bits later
- **Multi-dim arrays:** earlier indexes change slowest (row-major)

Example from manual:
```
structure s = ( int(8) a[4]; int(8) b; );
// a gets packed to higher bits, b to lower bits
// Within a: a[3] to highest bits, a[0] to lowest bits of a's range
// pack(ss) = 0x03020100bb
```

### CHP-3

The CHP-3 manual does NOT document `pack`/`unpack` as language
operations.  However:
- The sexp schema has `pack` and `unpack` expression nodes
- The adapter (`cast3c-adapter.scm`) converts `(assign lhs (pack rhs))` →
  `(assign lhs (call-intrinsic pack rhs))` and
  `(assign lhs (unpack rhs))` → `(eval (call-intrinsic unpack dest src))`
- `cast3c-records.scm` generates explicit `Word.Or`/`Word.LeftShift` for
  pack and `Word.Extract` for unpack

### Implementation comparison

**cspc (codegen-m3.scm):**
- Pack: walks fields in declaration order, calling `IntOps.pack_dynamic`
  for each field.  The pack routine shifts the accumulator and ORs in
  the field value.
- Unpack: walks fields in **reverse** declaration order (line 437),
  calling `IntOps.unpack_dynamic`.  The unpack routine masks and shifts
  the accumulator.
- Result: first field ends up at MSB (highest bit positions).

**cast3c (cast3c-records.scm):**
- Layout computed MSB-first: first field starts at offset
  `(total_width - field_width)`, subsequent fields at decreasing offsets.
- Pack: generates `Word.Or(Word.LeftShift(Word.And(value, mask), offset), ...)`
  for each field.
- Unpack: generates `Word.Extract(word, offset, width)` for each field.
- Result: first field at MSB (highest bit positions).

**Are they the same?**

Both place the first-declared field at the most significant bit
positions.  This matches the FCSP manual's "higher-order bits first"
rule for fields.

**Array packing order:** cspc uses `m3-initialize-array` which walks
array indices from low to high, packing each element in sequence.
Since pack accumulates by shifting left and ORing, earlier (lower)
indices end up at lower bit positions.  This matches the FCSP manual's
"arrays within structures are packed into lower-order bits first."
Cast3c does NOT currently handle arrays within structures — array
fields in records would need verification.

**Verdict:** Field-level packing order is **IDENTICAL** (MSB-first for
fields).  Array-within-struct packing in cast3c is **NEEDS VERIFICATION**
(cast3c-records.scm handles only scalar fields).

---

## 14. Packed Types

**IDENTICAL** (concept)

Both languages have the concept of packed (fixed-width) types:
- FCSP: structure is packed if all fields are fixed-width
- CHP-3: record is packed if all fields have known widths

The width computation algorithms are equivalent — sum of field widths.

---

## 15. Ghost Types

**CHP-3 ONLY**

CHP-3 adds ghost types for formal verification:
```
ghost var trace : seq of nat;
ghost var pending : set of nat[0..31];
ghost var cache : map from nat[8] to bits[32];
ghost var result : option nat[32];
```

These types exist only at the specification level and are erased at
compile time.  They extract to Lean 4 types for formal proofs.

FCSP has no ghost/verification type system.

---

## 16. Named Types / Type Aliases

**SYNTACTIC DIFFERENCE**

| | FCSP | CHP-3 |
|---|---|---|
| Alias syntax | Not documented | `type word = bits[32];` |
| Opaque types | Not documented | `type T <: process (...)` |
| Qualified types | Not documented | `Intf.TypeName` |

CHP-3 follows M3's module system with explicit type exports and
qualified imports.  FCSP has a different scoping model based on
process cells and inheritance.

---

## 17. Branded Types

**REMOVED FROM CHP-3**

The CHP-3 manual explicitly states (line 140): "The Modula-3 keyword
branded has been removed."  The sexp schema confirms:
`(branded-type inner) ;; REMOVED`.

Use opaque types (`type T <: U`) for abstraction instead.

---

## Summary Table

| Feature | Status | FCSP | CHP-3 | Notes |
|---|---|---|---|---|
| Unsigned integer | SYNTACTIC DIFF | `int(W)` | `nat[W]` / `bits[W]` | CHP-3 adds checked vs truncating |
| Signed integer | SYNTACTIC DIFF | `sint(W)` | `int[W]` / `sbits[W]` | Same split |
| Unbounded integer | SYNTACTIC DIFF | `int` | `nat` / `int` | CHP-3 separates signed/unsigned |
| Subranges | CHP-3 ONLY | — | `nat[lo..hi]`, `int[lo..hi]` | Explicit domain constraints |
| Boolean | SEMANTIC DIFF | `bool` (true=-1) | `bool` (distinct type) | Adapter maps true→1, not -1 |
| Structure | SYNTACTIC DIFF | `structure T = (...)` | `type T = record ... end` | C-style vs M3-style |
| Field access | IDENTICAL | `e::f` | `e::f` | Same syntax |
| Represents | CHP-3 ONLY | — | `represents E as enc` | Enum encoding specification |
| Enumerations | CHP-3 ONLY | — | `{ val1, val2, ... }` | With ord/succ/pred/val ops |
| Set types | CHP-3 ONLY | — | `set of T` | Subset of enumeration |
| Array types | SYNTACTIC DIFF | `T a[range]` | `array [range] of T` | C-style vs M3-style |
| Bit access | IDENTICAL | `e{hi:lo}` | `e{hi:lo}` | Same syntax and semantics |
| Pack | SEMANTIC DIFF | `pack(s)` returns int | `(call-intrinsic pack ...)` | See section 13 |
| Unpack | SEMANTIC DIFF | `unpack(s, val)` | `(call-intrinsic unpack ...)` | See section 13 |
| Pack field order | IDENTICAL | MSB-first | MSB-first | First field at highest bits |
| Pack array order | NEEDS VERIF | LSB-first | NEEDS VERIFICATION | cast3c may not handle yet |
| Ghost types | CHP-3 ONLY | — | seq, set, map, option | Formal verification support |
| Named types | SYNTACTIC DIFF | Not documented | `type T = expr` | M3 module system |
| Branded types | REMOVED | — | Removed | Use opaque types instead |

---

## Recommended Actions

1. **Pack/unpack array order (NEEDS VERIFICATION):** Verify that
   cast3c-records.scm correctly handles arrays within structures
   using FCSP's "lower-order bits first" convention.  Currently only
   scalar fields are handled.

2. **Boolean true value:** Document that CHP-3's `true` maps to `1`
   (not `-1` as in FCSP).  This is intentional — the adapter
   converts `(bool-lit #t)` → `1`.  Cspc's `CspBoolean` module
   manages the internal representation.

3. **Enum/represents pass-through:** Verify that cast3c's enum
   encoding (via `represents`) produces the same M3 code as manually
   encoding enums as integers (the FCSP approach).

4. **Subrange types:** These are a CHP-3 extension.  The adapter
   correctly computes `ceiling-log2(hi+1)` width for unsigned
   subranges.  No action needed.

5. **Structure field init:** CHP-3 intentionally separates type
   definition from initialization.  No action needed — this is a
   design choice.
