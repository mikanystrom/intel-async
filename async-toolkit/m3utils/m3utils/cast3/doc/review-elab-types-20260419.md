# Critical Review: Elaborator Type System

Date: April 19, 2026
Reviewer: Agent C
Source files: `cast3/elaborate/src/types.scm` (767 lines),
`cast3/elaborate/src/elaborate.scm` (~3900 lines)
Reference: `cast3/doc/cast3-manual.tex` (language reference manual)

---

## 1. Type Representations

### Question: Does every type in the manual have a representation?

| Manual Type | types.scm Representation | Status |
|-------------|-------------------------|--------|
| `nat[lo..hi]` | `(nat-type lo hi)` | OK |
| `nat[W]` (sugar) | `(nat-sugar-type W)` → resolved to `(nat-type 0 2^W-1)` | OK |
| `nat` (unbounded) | `(nat-unbounded)` | OK |
| `int[lo..hi]` | `(int-type lo hi)` | OK |
| `int[W]` (sugar) | `(int-sugar-type W)` → resolved to `(int-type ...)` | OK |
| `int` (unbounded) | `(int-unbounded)` | OK |
| `bits[W]` | `(bits-type W)` | OK |
| `sbits[W]` | `(sbits-type W)` | OK |
| `bool` | `(bool-type)` | OK |
| `string` | `(string-type)` | OK |
| `nil` | — | **MISSING** |
| `record ... end` | `(record-type (field ...) ...)` | OK |
| `enum { ... }` | `(enum-type val1 val2 ...)` | OK |
| `represents T as E` | `(represents-type abs encoding)` | OK |
| `set of T` | `(set-type base)` | OK |
| `array[lo..hi] of T` | `(array-type lo hi elem)` | OK |
| `array of T` (open) | `(open-array-type elem)` | OK |
| `channel(T)` | `(channel-type data)` | OK |
| `process(ports)` | `(process-type port ...)` | OK |
| `shared T` | `(shared-type inner)` | OK |
| `branded T` | `(branded-type inner)` | OK* |
| `seq of T` (ghost) | `(seq-type T)` — predicate only | OK |
| `map from K to V` (ghost) | `(map-type K V)` — predicate only | OK |
| `option T` (ghost) | `(option-type T)` — predicate only | OK |

**Finding N1: `nil` type has no representation.** The manual (§4.10)
documents `nil` as a type for synchronization-only channels. The parser
emits `(nil-type)` but types.scm has no constructor, predicate, or
handler. The resolve-type function has no case for `(nil-type)`. The
bitsize function has no handler (should return 0 bits).

**Finding N2: `branded` is listed as "removed" in the manual** (§1.3
item 4: "Branding removed"), but types.scm still has a `branded-type`
constructor and full support in type-equal?, bitsize, and type->string.
The manual says "use opaque types for abstraction." This is a
manual/code disagreement — the code supports it but the manual says it's
removed.

---

## 2. Subtype Checks

### Question: Are subtype checks correct per the manual?

The manual (§5) defines subtyping rules. The elaborator implements
them in `subtype?` (types.scm lines 453-574).

| Manual Rule | Implementation | Status |
|-------------|---------------|--------|
| `nat[a..b] <: nat[c..d]` iff c≤a, b≤d | Lines 475-479 | OK |
| `int[a..b] <: int[c..d]` iff c≤a, b≤d | Lines 482-486 | OK |
| `nat[a..b] <: int[c..d]` iff c≤a, b≤d | Lines 489-493 | OK |
| `nat[a..b] <: nat-unbounded` | Line 496 | OK |
| `int[a..b] <: int-unbounded` | Line 499 | OK |
| `nat-unbounded <: int-unbounded` | Line 505 | OK |
| `nat[a..b] <: int-unbounded` | Line 502 | OK |
| `bool <: nat[0..1]` | Lines 459-461 | OK |
| `bool <: int[0..1]` | Lines 464-466 | OK |
| `bool <: nat-unbounded` | Line 469 | OK |
| `bool <: int-unbounded` | Line 472 | OK |
| `bits/sbits: no subtyping` | Manual rule 10 | **INCORRECT** |
| `process T <: process U` | Lines 556-571 | OK |

**Finding S1: bits/sbits subtyping contradicts the manual.**
The manual (§5.2) says "bits[W] and nat[W] have the same value set
and are mutual subtypes." It also says in the subtype rules:
"bits/sbits: no subtyping (ring types are not ordered)." These
statements contradict each other within the manual itself.

The code implements:
- `bits[W] <: nat[0..2^W-1]` (line 509) — mutual subtype
- `nat[0..2^W-1] <: bits[W]` (line 517) — mutual subtype
- `bits[W] <: nat-unbounded` (line 525) — bits embeds in nat
- `bits[W] <: int-unbounded` (line 528) — bits embeds in int
- `sbits[W] <: int-unbounded` (line 531)
- `sbits[W] <: int[lo..hi]` if range fits (line 534)
- `bits[W1] <: bits[W2]` if W1 ≤ W2 (line 542) — **width subtyping**
- `sbits[W1] <: sbits[W2]` if W1 ≤ W2 (line 547) — **width subtyping**

The bits-width subtyping (narrower <: wider) is implemented but not
documented in the manual. The manual says "no subtyping" for ring types,
but the code allows it. This is a **manual contradiction** — one place
says mutual subtypes, another says no subtyping.

**Finding S2: `int-unbounded <: nat-unbounded` missing.**
The code does not implement `int-unbounded <: nat-unbounded` (which
would be incorrect anyway — ints include negatives). This is correct
behavior.

**Finding S3: `bool <: bits[1]` not implemented.**
The code has `bool <: nat[0..1]` and `bool <: int[0..1]` but not
`bool <: bits[1]`. Since `nat[0..1] <: bits[1]`, this could be
transitive, but `subtype?` doesn't compute transitivity.

---

## 3. Assignability

### Question: Is assignability implemented per the manual?

The manual (§4.7) defines assignability rules. The elaborator implements
them in `assignment-compat` (types.scm lines 668-728).

| Manual Rule | Implementation | Status |
|-------------|---------------|--------|
| Same type → ok | Line 671 | OK |
| Integer types mutually assignable | Lines 674-707 | OK |
| `nat/int` → `nat/int`: checked | Lines 693-698 | OK |
| `nat/int` → `bits/sbits`: truncating | Lines 702-707 | OK |
| `bits/sbits` → `nat/int`: checked | Lines 693-698 | OK |
| `bool` not implicitly to/from int | Lines 710-715 | **INCORRECT** |
| Integer → string | Lines 719-725 | OK |
| Record: same type only | Falls through to 'error | OK |
| Array: same shape, assignable elements | Falls through to 'error | **INCOMPLETE** |
| Enum: same type only | Falls through to 'error | OK |

**Finding A1: Bool-to-integer assignability contradicts the manual.**
The manual (§4.7) says: "Bool is not implicitly assignable to or from
integer. Use b2i()/i2b() explicitly." But the code at lines 710-715
returns `'ok` for `bool → nat/int/bits/sbits`. This means the
elaborator silently allows `var n : nat[8]; n := true;` without
requiring `b2i()`.

**Finding A2: Array assignability not fully implemented.**
The code has no array-type case in `assignment-compat`. It falls through
to the final `'error` clause. The manual says arrays with the same shape
and assignable element types should be assignable.

**Finding A3: Enum cross-assignment is caught in tc-assign! (line 2752)
but not in assignment-compat.** The code has a separate ad-hoc check
in tc-assign! rather than in the central assignment-compat function.
This means other callers of assignment-compat (e.g., tc-send!) won't
catch enum cross-assignment.

---

## 4. Shared Variables

### Question: Are shared variables handled correctly?

| Requirement (Manual §10.3) | Implementation | Status |
|---------------------------|---------------|--------|
| `shared` is a type constructor | `(shared-type inner)` in types.scm | OK |
| Directions: -, +, +- legal | strap-port with direction symbol | OK |
| No send/recv on shared vars | Not enforced | **MISSING** |
| Must have ≥1 writer | tc-check-shared-dirs! line 3453 | OK |
| Must have ≥1 reader | tc-check-shared-dirs! line 3458 | OK |
| Multiple writers: proof obligation | tc-check-shared-dirs! line 3463 | OK |
| Synthesis: plain wire | Out of elaborator scope | N/A |

**Finding SH1: No enforcement that shared variables cannot be used in
send/recv operations.** The manual says "No protocol — no send/recv
on shared variables." The elaborator's tc-send! and tc-recv! check
port direction but don't check whether the port is a strap-port
(shared variable). A strap-port used in a send statement would
be accepted without error.

---

## 5. String Type

### Question: Is string type handled?

| Requirement | Implementation | Status |
|-------------|---------------|--------|
| Constructor | `(string-type)` | OK |
| Predicate | `string-type?` | OK |
| bitsize returns #f | Line 297 | OK |
| bitsize(string) → error | elaborate.scm line 693-694 | OK |
| bytesize(string) → error | elaborate.scm line 700-701 | OK |
| type-equal? | Line 417 | OK |
| type->string | Line 626 | OK |
| Assignment compat | Lines 719-725 | OK |
| Int → string coercion | Returns 'coerce | OK |
| Not synthesizable (port warning) | elaborate.scm type-check-process! | OK |
| resolve-type handles it | Line 880 | OK |

**Finding ST1: No default initializer for string.**
The manual says the default initializer for string is `""`. The
elaborator does not generate or verify default initializers.
`tc-var-decl!` registers the type but doesn't check or set a default.
This is acceptable since defaults are a runtime concern, but the
elaborator also doesn't verify that string variables are initialized
before use.

---

## 6. Default Initializers

### Question: Are default initializers correct?

The manual (§4.6) defines defaults: 0 for integers, false for bool,
"" for string, first(T) for enum, per-field for records.

**Finding D1: The elaborator does not generate or validate default
initializers.** Variable declarations (`var x : T;`) are registered
in the type environment without any default value check. The runtime
is responsible for initializing variables. This is a design choice,
not a bug — but it means uninitialized variable usage is not detected.

**Finding D2: `check-range-init!` only checks `int-lit` values.**
If a variable is initialized with a computed expression
(`var x : nat[8] := foo()`), the range check is skipped. Only
literal initializers are statically checked.

---

## 7. Type Operations

### Question: Are all type operations implemented?

| Operation | Manual | eval-const | resolve-expr | Status |
|-----------|--------|------------|-------------|--------|
| `bitsize(T)` | §4.6 | Line 691 | Line 1008 | OK |
| `bytesize(T)` | §4.6 | Line 698 | Line 1008 | OK |
| `first(T)` | §4.8 | Line 706 | Line 1008 | OK |
| `last(T)` | §4.8 | Line 713 | Line 1008 | OK |
| `succ(e)` | §4.8 | — | — | **MISSING** |
| `pred(e)` | §4.8 | — | — | **MISSING** |
| `ord(e)` | §4.8 | — | — | **MISSING** |
| `val(n, T)` | §4.8 | — | — | **MISSING** |
| `rep(e, T)` | §4.8 | — | — | **MISSING** |
| `abstract(r)` | §4.8 | — | — | **MISSING** |
| `decode(bits, T)` | §4.8 | — | — | **MISSING** |
| `b2i(b)` | §4.7 | — | — | **MISSING** |
| `i2b(n)` | §4.7 | — | — | **MISSING** |
| `log2(n)` | FCSP | — | — | **MISSING** |

**Finding O1: 9 type operations are missing from the elaborator.**
The operations `succ`, `pred`, `ord`, `val`, `rep`, `abstract`,
`decode`, `b2i`, and `i2b` are documented in the manual and handled
by the interpreter (`interp.scm`) and Lean extractor
(`extract-lean.scm`), but the elaborator's eval-const and resolve-expr
do not recognize them. This means:
- `const X = ord(fetch);` → not evaluated at elaboration time
- `const Y = succ(idle);` → not evaluated
- `const Z = b2i(true);` → not evaluated

These are passed through as unevaluated expressions, which may cause
errors downstream.

**Finding O2: `first(T)` and `last(T)` are implemented for nat-type,
int-type, and enum-type but NOT for bits-type, sbits-type, or array-type.**
The manual implies these should work for any bounded type:
- `first(bits[8])` should return 0
- `last(bits[8])` should return 255
- `first(array[3..7] of T)` should return 3

---

## Summary of Findings

| ID | Severity | Category | Description |
|----|----------|----------|-------------|
| N1 | **High** | Missing type | `nil` type has no representation |
| N2 | Low | Code/manual | `branded` type supported in code but "removed" in manual |
| S1 | **Medium** | Manual contradiction | bits/sbits subtyping rules contradict within manual |
| S2 | None | Correct | `int-unbounded <: nat-unbounded` correctly absent |
| S3 | Low | Missing rule | `bool <: bits[1]` not directly implemented |
| A1 | **High** | Incorrect | Bool silently assignable to int (manual says use b2i) |
| A2 | Medium | Incomplete | Array assignability not implemented |
| A3 | Low | Design | Enum cross-assignment check not in central function |
| SH1 | Medium | Missing check | No enforcement that shared vars can't be send/recv targets |
| ST1 | Low | Acceptable | No default initializer verification |
| D1 | Low | Design choice | No uninitialized variable detection |
| D2 | Low | Limitation | Range check only on literal initializers |
| O1 | **High** | Missing ops | 9 type operations not in elaborator (succ, pred, ord, val, rep, abstract, decode, b2i, i2b) |
| O2 | Medium | Incomplete | first/last not implemented for bits, sbits, array |

### Priority Fixes

1. **N1** (nil type): Add `(nil-type)` constructor, predicate, handlers
   in types.scm. Add to resolve-type, bitsize (return 0), type-equal?,
   type->string.

2. **A1** (bool assignment): Fix `assignment-compat` to return `'error`
   for bool→int and int→bool assignments. Add `b2i`/`i2b` to eval-const.

3. **O1** (missing ops): Add `succ`, `pred`, `ord`, `val` to eval-const
   for enum types. Add `b2i`, `i2b` as built-in functions.

4. **S1** (manual contradiction): Resolve in manual. The code's behavior
   (mutual subtypes for bits/nat, width subtyping for bits/bits) is
   reasonable and well-implemented. Update the manual to match.

5. **SH1** (shared send/recv): Add check in tc-send! and tc-recv! that
   the target is not a strap-port.
