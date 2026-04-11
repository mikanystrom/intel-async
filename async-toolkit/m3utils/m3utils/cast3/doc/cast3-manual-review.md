# CAST-3 Reference Manual Review

**Reviewer**: Agent A
**Date**: 2026-04-11
**Document**: `cast3/doc/cast3-manual.tex` (1685 lines, 21 chapters)
**Scope**: Consistency, language, formatting

---

## Executive Summary

1. **Reserved-word list is stale.**  Six parser keywords (`abstraction`,
   `by`, `bitsize`, `bytesize`, `new`, `override`) are missing from
   both the reserved-word table (Ch. 2 §6) and the alphabetical listing
   (Ch. 14).

2. **Post-increment/decrement (`++`/`--`) and short-circuit
   (`&&`/`||`) operators exist in the parser but are absent from the
   manual.**  Neither the operator table (Ch. 2 §7), the precedence
   table (Ch. 11 §1), the expression grammar (Ch. 15 §10), nor the CHP
   statements chapter mentions them.

3. **`else` guard undocumented.**  The selection syntax (Ch. 10 §§8–9)
   does not show the `else ->` form, which the parser accepts and the
   elaborator expects.

4. **`FIRST(a)`/`LAST(a)` capitalization inconsistency.**  Ch. 3 §8
   uses M3-style `FIRST(a)`, `LAST(a)` (all-caps), but Ch. 11 §5 uses
   lowercase `first(T)`, `last(T)`.  The parser recognizes only
   lowercase.

5. **The `abstraction` declaration (Phase 1–2 parser/elaborator
   feature) is not documented.**  No chapter covers the
   `abstraction ... by ... end` syntax or its semantics.

---

## Consistency Issues

### C1. Reserved-word list incomplete

**Location**: Ch. 2 §6 (line 248) and Ch. 14 (line 1392).

**Problem**: Six keywords recognized by the parser are missing:
`abstraction`, `by`, `bitsize`, `bytesize`, `new`, `override`.  The
two lists (§6 and Ch. 14) are identical copies, so the omission is
consistent between them, but both are wrong.

**Fix**: Add all six to both lists.  If any are intentionally
unreserved (e.g., `new` is a contextual keyword), note that
explicitly.

### C2. Operators `++`, `--`, `&&`, `||` missing from manual

**Location**: Ch. 2 §7 (operator table, line 289), Ch. 11 §1
(precedence table, line 1120), Ch. 15 §10 (expression grammar,
line 1602).

**Problem**: The parser accepts `++` (post-increment), `--`
(post-decrement), `&&` (short-circuit AND), and `||` (short-circuit
OR).  None appear in the manual.  The precedence table omits `&&`
and `||` entirely, leaving the reader unable to write short-circuit
expressions.

**Fix**: Add `++` and `--` to the postfix operator section (Ch. 11
§4) and the CHP statement grammar.  Add `&&` and `||` to the
operator table, the precedence table (between `|` and `&`), and the
expression grammar.

### C3. `else` guard not documented

**Location**: Ch. 10 §§8–9 (selection, lines 1024–1042).

**Problem**: The parser accepts `else ->` as a guard form (always
true, fires only when no other guard is true).  The manual shows
only `expr -> body` as the guard form.  The grammar in Ch. 15 §9
(line 1593) defines only `<guard> ::= <expr> '->' <chp_stmt_seq>`.

**Fix**: Add `else ->` as a guard alternative in both the prose and
the grammar.

### C4. `FIRST`/`LAST` capitalization inconsistency

**Location**: Ch. 3 §8 (line 481) vs. Ch. 11 §5 (line 1183).

**Problem**: Open-array section says `FIRST(a)` and `LAST(a)` (M3
all-caps).  Type-operations table says `first(T)` and `last(T)`
(lowercase).  The parser recognizes only lowercase.

**Fix**: Use lowercase throughout.  The M3 convention does not
apply; CAST-3 keywords are lowercase by design.

### C5. `IN` keyword inconsistency

**Location**: Ch. 3 §7 (line 468).

**Problem**: The set-operations description says `IN` (uppercase)
for membership test.  But `IN` is not a reserved word.  The actual
syntax for set membership is not defined.  The parser has no `IN`
token.

**Fix**: Either add `in` as a reserved keyword and implement it, or
describe the bitmask-based membership test that the interpreter
actually uses (`set-member` S-expression tag).

### C6. No mention of `begin`..`end` blocks in CHP

**Location**: Ch. 10 (CHP Statements).

**Problem**: The parser accepts `begin ... end` as a CHP block form
(production `chp_block` in `cast3.y`, line 294).  The manual does
not mention this.  The grammar in Ch. 15 §9 lists `'(' chp_stmt_seq
')'` but not `'begin' chp_body 'end'`.

**Fix**: Add `begin`..`end` as an alternative block form in the CHP
statement grammar.

### C7. `abstraction` declaration undocumented

**Location**: No chapter covers it.

**Problem**: The parser supports `abstraction Concrete -> Abstract
by ... end;` with qualified type names, assume/guarantee clauses,
and alpha/gamma procedures.  The elaborator processes these into
`(representation ...)` entries.  None of this appears in the manual.

**Fix**: Add a chapter (or section in Ch. 7 "Modules") covering
the abstraction declaration syntax and semantics.

### C8. `branded` contradiction

**Location**: Ch. 1 §3, item 4 (line 139).

**Problem**: The rework decision says "No branding.  The `branded`
keyword is dropped."  But the parser still accepts `branded` via the
`type-branded` production, and the elaborator's
`build-interface-record` handles `type-branded`.  The sexp-schema
documents `(branded-type ...)`.

**Fix**: Either remove `branded` from the parser/elaborator or
remove the claim that it is dropped.  The current state is that the
feature exists but the manual says it does not.

### C9. `div`/`mod` vs. `/`/`%`

**Location**: Ch. 1 §3, item 9 (line 160) and Ch. 11 §2 (line
1148).

**Problem**: The manual says `/` and `%` replace `div` and `mod`.
This is correct for the parser — `div` and `mod` are not reserved
words.  But the parser S-expression output uses `(div ...)` and
`(mod ...)` as tag names for the `/` and `%` operators.  The
elaborator also uses these tags.  This is fine internally, but
the manual's wording "Note: `/` and `%` replace the old `div` and
`mod` keywords" might confuse someone reading the S-expressions.

**Fix**: Clarify that `/` and `%` are the source-level operators;
the S-expression tags `div` and `mod` are internal.

### C10. Braces in process body: claim says "braces only for chp/subcells/prs/env"

**Location**: Ch. 1 §3, item 10 (line 164).

**Problem**: The claim is correct for CAST-3 syntax but the manual
does not show the full picture: `chp { }`, `subcells { }`, `prs {
}`, and `env { }` each use braces, while procedure/task bodies use
`begin`..`end`.  This is stated only in the rework summary, not in
the relevant chapters.

**Fix**: Reiterate the brace convention in Ch. 8 (Process Bodies)
and Ch. 6 (Procedures and Tasks) where the syntax is shown.

---

## Language Issues

### L1. "It is important to note that" throat-clearing

No instances found.  The prose is direct throughout.

### L2. Passive voice

**Location**: Scattered.

Lines 93–96: "Communicating Hardware Processes 3 (CHP-3) is the
behavioral sub-language that describes..."  Active voice would be:
"CHP-3 describes..."

Line 112: "This manual is the authoritative language definition."
Fine — declarative.

Line 520: "An interface declares the public contract of a design
component."  Fine.

**Assessment**: Passive voice is rare.  No systematic fix needed.

### L3. Empty intensifiers

No instances of "very", "quite", "really", "simply", or "just"
found.  Clean.

### L4. Parallel structure in lists

**Location**: Ch. 1 §3 rework list (lines 119–205).

Items 1–4 start with noun phrases ("Four storage types", "No
generic keyword", "Procedures and tasks replace functions", "No
branding").  Items 5–18 start with noun phrases or imperative
phrases ("Dot everywhere", "TYPE declared once").  Structure is
consistent within the list.

### L5. One sentence with two ideas

**Location**: Line 107.

"CHP-3 descends from Hoare's CSP as adapted by Alain Martin for
VLSI computation, via the Fulcrum/Caltech CSP compiler (cspc)."

This packs too much into one sentence.  The relationship is:
Hoare → Martin → Fulcrum.  Suggest splitting.

### L6. Undefined abbreviation "FCSP"

**Location**: Line 172.

"Copy FCSP exactly."  FCSP (Fulcrum CSP) is never defined in the
manual.  A reader unfamiliar with the project history will not know
what this means.

**Fix**: Define FCSP on first use, or replace with "copy the
Fulcrum CSP convention exactly."

---

## Formatting Issues

### F1. Double backslash in \\keyword (line 870)

**Location**: Line 870.

```latex
at most one \\keyword{chp}, one \\keyword{subcells}
```

The double backslash `\\keyword` produces a line break followed by
the literal text `keyword{chp}` instead of the intended bold
monospace.  Should be `\keyword{chp}`.

### F2. `snake_case` raw underscore in body text (line 241)

**Location**: Line 241.

```latex
\item Type names: PascalCase or snake\_case
```

The `\_` is correct LaTeX escaping.  But lines 242–243 use the same
convention.  Consistent — no fix needed.

### F3. Grammar uses mix of `syntax` package and `lstlisting`

**Location**: Chapters 2–10 use `lstlisting` for syntax snippets.
Chapter 15 (Grammar) uses the `syntax` package's `grammar`
environment.  This is intentional — the grammar chapter is formal
BNF — but the two styles look different.

**Assessment**: Acceptable.  No fix needed.

### F4. Operator table uses vertical alignment (Ch. 2 §7)

**Location**: Lines 289–311.

The operator table uses `tabular` with `\toprule`/`\midrule`/
`\bottomrule` (booktabs).  Consistent with project conventions.

### F5. No figure numbers or cross-references

The manual contains no figures and no `\ref` or `\pageref` commands
(except `\label` declarations for chapter cross-references).  No
"see Section X" claims to verify.

### F6. Widows/orphans

Cannot verify without building and inspecting the PDF.  LaTeX's
default widow/orphan penalties should be adequate for a draft.

### F7. No index

A 21-chapter reference manual would benefit from an index.  This is
a nice-to-have, not a blocker.

---

## Minor Nits

1. **Line 64**: Title says "REWORK EDITION".  This should be updated
   to reflect the current state (e.g., "DRAFT" or version number).

2. **Line 66**: Date says "April 2026".  Should match the actual
   revision date.

3. **Line 468**: `\keyword{IN}` — should be `\keyword{in}` for
   consistency (all CAST-3 keywords are lowercase).

4. **Line 370**: "Unqualified `bits` (without brackets) is an
   error" — true but worth noting that unqualified `nat` and `int`
   (without brackets) ARE legal (meaning unbounded).  The asymmetry
   deserves a sentence.

5. **Line 807**: "Void procedures omit the return type annotation."
   The grammar (line 1504) requires `: type_expr` — is a void
   procedure actually supported by the parser?  If so, how?  If
   not, this sentence is incorrect.

6. **Lines 1590–1591**: The grammar for selection shows `:` and
   `[]` as guard separators.  The `#[` (simple-if) form from the
   parser is missing from the grammar.

7. **Line 1296**: "Narrower range is subtype of wider range."  The
   table on lines 1319–1320 uses mathematical notation ($c \le a$
   and $b \le d$).  The prose could say "A is a subtype of B when
   A's range is contained in B's range" for clarity.

---

## Good Points

1. **The four-type system is clearly explained.**  The distinction
   between checked (nat/int) and truncating (bits/sbits) types is
   presented with a crisp example (lines 396–401) that makes the
   difference immediately concrete.

2. **The rework summary (Ch. 1 §3) is a model of concise
   decision-recording.**  Each numbered item gives the decision, the
   syntax, and (implicitly) the rationale.  A reader can scan the
   list and understand the language's design in two minutes.

3. **The grammar chapter (Ch. 15) is thorough.**  It covers every
   production in the parser and is rendered in proper BNF with the
   `syntax` package.

4. **Consistent use of custom commands** (`\keyword`, `\op`,
   `\nonterminal`) enforces typographic uniformity throughout.

5. **booktabs tables throughout** — no vertical rules, clean
   horizontal separation.

6. **The env-block direction-flip rule (Ch. 8 §4, line 937)** is
   stated clearly and concisely: "an input port of the process
   becomes an output in the environment."  This is a subtle point
   that many manuals get wrong.

7. **The static/dynamic boundary (Ch. 13)** is explained in three
   crisp sentences.  Hard to do better.
