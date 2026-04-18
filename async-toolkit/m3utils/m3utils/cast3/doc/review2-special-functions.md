# Review 2: Special Functions and Built-Ins — CHP-3 vs FCSP

Reviewer: Agent D
Date: April 17, 2026
Source documents:
- CHP-3 manual: `cast3/doc/cast3-manual.tex` (April 17, 2026 draft)
- FCSP manual: `csp/doc/csp/csp.tex`
- Triage: `cast3/doc/review-triage-findings.md`

---

## Part A: FCSP Built-In Functions — Coverage in CHP-3

### A-1: print — documented, one delta

**FCSP says**: Three overloads: `print(string -x)`, `print(Integer -x)`,
`print(bool -x)`.  For integers: hex with `0x`/`-0x` prefix.  For
booleans: `0x0` for false, `-0x1` for true.

**CHP-3 says** (§12.12, lines 1975–1993): Same three overloads.  Same
hex format for integers.  For booleans: `0x0` for false, **`0x1`** for
true.

**Delta**: CHP-3 prints `0x1` for true; FCSP prints `-0x1` for true.
This follows from CHP-3's `b2i(true) = 1` (vs FCSP's `true = -1`).

**Verdict**: Documented.  The delta is consistent with the `b2i` change
and is noted correctly.  However, the manual should explicitly call out
the FCSP difference in the print section (currently only noted in the
b2i section at line 2361).

**Proposed fix**: Add a note: "FCSP prints `-0x1` for true (since
FCSP true = -1); CHP-3 prints `0x1` (since CHP-3 true = 1)."

---

### A-2: assert — documented, complete

**FCSP says**: Two forms: `assert(bool -x)` and `assert(bool -x,
string -y)`.  True → skip.  False → checked runtime error.  If true,
implementation permitted but not required to skip evaluation of y.

**CHP-3 says** (§12.10, lines 1959–1973): Same two forms.  Same
semantics including the permitted-skip-y rule.

**Verdict**: Complete.  No gap.

---

### A-3: string(x, base) — documented but location scattered

**FCSP says**: `string(Integer -x, -y) : string`.  Converts integer
x to ASCII string in base y (2..36), digits `0..9,a..z`.

**CHP-3 says** (§4.5, lines 588–591): Same definition under the
string type description.

**Verdict**: Documented.  However, `string()` is buried in the type
description chapter rather than the built-in functions section (§13.10).
It does not appear in the built-in functions table at all.

**Proposed fix**: Add `string(-x : int; -base : int) : string` to the
built-in functions table (§13.10) with a cross-reference to §4.5.

---

### A-4: min — documented, signature incomplete

**FCSP says**: `min(Integer -x, -y) : int`.  Returns the less positive
of x and y.

**CHP-3 says** (§13.10, line 2370): `min(-x : int; -y : int) : int` —
"Lesser of x and y."

**Verdict**: Documented.  Signature is correct.  The description is
adequate but terse.  FCSP says "less positive" (works for negative
numbers); CHP-3 says "lesser" (equally clear in context).  No gap.

---

### A-5: max — documented, same note as min

**FCSP says**: `max(Integer -x, -y) : int`.  Returns the more positive
of x and y.

**CHP-3 says** (§13.10, line 2371): `max(-x : int; -y : int) : int` —
"Greater of x and y."

**Verdict**: Documented.  No gap.

---

### A-6: abs — documented

**FCSP says**: `abs(Integer -x) : int`.  Returns x if x >= 0, -x
otherwise.

**CHP-3 says** (§13.10, line 2372): `abs(-x : int) : int` —
"Absolute value."

**Verdict**: Documented.  Terse but unambiguous.  No gap.

---

### A-7: log2 — documented, edge case not addressed

**FCSP says**: `log2(Integer -x) : int`.  Returns the number of binary
digits required to represent any number in 0..abs(x-1).  For positive x:
⌈log₂(x)⌉.  For negative x: ⌈log₂(-x-1)⌉.

**CHP-3 says** (§13.10, line 2373): `log2(-x : int) : int` —
"⌈log₂ x⌉ (bits to represent 0..x-1)."

**Gap**: CHP-3 only defines the positive-x case.  FCSP also defines
negative-x behavior.  Neither manual addresses x = 0 (mathematically
⌈log₂(0)⌉ is undefined; FCSP's "digits to represent 0..abs(-1)" = 0
by convention).

**Proposed fix**: Expand to cover the negative case (or state that
x must be positive).  State that `log2(0) = 0` and `log2(1) = 0`
(zero bits needed to represent the empty range 0..0−1, and one value
needs zero select bits).  Match FCSP exactly for negative arguments,
or exclude them.

---

### A-8: b2i — documented, delta noted

**FCSP says**: `b2i(bool -x) : int(1)`.  Returns 1 if true, 0 if
false.

**CHP-3 says** (§13.9, lines 2348–2362): Same signature. Same
semantics.  Delta explicitly noted: "CHP-3 uses b2i(true) = 1.  FCSP
uses true = -1; this is an intentional difference."

**Verdict**: Complete.  The delta is well documented.

**Note**: FCSP's b2i actually agrees with CHP-3 (`b2i(true) = 1`
in both).  The difference is in the raw boolean-to-integer *coercion*
(FCSP `true = -1` as a raw integer), not in b2i itself.  The manual's
wording slightly conflates these.

**Proposed fix**: Clarify that `b2i(true) = 1` in BOTH CHP-3 and FCSP.
The difference is that FCSP's raw boolean representation is -1 for true
(so `~false = true = -1` in two's complement), while CHP-3 has no raw
boolean-integer coercion at all.

---

### A-9: choose — NOT documented

**FCSP says**: `choose(bool -x; Integer -y, -z) : int`.  Returns y if
x is true, z otherwise.  All three actuals are always evaluated (normal
function-call rules; no short-circuit).

**CHP-3 says**: Not mentioned.  CHP-3 has the bracketed conditional
expression `<? g -> e1 : else -> e2 >` (§13.3) which serves the same
purpose.

**Gap**: `choose` is not documented.  The adapter maps `(cond-expr ...)` →
`(apply (id choose) ...)`, so it is used internally.  But the manual
does not mention it as a user-visible function.

**Proposed fix**: Either (a) document `choose` as a built-in inherited
from FCSP, noting that `<? ... >` is the preferred syntax and that
`choose` always evaluates all arguments (no short-circuit), or (b)
state that CHP-3 replaces FCSP's `choose` with `<? ... >` and that
`choose` is not part of the language.  Option (b) is cleaner since
`<? ... >` can short-circuit (only the taken branch is evaluated).

---

### A-10: random — NOT documented

**FCSP says**: `random(Integer -x) : int(x)`.  Returns a number whose
x least-significant bits are randomly chosen.  `random(0) = 0`.
Negative x is a checked runtime error.

**CHP-3 says**: Not mentioned.

**Gap**: `random` is missing from the manual.  It is likely useful
for testbench/environment blocks but may not be synthesizable.

**Proposed fix**: Document as an FCSP-inherited built-in, noting that
it is available in CHP process bodies and environment blocks but is
not synthesizable.  Or explicitly state it is not part of CHP-3.

---

### A-11: log4 — NOT documented

**FCSP says**: `log4(Integer -x) : int`.  Quaternary digits to
represent 0..abs(x-1).

**CHP-3 says**: Not mentioned.

**Gap**: Minor.  log4 is rarely used.

**Proposed fix**: Either add to the built-in table or note its absence.
Low priority.

---

### A-12: simtime, walltime, time — NOT documented

**FCSP says**: Three timing functions: `simtime() : int` (simulation
time, nondecreasing within a process), `walltime() : int` (real time,
~1 billion/sec), `time() : int` (implementation-defined).

**CHP-3 says**: Not mentioned.

**Gap**: Timing functions are important for simulation and testbench
development.

**Proposed fix**: Document as simulation-only built-ins (not
synthesizable), inherited from FCSP.  Or explicitly state they are
not part of CHP-3.

---

### A-13: wait — NOT documented

**FCSP says**: `wait(Integer -x)`.  Pauses the calling process for
x units of simulation time.

**CHP-3 says**: Not mentioned.

**Gap**: Same as simtime/walltime — simulation-only.

**Proposed fix**: Document or explicitly exclude.  Low priority.

---

### A-14: readHexInts — NOT documented

**FCSP says**: `readHexInts(string -path; Integer -n, +data[]) : int`.
Reads hex integers from a file.

**CHP-3 says**: Not mentioned.

**Gap**: File I/O for testbenches.

**Proposed fix**: Document or explicitly exclude.  Low priority.

---

### A-15: resetNodes — NOT documented

**FCSP says**: Optional procedure called before program execution.

**CHP-3 says**: Not mentioned.  CHP-3 uses environment blocks for
initialization instead.

**Proposed fix**: Note that CHP-3 replaces `resetNodes` with
environment blocks (§11.8).  No need to document resetNodes itself.

---

## Part B: CHP-3 Additions (Not in FCSP)

### B-1: i2b — CHP-3 addition

**FCSP says**: Not present.  FCSP uses implicit bool/int coercion.

**CHP-3 says** (§13.9, line 2354): `i2b(n)` — `int -> bool: nonzero
-> true, 0 -> false`.

**Verdict**: This is a CHP-3 addition, correctly identified as needed
because CHP-3 has no implicit bool/int coercion.

**Gap**: The manual does not give `i2b` a formal signature.  Should be:
`i2b(-n : int) : bool`.

**Proposed fix**: Add formal signature to the table.

---

### B-2: Bracketed conditional `<? ... >` — CHP-3 addition

**FCSP says**: Uses `choose(g, t, e)` which always evaluates all args.

**CHP-3 says** (§13.3, lines 2156–2172): `<? g -> e1 : else -> e2 >`.

**Gap**: The manual does not state whether the non-taken branch is
evaluated.  FCSP's `choose` explicitly always evaluates all args.
The conditional expression should only evaluate the taken branch.

**Proposed fix**: Add: "Only the guard and the taken branch are
evaluated.  The other branch is not evaluated."

---

### B-3: div / mod — CHP-3 addition

**FCSP says**: Only `/` and `%` (truncated).

**CHP-3 says** (§13.2, lines 2126–2154): Full documentation with
comparison table.

**Verdict**: Complete.  Well documented.

---

### B-4: Type operations (first, last, succ, pred, ord, val) — CHP-3 addition

**FCSP says**: Not present.  FCSP has no enumeration types or ordinal
type operations.

**CHP-3 says** (§13.6, lines 2309–2325): Listed in a table with
one-line descriptions.

**Gap**: The table gives names and brief descriptions but no formal
signatures, no parameter/return types, no edge cases:
- `first(T)` — what types are valid for T?  (Ordinal, enum, subrange?)
- `last(T)` — same question.
- `succ(e)` — what happens at the last value?  Runtime error?  Wrap?
- `pred(e)` — what happens at the first value?
- `ord(e)` — what type does e have?  Enum only?  Returns int?
- `val(n, T)` — what if n is out of range?  Runtime error?

**Proposed fix**: Expand each entry with:
1. Formal signature: `first(-T : type) : T` etc.
2. Valid operand types: ordinal types (enumerations, nat subranges,
   int subranges, bool).
3. Edge cases: `succ(last(T))` and `pred(first(T))` are checked
   runtime errors (following M3).
4. Return types: `ord` returns `int`, `val` returns the target type T.

---

### B-5: rep, abstract, decode — CHP-3 addition

**FCSP says**: Not present as named functions.  FCSP has no
representation types.

**CHP-3 says**: Listed in the type operations table (§13.6) and
described briefly in §4.8 (lines 728–743).

**Gap**: The descriptions are minimal:
- `rep(e, T)` — "abstract to representation."  What is e?  An enum
  value?  What is T?  A `represents` type?  What is the return type?
  `bits[W]`?
- `abstract(r)` — "representation to abstract."  What is r?  A
  `represents` value?  What is the return type?  The underlying enum?
- `decode(bits, T)` — "raw bits to abstract."  How does this differ
  from `abstract()`?  Is `decode` for when you have a raw integer
  that happens to match an encoding, while `abstract` is for a value
  already typed as a `represents` type?

**Proposed fix**: Expand with formal signatures and semantics:
```
rep(-e : EnumType; -T : represents EnumType as Enc) : bits[W]
  (* Convert abstract enum value to its encoded bit representation *)

abstract(-r : represents E as Enc) : E
  (* Convert encoded representation back to abstract enum value *)

decode(-bits : bits[W]; -T : represents E as Enc) : E
  (* Interpret raw bits as an encoded enum value; checked runtime error
     if bits do not match any valid encoding *)
```

State what happens when `decode` receives an invalid bit pattern
(not matching any encoding entry).  This is important for hardware:
is it a runtime error or undefined behavior?

---

### B-6: bitsize / bytesize — CHP-3 addition (from M3)

**FCSP says**: Not present as language-level functions (though bitsize
is implicit in fixed-width types).

**CHP-3 says** (§13.6, line 2313–2314): Listed in the type operations
table.

**Gap**: No signatures, no definition of what types are valid arguments,
no edge cases:
- `bitsize(T)` — what is T?  Any fixed-width type?  What about
  non-fixed-width types (runtime error?  elaboration error?)?
- `bytesize(T)` — is it `⌈bitsize(T) / 8⌉` or something else?
  M3's BYTESIZE is not simply bitsize/8.

**Proposed fix**: Add formal definitions:
```
bitsize(-T : type) : nat  (* elaboration-time *)
  (* Number of bits in an object of type T.
     T must be a fixed-width type; elaboration error otherwise. *)

bytesize(-T : type) : nat  (* elaboration-time *)
  (* ⌈bitsize(T) / 8⌉.  T must be a fixed-width type. *)
```

---

## Part C: Pack and Unpack

### C-1: pack — documented, packing order specified

**FCSP says**: `pack(Structure -x) : int`.  Fields packed into
higher-order bits first.  Arrays within structures packed into
lower-order bits first, higher-order bits later.  Multi-dimensional
arrays: earlier indexes change slowest.

**CHP-3 says** (§13.7, lines 2327–2346): `pack(my_record)` —
"type implied from argument."  Packing order: "MSB-first: the first
field in the record declaration occupies the most significant bits
(per FCSP manual §5.2.8)."

**Gap**: CHP-3 documents the field packing order (MSB-first) but does
not address the FCSP array-within-struct rule (arrays packed
lower-order-first, reversed from fields).  This is a subtle but
important detail for hardware interoperability.

**Proposed fix**: Add the array packing rule from FCSP: "Arrays within
records are packed with element 0 in the least significant bits.
Multi-dimensional arrays: earlier indexes change slowest."

---

### C-2: unpack — documented, syntax differs from FCSP

**FCSP says**: `unpack(Structure +x, Integer -y)` — a proper procedure
(statement) that assigns to x.

**CHP-3 says** (§13.7, lines 2335–2346): `unpack(instr, rtype_fields)`
— an expression that returns a record value.  Explicit type parameter.

**Delta**: FCSP's `unpack` is a statement (modifies its first argument
by reference); CHP-3's `unpack` is an expression (returns a value).
The type parameter also differs: FCSP infers type from the output
parameter; CHP-3 takes an explicit type argument.

**Verdict**: This is a deliberate redesign, not a bug.  The expression
form is more natural in CHP-3 since it integrates with assignment:
`rf := unpack(bits, RecordType)`.

**Gap**: The delta from FCSP is not explicitly called out.  The manual
says "Modula-3 VAL pattern" but doesn't note the FCSP difference.

**Proposed fix**: Add a note: "CHP-3's `unpack` is an expression
returning a record value (unlike FCSP's `unpack` which is a statement
modifying its first argument by reference).  The explicit type
parameter avoids ambiguity."

---

## Part D: Reduction Loops

### D-1: Identity elements — documented, complete

**FCSP says**: Empty-range identity elements: 0 for +, 1 for *, -1
for & on int, true for & on bool, 0 for | on int, false for | on
bool, 0 for ^ on int, false for ^ on bool.

**CHP-3 says** (§12.14, lines 2034–2038): Same table.

**Verdict**: Complete.  Matches FCSP exactly.

---

### D-2: Sequential reduce `<; ...>` — CHP-3 addition

**FCSP says**: Not present as a separate construct.

**CHP-3 says** (§12.14, line 2023): `<; i : N : body>` — sequential,
equivalent to `<i : N : body>`.

**Verdict**: Documented.  Minor syntactic sugar.

---

## Part E: Missing Built-In Function Documentation

The following FCSP functions are not documented in CHP-3 and have no
stated status (included, excluded, or replaced):

| Function | FCSP Purpose | CHP-3 Status | Priority |
|----------|-------------|--------------|----------|
| choose | Conditional (all args evaluated) | Replaced by `<? ... >` | Medium |
| random | Random bit generation | Undocumented | Medium |
| log4 | Quaternary digit count | Undocumented | Low |
| simtime | Simulation time | Undocumented | Medium |
| walltime | Wall-clock time | Undocumented | Low |
| time | Implementation time | Undocumented | Low |
| wait | Pause execution | Undocumented | Low |
| readHexInts | File I/O for testbench | Undocumented | Low |
| resetNodes | Pre-execution init | Replaced by env blocks | Low |

---

## Summary

| # | Item | Status |
|---|------|--------|
| A-1 | print | Documented, minor delta note needed |
| A-2 | assert | Complete |
| A-3 | string(x, base) | Documented but not in built-in table |
| A-4 | min | Complete |
| A-5 | max | Complete |
| A-6 | abs | Complete |
| A-7 | log2 | Positive case only; edge cases missing |
| A-8 | b2i | Complete, delta noted (wording could improve) |
| A-9 | choose | Not documented; replaced by `<? ... >` |
| A-10 | random | Not documented |
| A-11 | log4 | Not documented |
| A-12–15 | simtime/walltime/time/wait/readHexInts/resetNodes | Not documented |
| B-1 | i2b | No formal signature |
| B-2 | `<? ... >` | Short-circuit behavior not stated |
| B-3 | div/mod | Complete |
| B-4 | first/last/succ/pred/ord/val | No signatures, no edge cases |
| B-5 | rep/abstract/decode | Minimal descriptions, no signatures |
| B-6 | bitsize/bytesize | No signatures or valid-type rules |
| C-1 | pack | Array packing order not documented |
| C-2 | unpack | FCSP delta not called out |
| D-1 | Reduction identity elements | Complete |
| D-2 | Sequential reduce | Complete |

**High priority**: B-4 (type operations — 6 functions with no
signatures), B-5 (rep/abstract/decode — 3 functions with minimal
docs), A-9 (choose status unclear).

**Medium priority**: A-7 (log2 edge cases), B-2 (conditional
short-circuit), C-1 (array pack order), C-2 (unpack delta),
B-6 (bitsize/bytesize definitions).
