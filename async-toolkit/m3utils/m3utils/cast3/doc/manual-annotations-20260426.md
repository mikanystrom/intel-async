# Manual Annotations — April 26, 2026

Handwritten annotations on printed copy of ReviewFront.pdf
(cast3-manual.tex, dated April 25, 2026 DRAFT).

## Cover

- Move parenthetical to Conventions (chapter 21).

## General formatting

- Chapters should start on right (odd) pages. Use
  `\cleardoublepage` before each `\chapter`, or switch
  to `openright` document class option.

## Page 12 — §2.3 The Boundary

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

## Page 14 — §3.5 Operators and Punctuation

- The operator table (§3.5) should note which operators are
  polymorphic, with cross-references to the detailed
  sections. E.g., `+` is polymorphic (§13.8: int+int,
  string+string, int+string, string+int). `& | ^ ~` are
  polymorphic across integer and boolean operands (§13.7).

## Page 16 — §4.1.3 Truncating Unsigned Ring: bits[W]

- `bits[0]` is legal. Struck through "not just powers of 2"
  — the width parameter W may be any non-negative integer
  including zero.

## Page 18 — §4.2 Default Initializers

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

## Page 22 — §5.3 Port Compatibility

- "Covariance/contravariance here?" — the manual says
  ports must have matching directions and compatible types,
  but doesn't specify variance rules. What happens with
  subtypes? If an output port is nat[8] and the input port
  is nat, is this legal (covariant)? What about the reverse
  (contravariant)?

- "What happens if I connect nat[8] to nat?" — concrete
  question about subtype compatibility at port boundaries.

## Page 24 — §6.2 Declarations in Interfaces

- "Process signatures?" — the list of things an interface
  may contain (items 1-9) does not include process type
  declarations explicitly. Should `type T <: process (...)`
  be listed as item 10?

## Page 26 — §7.1 Module Syntax

- On `begin end Name.` — "shd. but something here." The
  begin...end body should have its initialization purpose
  described more clearly in this section (not just in §7.1
  paragraph 2).

## Page 26 — §7.2 Reveal

- "So the name must be written at the point of revelation."
  — clarify that the name being revealed must already exist
  (declared in an interface). A reveal creates no new names.

## Page 28 — §7.3.1 Exports vs. Reveal

- "Types/consts: these revelations need not come from the
  1:1 matching intf:module." — type revelations and const
  definitions can come from any module that exports the
  interface, not just the like-named backing module.

## Page 28 — §7.3.2 Constant and Procedure Visibility

- "Anything defined only in a module is private to that
  module" — this applies to everything (constants, types,
  procedures), not just constants. Section title says
  "Constant and Procedure Visibility" but the rule is
  general. Broaden the statement.

## Page 30 — §8.3.1 Interface Parameters and Implementation Polymorphism

- On the requirement that interface parameters be concrete:
  "Does it need to be concrete?" — questioning whether a
  generic interface (not yet instantiated) can be passed as
  an interface parameter.

- On the Pipeline(W, Buffer) examples: "I see no reason
  why. Construct examples." — need concrete examples
  demonstrating why the concreteness requirement exists,
  or reconsider the requirement.

## Page 34 — §10.1.5 Return Value

- "It doesn't belong here." — the return value section
  should be relocated (perhaps to §10.1.3 Body or a
  separate section on procedure calling conventions).

- On void procedures omitting the return type: "Proper."

## Page 36 — §11.2 Process Implementation

- chp, subcells, prs should be stated as module-only
  (interfaces declare, modules implement — process bodies
  are implementation). env is less clear — could a
  testbench harness attach to an interface without a
  backing module? Probably not (still implementation),
  but worth considering. Add an explicit rule.

## Page 36 — §11.3.1 Concrete Type with Inline Body

- Struck through "in any interface" — replaced with "may."
  A concrete process type definition with an inline body
  is not restricted to types that were never declared in
  an interface. A module may define a concrete process type
  even if the interface declared it opaquely.

## Page 38 — §11.4.4 No Stability Guarantee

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

## Page 40 — §12.1 Variable Declaration

- On "For ranges not including 0, an explicit initializer
  is required" — annotated "????" — questioning this rule.
  What is the default for nat[5..10]?

- On initialization order / textual ordering constraint:
  "ref. M3 for this." — cite the M3 spec more explicitly.

## Page 42 — §12.8.1 Selection Statement

- On `else` being interpreted as ¬G₀ ∧ ¬G₁ ∧ ... ∧ ¬Gₙ:
  annotated "semantically" — the else guard is semantically
  (not syntactically) the conjunction of negated guards.

## Page 44 — §12.13 Reduce Expressions

- On product reduce `(* i : N : a[i])`: annotated "bug in
  doc" — the product reduce syntax line is misformatted
  (missing `*` operator prefix or wrong formatting).

## Page 48 — §13.5 Array Constructors

- "Repeat example using new decl syntax, name for type" —
  the array constructor example should use a named type
  rather than an anonymous type expression.

## Page 48 — §13.6 Nondeterministic Value

- On `L?_` (receive-discard): crossed out, annotated "not
  needed" — the underscore receive-discard form is already
  covered by §14.2.

- On `R!_` (send arbitrary value): `x := _` should be
  explicitly documented — assign a nondeterministic value
  of x's type (which must be finite). If it's not
  explicitly mentioned, implementations will miss it or
  bungle it.

## Page 48 — §13.7 Bitwise and Logical Operators

- The table says "Bitwise NOT (two's complement)" for `~`.
  Two's complement has nothing to do with bitwise NOT.
  `~` is bitwise complement (flip all bits). Two's
  complement is a mapping between integers and bit
  patterns — a completely separate concept. Remove the
  "two's complement" annotation.

## Page 48 — §13.8 The + Operator

- On the four overloads of `+` (int+int, string+string,
  int+string, string+int): "So it's not associative, is
  it?" — `(1 + "x") + 2` vs `1 + ("x" + 2)` could give
  different results due to type-dependent dispatch.

## Page 50 — §13.17 Built-In Functions

- On `first` and `last`: "for index of an array" — these
  are useful for querying array bounds.

- On `succ` and `pred`: drew curly brace grouping them
  together.

- On pack packing order: "the first element" — annotated
  over "element 0" to clarify that element 0 (the first
  element) goes in the least significant bits.

## Chapter 19 Grammar — §19.12 CHP Statements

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

## Page 68 — §20.3.2 Compiler/Interpreter Relationship

- Annotation at bottom: "font" — noting a font issue in
  the text.

## Page 70 — §20.7 External Processes

- On `reveal T = external process = scheme "host-model-loop"`:
  there are two `=` signs — remove the second one. Syntax
  should be `reveal T = external process scheme "..."`.
  The `? ?` annotations point at the extra `=`.

- Bottom annotation: "ref. cspc compiler internals" — the
  external process mechanism should reference or be
  consistent with how cspc handles external processes.
