# Type System Review: CHP-3 Manual vs FCSP Manual

Date: April 17, 2026.
Agent: A.

Sources:
- CHP-3: `cast3/doc/cast3-manual.tex` §Types (lines 475–714)
- FCSP: `csp/doc/csp/csp.tex` §Types (lines 692–822), §Initialization (963–1001), §Assignment (1027–1140)

## Gap 1: Integer type naming mismatch

**FCSP says**: Three integer types: `int` (unbounded), `int(W)` (unsigned W-bit), `sint(W)` (signed W-bit). `int(W)` contains [0..2^W-1]. `sint(W)` contains [-2^(W-1)..2^(W-1)-1].

**CHP-3 says**: Four integer types: `nat[lo..hi]` (checked unsigned range), `int[lo..hi]` (checked signed range), `bits[W]` (truncating unsigned), `sbits[W]` (truncating signed). Also `nat[W]` as sugar for `nat[0..2^W-1]` and `int[W]` for `int[-2^(W-1)..2^(W-1)-1]`.

**Assessment**: CHP-3 has a richer type system (checked vs truncating, explicit ranges). FCSP's `int(W)` maps to CHP-3's `bits[W]` (both are truncating unsigned). FCSP's `sint(W)` maps to `sbits[W]`. CHP-3 adds the checked variants (`nat[lo..hi]`, `int[lo..hi]`) which FCSP lacks.

**Proposed fix**: Add a mapping table to the CHP-3 manual: "FCSP `int(W)` → CHP-3 `bits[W]`; FCSP `sint(W)` → CHP-3 `sbits[W]`. CHP-3's `nat[lo..hi]` and `int[lo..hi]` have no FCSP equivalents (new checked types)."

## Gap 2: Integer overflow/truncation semantics

**FCSP says** (§Integer assignment, line 1039): "The three kinds of integer types are all assignable to each other by virtue of the fact that all integer right-hand-sides are interpreted as being of type `int`. Assigning a value of type `int` to a variable of type `int(W)` or `sint(W)` is done by interpreting the RHS as a two's-complement number and performing a bitwise assignment into the locations representing the LHS, also interpreted as a two's-complement number, discarding any bits that do not fit in the target locations."

**CHP-3 says** (§Expression Semantics, line 567): "All numerical expression evaluation is in unbounded integer. The target type of an assignment determines truncation or checking." Then gives examples of checked (`nat`) vs truncating (`bits`).

**Assessment**: CHP-3 documents the concept but doesn't specify the exact two's-complement bitwise assignment semantics that FCSP specifies. The "discarding bits" language is important for defining what happens when assigning negative values to unsigned types.

**Proposed fix**: Add FCSP's precise language about two's-complement interpretation and bitwise truncation. Also clarify: for `nat[lo..hi]`, a checked runtime error occurs when the value falls outside [lo..hi]; for `bits[W]`, the value is reduced mod 2^W with no error.

## Gap 3: Boolean-to-integer implicit conversion

**FCSP says** (§Boolean, line 715): "In cases where a boolean variable is implicitly converted to `int`, `false` is interpreted as 0 and `true` is interpreted as -1."

**CHP-3 says** (§Boolean, line 534): "Two values: `true` and `false`. Operators: & (and), | (or), ^ (xor), ~ (not). Distinct from `nat[0..1]`."

**Assessment**: CHP-3 doesn't document the boolean-to-integer conversion rule at all. FCSP says true=-1; CHP-3 is silent. The cast3c adapter uses true=1 (CHP-3 convention) while the cspc runtime uses true=-1 (FCSP convention). This is a known semantic difference but the manual doesn't document either.

**Proposed fix**: Add: "When a boolean value is used in an integer context (e.g., `x := b & 0xFF` where `b` is bool), `false` is interpreted as 0. The interpretation of `true` depends on the compilation target: FCSP uses -1 (all bits set); CHP-3 synthesis uses 1 (one bit set). Use `b2i()` for explicit, portable conversion."

## Gap 4: Structure (record) field initializers

**FCSP says** (§Structure types, line 744): Field declarations have the form `Type fieldName = initial;` where `initial` is a constant expression. Empty structures are NOT allowed.

**CHP-3 says** (§Record Types, line 579): Shows `record ... end` syntax with named typed fields. "Empty records are legal."

**Assessment**: Two discrepancies: (1) FCSP allows per-field initializers in the type declaration; CHP-3 doesn't mention them. (2) FCSP says empty structures are not allowed; CHP-3 says empty records ARE legal.

**Proposed fix**: Document whether CHP-3 records support per-field default initializers (they should, per M3 heritage). Resolve the empty-record discrepancy — if CHP-3 allows them, note the deviation from FCSP.

## Gap 5: String type — operations and assignability

**FCSP says** (§String, §Integer to string assignment): Strings have concatenation (`+`), integer-to-string conversion, `string(x,base)` function, `print(string)`, and integers are assignable to string variables (decimal representation).

**CHP-3 says** (§String, line 540): Documents concatenation with `+` (including int+string), `string(x, base)`, and states "An integer is assignable to a string variable." Also: "string is not a fixed-width type. It cannot appear in port declarations or synthesizable process types."

**Assessment**: CHP-3 is well-documented here, and adds the important note about synthesizability. Matches FCSP for the documented operations.

**Proposed fix**: None needed — CHP-3 matches FCSP and adds useful synthesizability context.

## Gap 6: Default initializers

**FCSP says** (§Initialization, line 993): Default initializers: "For all integer types, zero. For `bool`, `false`. For `string`, the empty string `""`."

**CHP-3 says**: Documents `string` default (line 552: `""`). The manual mentions (line 1003): "If no initializer is given, the variable is initialized to the first value of its type (0 for naturals, `first(T)` for enumerations)." But doesn't explicitly list all defaults.

**Assessment**: CHP-3 partially documents defaults but doesn't have a clean enumeration like FCSP does.

**Proposed fix**: Add a section "Default Initializers" with a table: `nat` → 0, `int` → 0, `bits` → 0, `sbits` → 0, `bool` → false, `string` → "", `enum` → first value, `record` → each field's default, `array` → each element's default.

## Gap 7: Array multidimensional and shape concepts

**FCSP says** (§Array types, line 761): Defines "shape" (sequence of lengths), "layout" (lengths + starting indexes), "rank" (number of dimensions). Arrays are "fixed" (layout determined before startup). Supports two syntax forms: `T a[0..2,0..2]` and `T b[0..2][0..2]`.

**CHP-3 says** (§Array Types, line 669): `array [0..1023] of bits[32]`. Fixed-range indexing. Open arrays with `array of T`. Multi-dimensional via nesting: `array of array [0..3] of nat[8]`.

**Assessment**: CHP-3 doesn't define shape/layout/rank terminology. Doesn't support the comma-separated multi-index syntax `a[0..2,0..2]`. Only supports nesting for multi-dimensional arrays.

**Proposed fix**: Add definitions for shape, layout, and rank (borrowed from FCSP). Note that CHP-3 uses the nesting syntax `array [D1] of array [D2] of T` rather than FCSP's comma syntax.

## Gap 8: Packed and fixed-width types

**FCSP says** (§Packed and fixed-width types, line 809): "The following types are of fixed width: signed integers, unsigned integers, and booleans." Defines packed structure types and packed array types (recursively). Lists non-fixed-width types: strings, `int`, and composites containing them.

**CHP-3 says**: Not mentioned. The manual notes that `string` "cannot appear in port declarations or synthesizable process types" (line 547) but doesn't have a general definition of fixed-width vs variable-width.

**Proposed fix**: Add a section "Fixed-Width Types" defining which types are fixed-width (synthesizable) and which are not. This is critical for hardware synthesis — every port and channel type must be fixed-width.

## Gap 9: Enumeration operations completeness

**FCSP says**: No explicit enumeration type in the FCSP manual (FCSP uses integer constants for opcodes, not enum types).

**CHP-3 says**: Enumerations with `first`, `last`, `succ`, `pred`, `ord`, `val`. Plus `represents` for encoding, `set of` for classification.

**Assessment**: CHP-3 has a much richer enumeration system than FCSP. No gap to fill — CHP-3 is the authority here.

**Proposed fix**: None needed.

## Gap 10: Type compatibility and assignability rules

**FCSP says** (§Assignment, line 1029): Enumerates explicit rules: general assignability (same type), integer cross-assignability (all integer types assignable to each other), array assignability (same rank + element compatibility), integer-to-string assignability.

**CHP-3 says**: No explicit assignability section. Assignment semantics are described per-type (checked for nat, truncating for bits) but there's no unified "what is assignable to what" section.

**Assessment**: CHP-3 is missing a complete assignability specification.

**Proposed fix**: Add a section "Type Compatibility and Assignability" listing all type pairs and whether assignment is allowed: nat↔bits (yes, different storage), nat↔int (yes), bits↔sbits (yes), bool↔integer (explicit via b2i/i2b), string←integer (yes), record←record (same type only), array←array (same shape + element compatibility).

## Gap 11: Nodes (shared variables)

**FCSP says** (§Nodes, line 858): Nodes are shared boolean variables with eventual consistency semantics, attached to node ports (input/output/inout). Multiple observers may see updates in different orders.

**CHP-3 says**: Not mentioned in the Types chapter. The manual references `port` and `strap` but not shared-variable nodes.

**Assessment**: CHP-3 intentionally omits nodes — CHP-3's channel-based communication model doesn't need them. This is a deliberate design decision, not a gap.

**Proposed fix**: Add a note: "CHP-3 does not support FCSP node ports (shared variables). All inter-process communication uses channels. PRS blocks may reference node-like signals but these are outside the CHP type system."

## Gap 12: Implicit variable declaration

**FCSP says** (§Initialization, line 965): "All declared variables, whether explicitly declared or implicitly declared as type `int` by being used without a declaration."

**CHP-3 says**: Variables must be explicitly declared with `var`.

**Assessment**: CHP-3 requires explicit declaration — no implicit `int` variables. This is intentional (stronger typing).

**Proposed fix**: Add a note: "Unlike FCSP, CHP-3 requires explicit variable declarations. There is no implicit `int` type for undeclared variables."

## Summary

| Gap | Severity | Action |
|-----|----------|--------|
| 1. Integer type naming | LOW | Add mapping table |
| 2. Overflow semantics | MEDIUM | Add two's-complement language |
| 3. Bool-to-int conversion | HIGH | Document the conversion rule |
| 4. Record field initializers | MEDIUM | Document support (or lack thereof) |
| 5. String operations | NONE | Already documented |
| 6. Default initializers | MEDIUM | Add comprehensive table |
| 7. Array shape/rank | LOW | Add terminology |
| 8. Fixed-width types | HIGH | Add synthesizability section |
| 9. Enum operations | NONE | CHP-3 is more complete |
| 10. Assignability rules | HIGH | Add assignability section |
| 11. Nodes | LOW | Add "not supported" note |
| 12. Implicit declaration | LOW | Add "not supported" note |
