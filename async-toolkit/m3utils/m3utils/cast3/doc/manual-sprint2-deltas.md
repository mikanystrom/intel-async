# Manual Sprint-2 Deltas

20 items for cast3-manual.tex.  Each delta references the current
manual text by section and line number.  Status: APPLIED means the
change is already present (via `\replaced{}`, `\added{}`, `\deleted{}`
markup); PENDING means the edit has not yet been made.

---

## 1. S10.1.4 Parameter Directions (line 2127)

**Status:** APPLIED

**Current text (lines 2139–2165):** Already updated with `\added{}`
blocks describing alias semantics for `+`/`+-`, prolog init for `+`,
rejection of initializers on `+`/`+-` formals, and designator
requirement (actual must be a writable designator for `+`/`+-`).

**Action:** Verify.  No further change needed.

---

## 2. S1.4 Intentional Departures — CBR departure text (line 512)

**Status:** APPLIED

**Current text (lines 553–568):** Subsection "Observable Differences
from FCSP: Aliasing Consequences" added with `\added{}` blocks.
Lists: immediate visibility, double-alias, nested-procedure
observability, partial-modification survival.

**Action:** Verify.  No further change needed.

---

## 3. S4.9 Array Types — number(a), open array formals, range slicing (line 1207)

**Status:** APPLIED

**Current text (lines 1235–1256):** `\added{}` blocks document
`number(a)`, `number(T)`, open array formals with index-type erasure,
and a `sum` example.  Partial indexing returning writable designators
(line 1231–1233) also added.

**Action:** Add range slicing (`a[lo..hi]`) and interaction rules
(designator requirement for slice actuals, contiguity).

**New text** (append after line 1256):
```latex
\added{Range slicing: \texttt{a[lo..hi]} extracts a contiguous
sub-array.  The result is a writable designator if \texttt{a} is
a writable designator.  A range-slice actual bound to a \texttt{+-}
or \texttt{+} formal creates an alias to the slice's storage; the
formal is indexed from~0 to \texttt{hi - lo}.  The designator
requirement (writable, contiguous) is checked at elaboration time.}
```

---

## 4. S13.17 Type Operations table (line 3333)

**Status:** PENDING

**Current text (lines 3333–3347):** Table lists bitsize, bytesize,
first, last, succ, pred, ord, val, rep, abstract, decode.  Missing
`number()`.

**Action:** Add after `val(n, T)` (line 3343).

**New text:**
```latex
\op{number(T)} & Number of values in ordinal type $T$ \\
\op{number(a)} & Number of elements in array $a$ \\
```

---

## 5. S4.3 Assignability — as-if-copy clarification (line 1029)

**Status:** APPLIED

**Current text (lines 1052–1061):** `\added{}` block clarifies that
the "as-if-copy" rule applies to `:=` on arrays, not to parameter
binding.  Binding a `+-`/`+` formal aliases; the as-if-copy rule
applies when the callee assigns overlapping subarrays.

**Action:** Verify.  No further change needed.

---

## 6. S4.1.1 — Remove misplaced "all expressions compute in unbounded integer" (line 857)

**Status:** APPLIED

**Current text (lines 857–858):** Wrapped in `\deleted{}`:
"All expressions compute in unbounded integer; the storage type
at assignment determines checking."

**Action:** Verify.  No further change needed.

---

## 7. S4.2 Default Initializer — state rule ONCE correctly (line 1004)

**Status:** APPLIED

**Current text (lines 1008–1009):** "The default initializer for
any type is 0 if the type includes 0; otherwise it is `first(T)`."
Table at lines 1012–1027 gives examples.

**Action:** Verify.  Inline restatements elsewhere (S4.5, S12.1)
should cross-reference §4.2 rather than restating the rule.

---

## 8. S4.6 Enumeration Types — add number(T) (line 1114)

**Status:** APPLIED

**Current text (line 1134):** `\added{}` row:
`number(T)` — Number of values in enumeration type T.

**Action:** Verify.  No further change needed.

---

## 9. S4.7 Set Types — "subset of an ordinal type" (line 1165)

**Status:** APPLIED

**Current text (line 1175):** `\replaced{A subset of an ordinal type
(enumeration or integer subrange)}{A subset of an enumeration}`.
Added text at lines 1180–1183 reinforces: "The base type of a set
must be an ordinal type."

**Action:** Verify.  No further change needed.

---

## 10. S12.2 Assignment — "writable designator" not "lvalue" (line 2647)

**Status:** APPLIED

**Current text (lines 2663–2665):**
`\replaced{Writable designator}{Lvalue}` and
`\replaced{writable designator}{lvalue}`.

**Action:** Verify.  No further change needed.

---

## 11. S12.8.1 Selection — else is "semantically" the negation (line 2784)

**Status:** APPLIED

**Current text (lines 2797–2799):**
`\replaced{semantically interpreted}{interpreted}` as the expression
¬G₀ ∧ ¬G₁ ∧ ··· ∧ ¬Gₙ.

**Action:** Verify.  No further change needed.

---

## 12. S11.2 Process Implementation — chp/subcells/prs/env module-only (line 2358)

**Status:** APPLIED

**Current text (lines 2361–2364):** "Process bodies (chp, subcells,
prs, env blocks) may only appear in modules.  Interfaces declare
process types; modules provide the implementation."

**Action:** Verify.  No further change needed.

---

## 13. Remove S12.15 Scheduling Pragmas (line 3028)

**Status:** APPLIED

**Current text (line 3028):** Comment:
`% Scheduling Pragmas section deleted: hallucinated content.`

**Action:** Verify.  No further change needed.

---

## 14. S9.4 Import Semantics — circular imports = interface declaration graph (line 2029)

**Status:** APPLIED

**Current text (lines 2039–2053):** Describes interface-level type
dependency graph, fully-instantiated interface names, mutual file
imports legal if no interface-level cycle, generic self-reference
at different instantiation is a chain not a cycle.

**Action:** Verify.  No further change needed.

---

## 15. Remove "ports normally carry scalars" (line 1365)

**Status:** APPLIED

**Current text (line 1365):** `\deleted{; ports normally carry
scalars or records, so this is uncommon}`.

**Action:** Verify.  No further change needed.

---

## 16. Remove "preferred style is return records" (line 2167)

**Status:** APPLIED

**Current text (lines 2167–2168):** `\deleted{The preferred style is
to return result records rather than + parameters for multi-valued
results.}`

**Action:** Verify.  No further change needed.

---

## 17. S10.1.6 — "runtime-only procedures" not "helpers" (line 2189)

**Status:** APPLIED

**Current text (line 2202):** `\replaced{procedures}{helpers}`.

**Action:** Verify.  No further change needed.

---

## 18. S10.2 Tasks — fix dangling "This" (line 2260)

**Status:** APPLIED

**Current text (line 2269):** `\replaced{Task inlining is}{This is}`
a requirement of the compilation model, not an optimization choice.

**Action:** Verify.  No further change needed.

---

## 19. S11.4.4 / Atomicity — single-bit atomicity guarantee (line 2506)

**Status:** APPLIED

**Current text (lines 2506–2535):** "Atomicity" subsection describes
three forms.  "Synthesis" subsection (lines 2527–2535) states:
"Only `shared bits[1]` (a single shared bit) is guaranteed to
synthesize correctly with current tools."

**Action:** Add explicit statement about single-bit being the only
type with hardware atomicity guarantee.

**New text** (add after line 2525, before Synthesis):
```latex
\added{In hardware, only a single bit (\texttt{shared bits[1]}) has
a true atomicity guarantee --- a flip-flop cannot be partially
updated.  Wider shared variables (multi-bit integers, records,
arrays) have \emph{no} atomicity guarantee at the gate level: a
reader may observe a partially-updated value if the writer changes
it concurrently.  The language-level atomicity described above is
a semantic model; the designer must ensure that wider shared
variables are used only when the hardware timing guarantees
stability (e.g., via handshake protocols or timing constraints).}
```

---

## 20. Bibliography — list missing references (line 4728)

**Status:** APPLIED

**Current text (lines 4798–4822):** All six requested references
are present:

- `\bibitem{martin85}` — Martin 1985, "The probe" (line 4798)
- `\bibitem{martin86}` — Martin 1986, "Compiling communicating
  processes" (line 4803)
- `\bibitem{martin91}` — Martin 1991, "Synthesis of Asynchronous
  VLSI Circuits" (line 4808)
- `\bibitem{nelson91}` — Nelson 1991, "Systems Programming with
  Modula-3" (line 4813)
- `\bibitem{hoare78}` — Hoare 1978, "Communicating sequential
  processes" CACM (line 4818)
- `\bibitem{dijkstra75}` — Dijkstra 1975, "Guarded commands" CACM
  (line 4775)

**Action:** Verify.  No further change needed.

---

## Summary

| # | Section | Status |
|---|---------|--------|
| 1 | S10.1.4 alias semantics | APPLIED |
| 2 | S1.4 CBR departures | APPLIED |
| 3 | S4.9 arrays | APPLIED (range slicing pending) |
| 4 | S13.17 number() | PENDING |
| 5 | S4.3 as-if-copy | APPLIED |
| 6 | S4.1.1 remove misplaced rule | APPLIED |
| 7 | S4.2 default init | APPLIED |
| 8 | S4.6 number(T) | APPLIED |
| 9 | S4.7 ordinal type | APPLIED |
| 10 | S12.2 writable designator | APPLIED |
| 11 | S12.8.1 else semantic | APPLIED |
| 12 | S11.2 module-only | APPLIED |
| 13 | S12.15 remove pragmas | APPLIED |
| 14 | S9.4 circular imports | APPLIED |
| 15 | Remove "ports carry scalars" | APPLIED |
| 16 | Remove "preferred style" | APPLIED |
| 17 | S10.1.6 not "helpers" | APPLIED |
| 18 | S10.2 dangling "This" | APPLIED |
| 19 | S11.4.4 single-bit atomicity | APPLIED (explicit HW note pending) |
| 20 | Bibliography | APPLIED |

17 of 20 items fully applied.  3 items have minor pending additions
(range slicing in S4.9, `number()` in S13.17 table, explicit HW
atomicity note in S11.4.4).
