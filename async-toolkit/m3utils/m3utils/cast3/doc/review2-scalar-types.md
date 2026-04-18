# Review 2: Scalar Types — CHP-3 vs FCSP

Date: April 17, 2026.
Agent: A.

Scope: nat, int, bits, sbits, bool ONLY.

Sources:
- CHP-3: `cast3-manual.tex` §Storage Types (514–567), §Expression
  Semantics (596–616), §Fixed-Width Types (618–636), §Assignability
  (638–663), §The Subtype Relationship (870–923), §Bool/Int
  Conversion (2348–2362)
- FCSP: `csp.tex` §Integer types (695–709), §Boolean (711–716),
  §Integer assignment (1037–1046), §Initialization (993–1000),
  §Packed and fixed-width types (809–822)
- Triage: items 1 (fixed-width), 2 (assignability), 6 (expression
  type rule)

## 1. Integer type ranges

**FCSP**: `int` (unbounded), `int(W)` (unsigned [0..2^W-1]),
`sint(W)` (signed [-2^(W-1)..2^(W-1)-1]).

**CHP-3**: `nat` (unbounded unsigned), `int` (unbounded signed),
`nat[lo..hi]` (checked range, lo≥0), `int[lo..hi]` (checked signed
range), `nat[W]` (sugar for nat[0..2^W-1]), `int[W]` (sugar for
int[-2^(W-1)..2^(W-1)-1]), `bits[W]` (truncating unsigned [0..2^W-1]),
`sbits[W]` (truncating signed [-2^(W-1)..2^(W-1)-1]).

**Assessment**: CHP-3 is a strict superset.  FCSP's `int(W)` maps
to CHP-3's `bits[W]` (both truncating unsigned).  FCSP's `sint(W)`
maps to `sbits[W]`.  CHP-3 adds checked variants (`nat[lo..hi]`,
`int[lo..hi]`) and explicit range syntax that FCSP lacks.  Both
document the specific range formulas.

**Status**: DOCUMENTED.  The manual states the mapping (line 285)
and provides range formulas.  No gap.

## 2. Default values

**FCSP** (line 995): "For all integer types, zero."

**CHP-3** (manual line 1003 paraphrase): "If no initializer is given,
the variable is initialized to the first value of its type (0 for
naturals, first(T) for enumerations)."  Also: `bool` default is
`false` (implicit from "first value"); `string` default is `""`.

**Assessment**: CHP-3's "first value of its type" formulation covers
all cases but is less explicit than FCSP's enumeration.  However, the
manual now has a complete default initializer list in the triage
implementation (check if present).

**Status**: The triage decided to add a table.  Current manual
text at line 1003 covers the concept; verify the table was added.
Checking... line 1003 says "0 for naturals, first(T) for
enumerations" — this is incomplete (doesn't mention bits, sbits,
int, bool explicitly).

**Remaining gap**: The manual should explicitly state:
`bits[W]` → 0, `sbits[W]` → 0, `int[lo..hi]` → 0 (if 0 is in
range; otherwise lo), `bool` → false.  Currently only nat and enum
are listed.

## 3. Overflow/truncation — checked vs truncating

**FCSP** (line 1039): All integer types mutually assignable;
assignment uses two's-complement bitwise copy, discarding excess bits.
FCSP has ONE overflow behavior: truncation.  No checked variants.

**CHP-3** (line 544, 521): Two distinct overflow behaviors:
- `bits[W]`/`sbits[W]`: truncating (mod 2^W), no error
- `nat[lo..hi]`/`int[lo..hi]`: checked, runtime error if out of range

**Assessment**: CHP-3 is more nuanced than FCSP.  The checked types
are a CHP-3 extension with no FCSP equivalent.  The manual documents
both behaviors clearly with examples (lines 571–577).

**Status**: DOCUMENTED.  The §Expression Semantics section (596–604)
and the §Assignability section (646–652) both explain the distinction.
The two's-complement language from FCSP is present (line 647–648).
No gap.

## 4. Two's-complement assignment semantics

**FCSP** (line 1042): "interpreting the RHS as a two's-complement
number and performing a bitwise assignment into the locations
representing the LHS, also interpreted as a two's-complement number,
discarding any bits that do not fit."

**CHP-3** (line 647): "The RHS is interpreted as a two's-complement
number; assignment performs a bitwise copy into the target locations,
discarding bits that do not fit (following FCSP)."

**Assessment**: Match.  CHP-3 explicitly cites FCSP and uses the
same language.  No gap.

## 5. Bool-to-integer conversion

**FCSP** (line 715): "In cases where a boolean variable is implicitly
converted to int, false is interpreted as 0 and true is interpreted
as -1."  FCSP has IMPLICIT conversion.

**CHP-3** (line 653–654): "Bool is not implicitly assignable to or
from integer.  Use b2i()/i2b() explicitly."  CHP-3 PROHIBITS implicit
conversion.  b2i(true)=1, NOT -1.

**Assessment**: Intentional difference, explicitly documented.
CHP-3 manual line 2361: "CHP-3 uses b2i(true) = 1.  FCSP uses
true = -1; this is an intentional difference."  Also line 285:
"b2i(true) = 1 in CHP-3; FCSP uses true = -1."

**Status**: DOCUMENTED.  The difference is stated twice.  No gap.

## 6. Expression type rule

**FCSP**: "Every integer expression has type int regardless of the
types of its operands" (implied by §Integer types).

**CHP-3** (line 598): "All integer subexpressions evaluate in
unbounded integer arithmetic (following FCSP).  No intermediate
result overflows or truncates."

**Assessment**: CHP-3 documents this per triage item 6.  The manual
adds the operand-type clarification (line 600): "The operand types
(nat, int, bits, sbits) do not affect expression evaluation — only
assignment to a storage location applies the target type's semantics."

**Status**: DOCUMENTED.  Matches and extends FCSP.  No gap.

## 7. Fixed-width property

**FCSP** (line 809): "The following types are of fixed width: signed
integers, unsigned integers, and booleans."  Defines packed
structures and packed arrays recursively.

**CHP-3** (line 620): "A type is fixed-width if its bitsize is
statically known."  Lists: bits[W], sbits[W], nat[lo..hi],
int[lo..hi], bool, enumerations, records and arrays of fixed-width.
Not fixed-width: string, unbounded nat, unbounded int.

**Assessment**: CHP-3 documents this per triage item 1.  Matches
FCSP and extends to CHP-3's additional types.  No gap.

## 8. Subtype relationships between scalar types

**FCSP**: No explicit subtyping.  All integer types are mutually
assignable (flat, no hierarchy).

**CHP-3** (line 874–923): Defines subtype relationships:
- `nat[a..b] <: nat[c..d]` iff c≤a and b≤d (subrange containment)
- `int[a..b] <: int[c..d]` iff c≤a and b≤d
- `bits[W] <: nat[0..2^W-1]` always (same value set)
- `nat[0..2^W-1] <: bits[W]` always

**Assessment**: CHP-3 extends FCSP with a proper subtype hierarchy.
This is a CHP-3 feature, not an FCSP inheritance.  Well-documented
with a summary table.  No gap.

## 9. bits[W] and nat[W] — same value set

**FCSP**: Only has `int(W)` — no separate checked variant.

**CHP-3** (line 550): "bits[W] and nat[W] have the same value set
and are mutual subtypes.  The difference is a storage annotation:
checked (nat) vs truncating (bits).  In expressions, both use
unbounded arithmetic."

**Assessment**: This is CHP-3's key innovation over FCSP.  The
"storage annotation" concept (same values, different overflow
behavior) is clearly documented.  No gap.

## 10. sbits[W] — signed truncating

**FCSP** (line 701): `sint(W)` contains [-2^(W-1)..2^(W-1)-1].
Same truncation behavior as `int(W)` per the general integer
assignment rule.

**CHP-3** (line 555): "sbits[W] — W-bit signed two's complement,
wraps.  Signed variant of bits.  Wraps on overflow."

**Assessment**: Match in semantics.  CHP-3's description is terse
(2 lines).  Could note the range formula like nat[W] does, but
the `int[W]` sugar already documents it (line 533).  Minor.

**Possible improvement**: Add the explicit range to the sbits
description: "sbits[W] contains [-2^(W-1)..2^(W-1)-1], wrapping
via two's-complement arithmetic on overflow."

## 11. Unbounded nat vs FCSP's int

**FCSP** (line 698): `int` "contains zero, all positive integers
(Peano natural numbers), and the negation of the positive integers."

**CHP-3** (line 524): "Unbounded nat (no brackets) is available
everywhere: local variables, procedure parameters, ghost variables,
constants."

**Assessment**: CHP-3 has BOTH unbounded `nat` (non-negative) and
unbounded `int` (signed), while FCSP has only unbounded `int`
(signed).  CHP-3's unbounded nat is a new type not in FCSP.
It is documented but could note the FCSP correspondence:
"unbounded nat is CHP-3-specific; FCSP's unbounded int corresponds
to CHP-3's unbounded int."

## Summary

| Item | Status | Notes |
|------|--------|-------|
| 1. Integer ranges | DOCUMENTED | CHP-3 superset of FCSP |
| 2. Default values | PARTIAL | nat/enum listed; bits/sbits/int/bool defaults not explicit |
| 3. Checked vs truncating | DOCUMENTED | Clear distinction with examples |
| 4. Two's-complement | DOCUMENTED | FCSP language lifted verbatim |
| 5. Bool-to-int | DOCUMENTED | Intentional difference stated twice |
| 6. Expression type rule | DOCUMENTED | Matches and extends FCSP |
| 7. Fixed-width property | DOCUMENTED | Per triage item 1 |
| 8. Subtype relationships | DOCUMENTED | CHP-3 extension, well-documented |
| 9. bits/nat same values | DOCUMENTED | "Storage annotation" concept clear |
| 10. sbits range | MINOR | Could add explicit range formula |
| 11. Unbounded nat | MINOR | Could note FCSP correspondence |

**Overall**: CHP-3's scalar type documentation is comprehensive.
The triage findings (items 1, 2, 6) have been implemented.  Only
two minor improvements remain: (a) explicit default values for
bits/sbits/int/bool, (b) sbits explicit range formula.
