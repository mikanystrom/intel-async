# LRM Delta: Structural Type Identity

## 1. Expand the Type Equivalence section (line 1059)

Current text (lines 1063-1065):

> CHP-3 uses structural equivalence: two types with the same
> structure are the same type.  There is no `branded` keyword,
> so structural equivalence is the only rule.

Proposed replacement:

---

CHP-3 uses **structural equivalence** (following Modula-3,
SRC-RR-52 Section 2.3): two types are **structurally identical**
if and only if their fully expanded definitions are the same.
Type aliases are expanded, generic parameters are substituted,
and the resulting type expressions are compared.

There is no `branded` keyword; structural equivalence is the
only rule.

Two types are structurally identical when:

- **Integer types:** same signedness and width.
  `bits[8]` = `bits[8]`.  `bits[8]` /= `sbits[8]`.
  `nat[0..255]` = `bits[8]` (both unsigned, 8-bit).
- **Bool:** `bool` = `bool`.
- **Enum types:** same member names in the same order.
- **Record types:** same field names, same field types
  (recursively), in the same order.
- **Array types:** same index range and structurally
  identical element type.
- **Set types:** same base enum type.
- **Represents types:** same base enum type and same
  encoding.
- **Named types:** expand the alias and compare the
  underlying type.
- **Generic instances:** expand the generic with its
  actual parameters and compare the resulting type.

Type names are irrelevant.  `type A = bits[8]` and
`type B = bits[8]` are the same type.

---

## 2. Clarify "Exact type match" for VAR parameters (lines 2190, 2201)

Current text:

> Exact type match required.

Proposed change:

> The actual's type must be structurally identical to the
> formal's type (see Section 5.2, Type Equivalence).

Same change at both line 2190 (+/out) and line 2201 (+-/VAR).

## 3. Change "compatible" to "structurally identical" for channels (line 1324)

Current text:

> the elaborator checks that connected ports have compatible types.

Proposed change:

> the elaborator checks that connected ports have structurally
> identical types.

## Rationale

"Compatible" is vague. "Exact type match" is precise but could
be misread as requiring textual identity of type names.
"Structurally identical" is unambiguous: expand all aliases and
compare the structure. This is the same rule as M3's VAR
parameter binding (SRC-RR-52 Section 2.3.1).

The rule is the same for VAR parameters and channels because
the semantics are the same: both create an alias or conduit
where sender and receiver must agree on the type.
