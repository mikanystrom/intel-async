# Meta-Language Comparative Study: Research Brief

**For:** A follow-up Claude (or human researcher) to execute.
**Deliverable:** A ~30-page comparative study in LaTeX
(`metalang-study.tex`) alongside `decomposition-plan.tex`.
**Purpose:** Decide which meta-language to use for describing
relationships between CHP/CSP programs in the mechanically verified
decomposition framework.
**Context:** See `decomposition-plan.pdf` §8.4 ("A Language for
Talking About CSP Programs", `\label{sec:metalang}`) for the
motivation. This brief is the action item from that section.

---

## Background (read this first)

The parent project mechanizes the Martin synthesis flow in Lean 4:
a sequential CHP specification is transformed through a chain of
semantics-preserving steps into a parallel CHP program, then lowered
to a circuit implementation. Each transformation step is a node in
a DAG, and the edges are forward-simulation proofs in Lean.

The question: in what language do we *describe* this DAG?

The nodes are CHP programs (Fulcrum CSP, a dialect of Martin's CHP).
The edges are refinement relationships. The database tracks both.
The nodes need a concrete syntax; the edges need to be expressible
either in the same language or in a companion language that can
refer to the nodes.

This is a question about a **meta-language**: a language for talking
about CHP programs, not a language for writing them. Four candidates
were identified:

1. **CAST** (Caltech Asynchronous Tools) --- existing Fulcrum meta-language
2. **ACT** (Asynchronous Circuit Toolkit) --- Manohar's Yale language
3. **Joyce-inspired new language** --- design from scratch
4. **Lean-native** --- CHP programs as Lean terms

The goal of this study is to pick one, with a clear justification.

---

## Required reading

Before writing anything, read these sources.

### Parent document (required, read first)

- `decomposition-plan.pdf` (and the LaTeX source `decomposition-plan.tex`)
  in the same directory. Especially §3 (Semantic Model),
  §4 (Proof Architecture), §5 (Martin Flow), and §8 (Additional
  Research Topics — particularly §8.4 on the meta-language question).
  Understand the framework before evaluating languages for it.

### CAST

- **`csp/doc/csp/csp.tex`**: The Fulcrum CSP reference manual.
  Section 1.2.1 ("CAST: Caltech Asynchronous Tools") is the
  informal description. The appendix includes the full ANTLR
  grammar (`dist/CastTwo.g`, `dist/CastTwoTree.g`). Read both.
- **`csp/doc/csp/dist/CastTwo.g`**: The actual CAST parser grammar.
  ~200-300 lines of ANTLR, read it carefully.
- **`csp/simplecsp/cast/`**: Pre-generated CAST examples (41 files).
  Read several of increasing complexity to get a feel for real CAST
  usage.
- **`csp/mips/minimips.sys`**: The MiniMIPS topology, written in
  `.sys` form (a simpler variant used by the existing build system).
  Contrast with CAST.
- **The Java implementation**: Located at
  `intel-async/async-toolkit/jtools/cad/java/src/com/avlsi/cast2/impl/`
  (package `com.avlsi.cast2.impl`). Contains `CastTwo.g`,
  `CastTwoTree.g`, `CastTwoUtil.java`, `CastTwoParserCallback.java`,
  `CastTwoParserInterface.java`. The older CAST1 lives at
  `jtools/cad/java/src/com/avlsi/cast/`. Backends/translators:
  `jtools/cad/java/src/com/avlsi/tools/cast2verilog/`,
  `cast2def/`, `cast2skill/`. Read the parser impl and at least one
  backend to see how CAST is consumed in practice.

### ACT

- **Main site:** https://avlsi.csl.yale.edu/act/
- **Language reference:** Follow links from the main site to the
  language docs. ACT has a substantial manual covering types,
  processes, channels, and the hierarchical module system.
- **Overview paper:** Manohar, "Toward a digital flow for asynchronous
  VLSI systems," WOSET 2019. Available at
  https://csl.yale.edu/~rajit/ps/woset_overview2019.pdf
- **Broader paper:** Manohar, "An Open-Source Design Flow for
  Asynchronous Circuits," GOMACTech 2019. At
  https://csl.yale.edu/~rajit/ps/gomactech2019.pdf
- **GitHub organization:** https://github.com/asyncvlsi
  Look at the `act` repo (the language implementation) and at least
  one example design (the `actsim` simulator has examples).
- **Maelstrom paper** (Srinivasan--Manohar 2025, IEEE TCAD): ACT is
  the input language, read the paper to see ACT in the context of a
  current synthesis flow.

### Joyce

- **"Joyce---A Programming Language for Distributed Systems"**
  (Brinch Hansen, SPE 1987). Main paper.
- **"The Joyce Language Report"** (Brinch Hansen, SPE 1989).
- **"A Multiprocessor Implementation of Joyce"** (Brinch Hansen,
  SPE 1989). http://brinch-hansen.net/papers/1989a.pdf
- Context: Brinch Hansen designed Joyce as a teaching language
  based on CSP principles, after finding CSP itself unsuitable as
  a practical programming language. Relevant because Fulcrum CSP
  has a similar "CSP as a practical language" design goal.
- **SuperPascal** (Brinch Hansen's follow-on): also worth a brief
  look, but Joyce is the more direct ancestor.

### Lean 4 embedding approaches (for Option iv)

- **CompCert's Clight semantics**: How a real language is embedded
  in a proof assistant (Coq, but the patterns transfer to Lean 4).
- **Iris**: A Lean/Coq framework for reasoning about concurrent
  programs with separation logic. Look at how Iris represents
  programs.
- **Lean 4 deep/shallow embedding tutorials**: Find a recent
  Lean 4 tutorial on embedding a small language. The distinction
  between deep and shallow embeddings matters here.

### Also worth looking at (context)

- **Occam-π** (Welch et al., at Kent): A CSP-based language with
  a rich history; successor to Occam. Has a formal semantics and
  tooling. Mention as a data point.
- **Go's goroutines/channels**: Not CSP in any formal sense but
  widely deployed; worth a paragraph for breadth.
- **CSP-M** (the dialect used by FDR): For comparison with the
  verification-oriented CSP tradition.

---

## Evaluation criteria

The study must evaluate each candidate against these criteria.
For each candidate, produce concrete examples (a page or two of
code) showing how the candidate handles each criterion.

### C1. CHP process representation

Can the language represent the full Fulcrum CSP feature set?
Checklist:
- Sized integer types (`int(N)`, `sint(N)`), structs, arrays
- Send, receive, probe
- Sequential and parallel composition
- Deterministic and nondeterministic selection
- Infinite repetition (`*[...]`)
- Guarded commands with `else`
- Functions (with inlining semantics)
- Shared variables (if supported in the dialect)

If the candidate doesn't support some feature natively, can it be
added cleanly, or does it fight the underlying design?

### C2. Parameterized module instantiation

Can the language express:
- Parameterized processes (e.g., a pipeline stage with data width W)
- Named ports and channel connections
- Hierarchical composition (a process containing sub-processes)
- Parameter propagation down a hierarchy
- Type-level parameters (widths, array sizes) vs. runtime parameters

CAST and ACT both clearly support this. Joyce supports
parameterized processes but not necessarily hierarchies. Lean-native
would use Lean's own parameterization (type classes, sections, etc.).

### C3. Transformation tracking

This is the new requirement that none of the existing languages
were designed for. Given two CHP programs P1 and P2, can the
language express:
- "P2 is the result of applying transformation T to P1"
- "The Lean proof file for this transformation is at <path>"
- "This transformation has side-condition obligations X, Y, Z"
- A chain of such transformations forming the DAG

For CAST/ACT, this would need to be a new construct added to the
language. For a new language, it can be built in. For Lean-native,
it's just Lean terms and theorems.

### C4. Composition of refinement proofs

When transformations T1, T2, T3 are chained (P0 → P1 → P2 → P3),
the combined refinement proof should compose automatically or at
least systematically. How does each candidate express this?
- As a Lean theorem (relational composition of forward simulations)?
- As a language-level construct (a "transformation sequence" type)?
- As a database query (the database composes; the language just
  stores the pieces)?

### C5. Lean integration

How does the language connect to Lean 4? Options:
- The language is Lean 4 (Option iv): trivial.
- The language has a compiler that emits Lean definitions
  (Options i, ii, iii): needs a translator, which is itself part of
  the TCB unless accompanied by translation validation.
- The language is purely external and Lean sees only the results:
  weak integration, proofs are disconnected from the source.

### C6. Tooling and ecosystem

- Does an implementation exist? In what state?
- Who maintains it? Is development active?
- Are there other users? A community?
- Can we contribute upstream, or would we fork?
- What's the licensing situation?

### C7. Fit with existing Intel/Fulcrum codebases

- Can existing Fulcrum CSP designs (including MiniMIPS) be used
  with the chosen meta-language, either directly or via a
  straightforward translation?
- Does the choice lock us into a walled garden (CAST), a
  specific external community (ACT), or an isolated novel approach
  (new language)?

### C8. Learning curve and accessibility

- How hard is it for a CSP-familiar designer to pick up?
- How hard is it for a Lean-familiar prover to understand?
- Is there documentation?

---

## Document structure

The deliverable is `metalang-study.tex`. Target ~30 pages, LaTeX,
same style as `decomposition-plan.tex` (copy its preamble).

Suggested outline:

1. **Introduction** (2 pages)
   - The problem: we need a meta-language
   - Relationship to the decomposition plan
   - The four candidates, briefly

2. **Evaluation framework** (2 pages)
   - The eight criteria (C1--C8) with brief rationale
   - How each candidate will be evaluated
   - What "good" looks like

3. **CAST** (6 pages)
   - History and current state
   - Language overview (syntax, key constructs)
   - Worked example: the MiniMIPS topology in CAST, with commentary
   - Evaluation against C1--C8
   - Extension sketch: what new constructs would be needed to
     support transformation tracking (C3)?

4. **ACT** (6 pages)
   - History and current state
   - Language overview (syntax, key constructs, abstraction levels)
   - Worked example: a small pipeline in ACT
   - Evaluation against C1--C8
   - Integration sketch: how would Fulcrum CSP map to ACT?
     What features would be lost in translation?

5. **Joyce-inspired new language** (5 pages)
   - Overview of Joyce: what it got right, what it got wrong
   - Sketch of a hypothetical new meta-language
   - Evaluation against C1--C8 (some criteria are speculative)
   - Assessment of the engineering cost

6. **Lean-native** (5 pages)
   - Deep vs. shallow embedding
   - Concrete example: CHP programs as Lean inductive types
   - Evaluation against C1--C8
   - Assessment of designer usability

7. **Comparison and recommendation** (3 pages)
   - Summary table: candidates × criteria, with verdicts
   - Trade-off analysis
   - Clear recommendation with justification
   - Contingency: what if the primary choice turns out to be wrong?

8. **Migration path** (1 page)
   - Given the recommendation, what are the first steps?
   - What existing tools/designs need to move first?
   - What can stay as-is?

---

## What the study should produce

The final document must include:

- **A clear recommendation.** Not a non-committal "each has merits."
  Pick one, justify it, and acknowledge what's given up.
- **Concrete code examples** for all four candidates on the same
  small problem (suggestion: a 2-stage pipeline with a sequential
  spec and its decomposition, showing how each language represents
  both programs and the relationship between them).
- **Honest limitations.** What questions does the study *not* answer?
  What would require hands-on experimentation that a document study
  cannot replace?
- **A reading list** for each candidate, so the reader can go deeper.

---

## Scope boundaries (what NOT to do)

- **Do not** re-evaluate the semantic model (forward simulation,
  observational equivalence). That is settled in the decomposition
  plan.
- **Do not** design the new language in detail. Option (iii) gets
  a sketch, not a full specification. If the recommendation is (iii),
  the full design is follow-on work.
- **Do not** prototype any of the candidates. This is a paper study.
  Prototyping comes after the choice is made.
- **Do not** rehash the motivation from the parent document.
  Reference it and move on.
- **Do not** write an encyclopedia of async languages. The four
  candidates plus brief mentions of Occam-π and CSP-M for context
  is enough.

---

## Deliverables

1. `metalang-study.tex` --- the main document, ~30 pages
2. `metalang-study.pdf` --- built from the above
3. Any code examples in a subdirectory `metalang-examples/` with
   the literal source files (one per candidate), so the examples
   in the PDF are verifiably copied from runnable files (at least
   syntactically)
4. Update `decomposition-plan.tex` §8.4 (`\label{sec:metalang}`)
   with a pointer to the completed study and the chosen recommendation
5. A brief commit message following the project's style (see
   recent commits on branch `csp-decomposition` for examples)

---

## Process

1. Read the parent plan document and this brief.
2. Gather all source materials listed under "Required reading."
   Where sources are not in the local tree, download them. If any
   source cannot be obtained, note it and proceed without.
3. Read each source at least once before writing.
4. Draft the document section by section. Build the PDF frequently
   to catch LaTeX errors.
5. Write code examples as you go; verify syntax against grammar
   files or compilers where possible.
6. Before committing, re-read the "What the study should produce"
   and "Scope boundaries" sections. Cut anything that violates them.

---

## Known unknowns (things to ask the user about if needed)

- Location of the CAST Java sources: **resolved**. See the CAST
  "Required reading" entry above — they are in
  `intel-async/async-toolkit/jtools/cad/java/src/com/avlsi/cast2/impl/`.
- Priorities: if a criterion turns out to dominate all others
  (e.g., "must work with existing Intel designs"), flag it and ask
  whether to weight it heavily.
- Whether the user has opinions about specific candidates that
  should inform the writing. The parent document leans toward
  CAST; is that the user's view or just the author's initial
  reaction?

---

## Timing

This is a research task, not an emergency. Take the time to read
the sources properly. A rushed comparison is worse than none ---
bad recommendations will waste months downstream.

---

*End of brief.*
