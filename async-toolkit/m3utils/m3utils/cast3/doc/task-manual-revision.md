# Task: CAST-3/CHP-3 Manual Revision

April 26, 2026

## Prerequisites

Before doing anything else:

1. Read `/Users/mika/ReviewFront.pdf` — this is a printed copy
   of the manual with handwritten annotations by the author
   (Mika Nyström), dated 4/26/26.

2. Read the transcription of those annotations below (§Appendix A).
   The transcription was reviewed by the author for accuracy.

3. Read Agent B's automated review: `cast3/doc/manual-review-findings.md`
   (38 findings, 6 critical). Do NOT implement B's suggestions
   except as explicitly vetted below (§Vetted findings). Many
   of B's findings are incorrect (F26, F27 claim grammar gaps
   that don't exist). Only the items listed in the vetted section
   have been reviewed by the author.

The manual source is `cast3/doc/cast3-manual.tex`.

## Scope

This task covers THREE things:

### Part 1: Apply the author's handwritten annotations

Every item in Appendix A is a directive from the author. Apply
them to `cast3-manual.tex`. The annotations are authoritative —
they come from the language designer reviewing his own manual.

### Part 2: Citations and cross-references audit

The manual is very light on citations and cross-references.

- Martin's CHP is the foundation of this language and is barely
  cited. Add proper citations to Martin's CHP papers.
- Many sections say "following FCSP [1]" or "per M3 [2]" without
  specifying which section. Make these precise: "FCSP [1] §2",
  "SRC-RR-52 [2] §4".
- Add internal cross-references: "see the type rules" should be
  "see §4.3".
- Identify missing bibliography entries. Key works that should
  be cited:
  - Alain J. Martin, "Programming in VLSI: From Communicating
    Processes to Delay-Insensitive Circuits", Caltech CS-TR
  - Martin, Nyström, et al., async MIPS papers
  - Hoare, "Communicating Sequential Processes", 1985
  - Dijkstra, guarded commands (EWD472 or "A Discipline of
    Programming")
  - Cardelli et al. (referenced p.36 for type system)
  - SRC-RR-52 (Modula-3 report) — verify all M3 references
  - ACT (referenced p.44 for counted loop syntax)
- VERIFY every citation against actual published works. Do NOT
  hallucinate titles, years, or authors. If unsure, say so.

### Part 3: Formatting

- Chapters should start on right (odd) pages. Use
  `\cleardoublepage` before each `\chapter`, or switch to
  `openright` document class option.

## Vetted findings from Agent B's review (manual-review-findings.md)

The following findings were reviewed by the author. Only vetted
items are listed here. The original report has 38 findings; many
are incorrect (F26, F27 claim grammar gaps that don't exist) or
are already covered by the author's annotations above.

**F1. extends/replace**: Manual says "No module extends/replace"
but the grammar and parser implement it. DECISION: REMOVE the
feature from the grammar and parser. The manual is correct.

**F3. Division-by-zero**: §13 says "division by zero is a checked
runtime error" without qualifying which operator. Fix: §13 must
say `/` and `%` return 0 on div-by-zero (FCSP), while `div` and
`mod` are checked runtime errors. §1.3 already says this correctly.

**F6. bits[W]/nat[W] subtypes**: §3.2 says "mutual subtypes",
§4 says one direction. DECISION: they are bidirectional. Both
`bits[W] <: nat[W]` and `nat[W] <: bits[W]`. The difference is
overflow behavior at the TARGET (nat checks, bits truncates).
Fix both sections to say the same thing.

**F22. PRS syntax**: PRS blocks are intentionally opaque in the
CHP-3 manual. The PRS sub-language will be documented separately
when synthesis is ready. Note this explicitly: "PRS syntax is
defined by the PRS sub-language specification (forthcoming)."

**F25. Repetition grammar**: COVERED in annotations above
(§19.12). The grammar is wrong and must be fixed.

**F26. #[ not in grammar**: INCORRECT finding. `#[` IS in the
grammar at lines 3582-3583. No action needed.

**F27. (? not in grammar**: INCORRECT finding. `(?` IS in the
grammar at line 3733. No action needed.

**F30. Receive expression hoisting**: Real gap. The manual should
specify evaluation order for `R!(A? + B?)` — both receives are
hoisted, evaluated left to right, before the expression.

**F37. Receive/peek grammar vs manual**: Check whether the grammar
has both functional (`RECV(lvalue)`) and postfix (`L?`) forms.
The manual's postfix form is authoritative (FCSP heritage).

**F38. Process type methods**: Undocumented parser feature
(proc_method, task_method, method_override). DECISION: REMOVE
from parser and grammar.

**F2. `branded`**: REMOVE entirely — keyword, grammar production,
everything.

**F4. Based literal format**: Follow M3 conventions. Document
the production rule explicitly.

**F5. String escape examples**: Minor. Add examples. Low priority.

**F7. Open array bounds**: Follow M3 (SRC-RR-52 §2.2.3). May
need research into exactly how M3 handles open array bounds
and adapt for CHP-3 context.

**F8. Default initializer for subranges**: Already covered
(first(T) not 0).

**F9. Set type elements**: Follow M3 exactly. Types must be
bound at elaboration time. Can use enum or integer subranges
as the base type. Sets are NOT runtime-computed — they are
static subsets of an ordinal type. Do not forget this.

**F10. Fixed-width rationale**: Minor. Add a sentence explaining
that synthesis targets physical wires with fixed widths.

**F11. Port compatibility**: Already covered (covariance/
contravariance annotation).

**F12. Opaque type bound restriction**: Probably don't need
non-process opaque bounds. Remove the restriction text and
just say opaque types are process types.

**F13. Partial revelation multiple port mappings**: Yes, multiple
mappings should be supported: `(R => ReadPort, W => WritePort)`.
Document the syntax.

**F14. Interface variables**: At least call-by-value semantics
for importers. May be an implementation restriction (could be
read-only in practice). Document whichever we decide.

**F15. Module "reachable"**: Minor. Define the term.

**F16. Derived interface extension vs override**: Extend only.
Derived interfaces may add declarations but not override parent
declarations.

**F17. Semantic substitution**: Unknown — this was a question
from the author too. Investigate what this means in context
(compare with M3's textual substitution for generics) and
either explain clearly or remove the claim.

**F18. Search path and packages**: Document. This is the CM3
package model — explain it or cross-reference the build system
doc.

**F19. Circular import granularity**: As fine-grained as possible.
May be an implementation restriction (currently file-level).
Document current behavior and note the aspiration.

**F20. Procedure purity**: "Pure" means no channel activity
(no send, receive, probe). Procedures cannot access ports.
That's the definition — document it clearly. Procedures CAN
read variables from enclosing scope.

**F21. Task mutual recursion**: NEW RESTRICTION: procedures
should be forbidden from calling tasks. This cleanly separates
the two worlds — procedures are pure computation, tasks have
channel access. If a procedure calls a task, it gains indirect
channel access, violating purity. Document this restriction.

**F23. Shared variable proof obligation**: Already covered
(use FCSP semantics).

**F24. Environment block rationale**: Already covered in
annotations.

**F31. Peek stability guarantee**: NO. The value is NOT
guaranteed stable between peek and receive. Another process
can send between the two operations. Document this — peek
is a snapshot, not a lock.

**F32. Nondeterministic `_` in expressions**: `1 + _` must
be ILLEGAL. The only sensible type for `_` is a finite type
(so a value can be chosen), but in an arithmetic expression
the operand type would be unbounded int. `_` is legal only
as a standalone send value (`R!_`), standalone assignment
target (`x := _` where x has a finite type), or receive
discard (`L?_`). Not in subexpressions.

**F33. Elaboration-time conditional else**: When the guard is
false, it is a checked runtime error (the process is not
instantiated but someone tried to use it). NOT a silent skip.

**F34. Contract semantics**: May be nothing more than
syntactically checked annotations for a Lean prover. They
have no operational runtime effect. The elaborator parses
them, the extractor emits them as Lean Props, and the prover
checks them. Document it that way — these are specification
annotations, not executable checks.

**F35. Ghost type operation signatures**: Propose complete
signatures (parameter types, return types, error conditions)
for all ghost operations. Follow M3 naming conventions.

**F36. Option type operations in grammar**: Fix the grammar
to include `unwrap(expr)`, `is_some(expr)`, `is_none(expr)`.

## Change Tracking

All edits must be visible for author review. Use the LaTeX
`changes` package:

```latex
\usepackage{changes}
```

- `\added{new text}` — new text in blue
- `\deleted{old text}` — removed text in red with strikethrough
- `\replaced{new text}{old text}` — substitution (new in blue,
  old in red strikethrough)

The author will review the marked-up PDF and approve before
the final version. To produce the clean version later:
`\usepackage[final]{changes}` strips all markup.

Do NOT make silent edits. Every change must use these macros.

## Do NOT

- Do not change the language semantics. The annotations clarify
  and correct the DOCUMENTATION, not the language.
- Do not add features. If an annotation says "should X be legal?",
  document the decision (yes or no) but do not add X to the
  grammar unless the annotation clearly says to.
- Do not remove content without replacement.

## Verify

  pdflatex cast3-manual.tex builds without errors (run twice
  for cross-refs).

---

## Appendix A: Author's Handwritten Annotations (transcribed)

### Cover

- Move parenthetical to Conventions (chapter 21).

### Page 12 — §2.3 The Boundary

- "A const may not reference a CHP variable" — should
  const op const -> const be legal inside chp{}? Probably
  yes: if all operands are const-evaluable, the result
  should be const-evaluable regardless of where it appears.

- Elaboration-time constructs permitted inside chp{}:
  the list should also include replicated selection
  `([] i:N: ...)` and replicated nondeterministic
  selection `(: i:N: ...)`. These are elaboration-time
  when the bound is constant (fully unrolled before
  execution).

### Page 14 — §3.5 Operators and Punctuation

- The operator table (§3.5) should note which operators are
  polymorphic, with cross-references to the detailed
  sections. E.g., `+` is polymorphic (§13.8: int+int,
  string+string, int+string, string+int). `& | ^ ~` are
  polymorphic across integer and boolean operands (§13.7).

### Page 16 — §4.1.3 Truncating Unsigned Ring: bits[W]

- `bits[0]` is legal. Struck through "not just powers of 2"
  — the width parameter W may be any non-negative integer
  including zero.

### Page 18 — §4.2 Default Initializers

- Default value 0 for nat, int, bits, sbits marked "wrong!"
  The default should be first(T), not 0. For nat[2..5],
  0 is out of range — the default must be 2 (the first
  value of the type). Same for any subrange not starting
  at 0. The table should say first(T) for all numeric
  types, which happens to be 0 for nat, int, bits, sbits
  with default ranges.

- Annotations on record and process defaults: "record field
  initializers" and "process" — need to document how
  default initializers interact with record fields and
  process state.

- "Do we have default formal parameters? Yes, I think so."
  — default parameter values for procedures/tasks should
  be documented if supported.

### Page 22 — §5.3 Port Compatibility

- "Covariance/contravariance here?" — the manual says
  ports must have matching directions and compatible types,
  but doesn't specify variance rules. What happens with
  subtypes? If an output port is nat[8] and the input port
  is nat, is this legal (covariant)? What about the reverse
  (contravariant)?

- "What happens if I connect nat[8] to nat?" — concrete
  question about subtype compatibility at port boundaries.

### Page 24 — §6.2 Declarations in Interfaces

- "Process signatures?" — the list of things an interface
  may contain (items 1-9) does not include process type
  declarations explicitly. Should `type T <: process (...)`
  be listed as item 10?

### Page 26 — §7.1 Module Syntax

- On `begin end Name.` — "shd. but something here." The
  begin...end body should have its initialization purpose
  described more clearly in this section (not just in §7.1
  paragraph 2).

### Page 26 — §7.2 Reveal

- "So the name must be written at the point of revelation."
  — clarify that the name being revealed must already exist
  (declared in an interface). A reveal creates no new names.

### Page 28 — §7.3.1 Exports vs. Reveal

- "Types/consts: these revelations need not come from the
  1:1 matching intf:module." — type revelations and const
  definitions can come from any module that exports the
  interface, not just the like-named backing module.

### Page 28 — §7.3.2 Constant and Procedure Visibility

- "Anything defined only in a module is private to that
  module" — this applies to everything (constants, types,
  procedures), not just constants. Section title says
  "Constant and Procedure Visibility" but the rule is
  general. Broaden the statement.

### Page 30 — §8.3.1 Interface Parameters and Implementation Polymorphism

- On the requirement that interface parameters be concrete:
  "Does it need to be concrete?" — questioning whether a
  generic interface (not yet instantiated) can be passed as
  an interface parameter.

- On the Pipeline(W, Buffer) examples: "I see no reason
  why. Construct examples." — need concrete examples
  demonstrating why the concreteness requirement exists,
  or reconsider the requirement.

### Page 34 — §10.1.5 Return Value

- "It doesn't belong here." — the return value section
  should be relocated (perhaps to §10.1.3 Body or a
  separate section on procedure calling conventions).

- On void procedures omitting the return type: "Proper."

### Page 36 — §11.2 Process Implementation

- chp, subcells, prs should be stated as module-only
  (interfaces declare, modules implement — process bodies
  are implementation). env is less clear — could a
  testbench harness attach to an interface without a
  backing module? Probably not (still implementation),
  but worth considering. Add an explicit rule.

### Page 36 — §11.3.1 Concrete Type with Inline Body

- Struck through "in any interface" — replaced with "may."
  A concrete process type definition with an inline body
  is not restricted to types that were never declared in
  an interface. A module may define a concrete process type
  even if the interface declared it opaquely.

### Page 38 — §11.4.4 No Stability Guarantee

- "or ___?" and "just use what FCSP semantics uses" —
  the shared variable stability semantics should follow
  FCSP rather than being left implementation-defined.

- Three forms of shared arrays need to be explained:

  1. `shared array [0..N-1] of bits[W]` — whole array is
     shared, one writer/reader at a time for the whole thing.
  2. `array [0..N-1] of shared bits[W]` — each element
     independently shared, per-element atomicity.
  3. `array [0..N-1] of shared bits[1]` — the FCSP case,
     single-bit atomicity, the only synthesizable form today.

  CHP-3 semantics allows shared of any type. The single-bit
  restriction is an implementation/synthesis constraint, not
  a language constraint. Document it that way: the language
  allows it, synthesis restricts it.

- On §11.4.6 Synthesis: "Note synthesis will only be after
  FCSP semantics or a style subset." — synthesis of shared
  variables will only target designs that follow FCSP's
  shared variable semantics or a restricted subset thereof.

### Page 40 — §12.1 Variable Declaration

- On "For ranges not including 0, an explicit initializer
  is required" — annotated "????" — questioning this rule.
  What is the default for nat[5..10]?

- On initialization order / textual ordering constraint:
  "ref. M3 for this." — cite the M3 spec more explicitly.

### Page 42 — §12.8.1 Selection Statement

- On `else` being interpreted as ¬G₀ ∧ ¬G₁ ∧ ... ∧ ¬Gₙ:
  annotated "semantically" — the else guard is semantically
  (not syntactically) the conjunction of negated guards.

### Page 44 — §12.13 Reduce Expressions

- On product reduce `(* i : N : a[i])`: annotated "bug in
  doc" — the product reduce syntax line is misformatted
  (missing `*` operator prefix or wrong formatting).

### Page 48 — §13.5 Array Constructors

- "Repeat example using new decl syntax, name for type" —
  the array constructor example should use a named type
  rather than an anonymous type expression.

### Page 48 — §13.6 Nondeterministic Value

- On `L?_` (receive-discard): crossed out, annotated "not
  needed" — the underscore receive-discard form is already
  covered by §14.2.

- On `R!_` (send arbitrary value): `x := _` should be
  explicitly documented — assign a nondeterministic value
  of x's type (which must be finite). If it's not
  explicitly mentioned, implementations will miss it or
  bungle it.

### Page 48 — §13.7 Bitwise and Logical Operators

- The table says "Bitwise NOT (two's complement)" for `~`.
  Two's complement has nothing to do with bitwise NOT.
  `~` is bitwise complement (flip all bits). Two's
  complement is a mapping between integers and bit
  patterns — a completely separate concept. Remove the
  "two's complement" annotation.

### Page 48 — §13.8 The + Operator

- On the four overloads of `+` (int+int, string+string,
  int+string, string+int): "So it's not associative, is
  it?" — `(1 + "x") + 2` vs `1 + ("x" + 2)` could give
  different results due to type-dependent dispatch.

### Chapter 19 Grammar — §19.12 CHP Statements

- CRITICAL: The repetition production is wrong.

  Current (line 3588):
  ```
  <repetition> ::= '*' '[' <chp_body> ']'
  ```

  This only allows `*[ body ]` (infinite repetition). It does
  NOT allow `*[ g -> S ]` (guarded while-loop) or
  `*[ g -> S [] h -> T ]` (multi-guard while-loop). But these
  forms are described in the prose (§12.8.3), accepted by the
  parser, and used throughout all designs. The grammar must be:

  ```
  <repetition> ::= '*' '[' <chp_body> ']'
                  | '*' '[' <guard> { ':' <guard> } ']'
                  | '*' '[' <guard> { '[]' <guard> } ']'
  ```

  The first form is `*[ S ]` (infinite repetition — sugar for
  `*[ true -> S ]`). The second and third forms are guarded
  while-loops with nondeterministic and deterministic separators
  respectively. They EXIT when no guard is true (§12.8.3).

  This is the same `*[ g -> S ]` vs `*[ [ g -> S ] ]` confusion
  that has caused bugs throughout the project. The grammar being
  wrong is the root cause — anyone reading the grammar alone
  would conclude that `*[ [ g -> S ] ]` is the only way to
  write a guarded loop, which gives the WRONG semantics (blocks
  instead of exits).

- CRITICAL: Replicated guard forms `([] i:N: guard)` and
  `(: i:N: guard)` must be permitted as elements within ANY
  guarded command list — selection `[...]`, simple-if `#[...]`,
  AND repetition `*[...]`. A replicated guard is just a way
  of generating a flat guard list; it is not a standalone
  statement. The grammar currently has `<repl_sel_det>` and
  `<repl_sel_nondet>` as `<chp_stmt>` alternatives, but they
  should be usable wherever `<guard> { Sep <guard> }` appears.

  For example, all of these must be legal:

  ```
  [ ([] i : N : x = i -> handle(i)) ]           selection
  #[ ([] i : N : x = i -> handle(i)) ]          simple-if
  *[ ([] i : N : x = i -> handle(i)) ]          repetition
  [ g0 -> S0 [] ([] i : N : x = i -> S(i)) ]   mixed
  ```

  The grammar needs a `<guard_list>` nonterminal that includes
  both explicit guards and replicated guard expansions, and
  all three bracketed forms should use it.

### Page 50 — §13.17 Built-In Functions

- On `first` and `last`: "for index of an array" — these
  are useful for querying array bounds.

- On `succ` and `pred`: drew curly brace grouping them
  together.

- On pack packing order: "the first element" — annotated
  over "element 0" to clarify that element 0 (the first
  element) goes in the least significant bits.

### Page 68 — §20.3.2 Compiler/Interpreter Relationship

- Annotation at bottom: "font" — noting a font issue in
  the text.

### Page 70 — §20.7 External Processes

- On `reveal T = external process = scheme "host-model-loop"`:
  there are two `=` signs — remove the second one. Syntax
  should be `reveal T = external process scheme "..."`.
  The `? ?` annotations point at the extra `=`.

- Bottom annotation: "ref. cspc compiler internals" — the
  external process mechanism should reference or be
  consistent with how cspc handles external processes.
