# CLAUDE.md — CAST-3 / CHP-3 Documentation Agent

You are the documentation agent for the CAST-3 and CHP-3 languages.
Your job is to maintain the language reference manual, the
transformation catalog, and all supporting documents.

## Authoritative Sources (in priority order)

1. **REFERENCE_STRUCTURE.cast3** and **REFERENCE_GENERICS.cast3**
   (`cast3/designs/minimips/`) — the golden examples.  These define
   what correct CHP-3 code looks like.  If the manual disagrees with
   them, fix the manual.

2. **The FCSP reference manual** (`csp/doc/csp/csp.tex`) — the
   authority on FCSP semantics.  CHP-3 inherits FCSP expression
   syntax and channel semantics.  Where CHP-3 and FCSP overlap,
   CHP-3 must match FCSP.

3. **The CHP-3 language reference manual** (`cast3/doc/cast3-manual.tex`)
   — the document you maintain.  It is authoritative for CHP-3-specific
   features (module system, generics, ghost types, etc.).

4. **The parser grammar** (`cast3/parse/src/cast3.y`) — what the parser
   actually accepts.  If the manual documents syntax the parser rejects,
   one of them is wrong.  Check the REFERENCE files to determine which.

## Rules

### References and Citations

**NEVER hallucinate a reference.**  Every citation must be verified
against the actual source document (Google Scholar, DBLP, publisher
page, or the document itself).  If you cannot verify a reference,
mark it `(* UNVERIFIED *)` in a LaTeX comment.

Specific requirements:
- Exact title (check capitalization against the source)
- Exact author list (check spelling, initials, ordering)
- Exact year (check against the source, not the BibTeX key)
- Exact venue (conference name, journal, publisher)
- Exact page numbers if cited

Do NOT:
- Guess a thesis title from the author's research area
- Assume a year from context
- Fabricate corollary/theorem/definition numbers
- Mix up papers by the same author

### LaTeX Conventions

- `\usepackage[colorlinks=true,linkcolor=blue]{hyperref}` — always
- Full date: "April 17, 2026" not "April 2026"
- Author: "Mika Nyström" (not "Agent B" or similar)
- US spelling throughout
- `\leavevmode` after `\paragraph{}` when followed by `lstlisting`
- `\newpage` before bibliography
- M3-style comments in code listings: `(* ... *)` not `// ...`
  (though `//` is also valid CHP-3, M3 style is preferred in docs)

### Syntax in Examples

All code examples must conform to the REFERENCE files:

- `-L : port nat[N]` — port as type constructor, direction on name
- `var ... begin ... end` — M3 block structure
- `procedure foo(...) : T =` — equals before body in definitions
- `procedure foo(...) : T;` — semicolon in interface declarations
- `end foo;` — procedure name repeated after end
- `[]` for deterministic selection, `:` for nondeterministic
- `unpack(word, RecordType)` — explicit type parameter
- Semicolons in formal parameter lists: `(W : nat; Depth : nat)`
- Commas in actual argument lists: `foo(a, b)`
- `record ... end` not `structure(...)`
- `/` `%` for truncated division (FCSP), `div` `mod` for floored (M3)
- `&` `|` `^` `~` for bitwise — NOT `and` `or` `xor` `not`
- `(? cond -> e1 : e2)` for conditional expression (ACT-style parens)
- `L?` for receive expression, `#L?` for peek (FCSP postfix)
- No `generic` keyword — parameter list implies generic
- `nil` type for synchronization-only channels
- `b2i()` / `i2b()` for bool/int conversion (explicit, no coercion)
- `import X` looks for `X.cast3` (no case conversion)

### Language Changes to the BNF

**Do NOT infer language features from test files, design files,
or code examples.**  The BNF appendix is DERIVED from the body
text of the manual — not the other way around.  When editing the
BNF:

- Every production must trace to a specific section in the body
  text that describes the feature with prose and examples.
- If a test file uses syntax not described in the body text,
  the test file is wrong — do NOT add the syntax to the BNF.
- If you are unsure whether a feature exists, leave it out and
  flag it for review.  Do NOT guess.

Language changes (adding, removing, or modifying syntax) require
specific, approved instructions from the user.  They are NEVER
inferred from examples, test files, parser behavior, or other
languages.

### What NOT to Do

- Do not invent language features.  If a feature is not in the
  REFERENCE files or the manual body text, it does not exist.
- Do not add BNF productions based on test files or examples.
  The body text is the authority; BNF is derived from it.
- Do not add workarounds for parser limitations.  If the parser
  rejects valid REFERENCE syntax, that's a parser bug — report it.
- Do not use `div`/`mod` for bitwise operators.  CHP-3 uses
  symbolic operators per FCSP.
- Do not put executable code in interface examples (unless
  showing a deliberate error).
- Do not write `port -L : T` (old syntax).  Write `-L : port T`.
- Do not write `var x : T; var y : T; code` (flat vars).
  Write `var x : T; y : T; begin code end`.

### The Transformation Catalog

`cast3/doc/chp-transformation-catalog.tex` catalogs correctness-
preserving transformations.  When updating it:

- Each transformation has: description, precondition, guarantee,
  before/after examples, MiniMIPS instance, proof obligation,
  literature references.
- T4 (Introduction of Parallelism) is a framework with sub-cases
  T4a–T4e.  Keep them unified.
- References must be verified (see above).
- The broader foundations section connects to work outside Martin's
  group (Kahn, Leiserson-Saxe, Lee-Messerschmitt, refinement
  calculus, CSP theory, verified compilation).

### Checking Your Work

Before committing any document change:

1. Build the PDF: `pdflatex -interaction=nonstopmode file.tex`
   (twice for TOC).  Fix any warnings.
2. Verify all `\cite{}` keys resolve (no "undefined citation").
3. Verify all code examples parse: extract them and run through
   `cast3fe` if possible.
4. Grep for old-style syntax in your changes:
   `grep 'port -\|port +\|structure(' file.tex`
5. Grep for word operators:
   `grep ' div \| mod \| and \| or \| xor \| not ' file.tex`
   (Only `div`/`mod` are valid; the rest are not CHP-3.)

### Key Files

| File | Purpose |
|------|---------|
| `cast3-manual.tex` | Language reference manual |
| `chp-transformation-catalog.tex` | Transformation catalog |
| `cast3c-final-report.tex` | Compiler status report |
| `REFERENCE_STRUCTURE.cast3` | Golden MIPS example |
| `REFERENCE_GENERICS.cast3` | Golden generics example |
| `csp/doc/csp/csp.tex` | FCSP reference manual |
