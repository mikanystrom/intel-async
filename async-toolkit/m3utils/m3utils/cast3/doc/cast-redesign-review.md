# Critical Review of the CAST-3 / CHP-3 / CDB-3 Proposal

April 2026.  This review was written as a stress test of the
proposal in `cast-redesign.tex`.  It is deliberately adversarial;
responses are noted inline where the original criticism was
withdrawn or softened.

---

## 1. The CHP-to-synchronous-RTL gap

The proposal claims that CHP's formal properties enable verified
synthesis of conventional synchronous RTL but does not explain
the synthesis path.  CHP is an asynchronous, event-driven model
with no notion of a clock; synchronous RTL is fundamentally
clocked.  Martin's group bridged this gap for QDI circuits
(CHP → HSE → PRS → layout), but that path relies on
delay-insensitivity, which synchronous RTL does not have.

**Response:** Cortadella's work on synchronous elastic circuits
(the SELF flow, elastic protocols with valid/ready handshakes
on clock edges) bridges this gap.  The CHP process network maps
to clocked RTL with handshake channels, preserving rendezvous
semantics while operating synchronously.  The criticism is
largely withdrawn; the document should cite Cortadella
(Cortadella, Kishinevsky, Grundmann — "Synchronous Elastic
Circuits with Early Evaluation and Token Counterflow," DAC 2006
and related work).

## 2. "Eliminate DV as a profession" is an extraordinary claim

DV exists because specifications are incomplete, specifications
are wrong, physical implementations introduce effects the logical
model doesn't capture (clock-domain crossings, metastability,
power-domain interactions), and real systems interact with
external interfaces whose behavior is not fully specified.

A correct-by-construction methodology can address specification
incompleteness and specification-implementation mismatch.  It
cannot address physical-world effects or under-specified external
interfaces.

The honest version of the claim is: "We aim to eliminate the
class of bugs that arise from logical design errors in the
refinement from specification to implementation."  That is real
and valuable.  It is not the same as eliminating DV entirely.

**Status:** The criticism stands but may be acceptable as a
motivational statement if the limitations are acknowledged in the
body of the document.

## 3. Nothing has been built

The document is 31 pages of design notes.  There is no parser,
no elaborator, no type checker, no proof, and no end-to-end
example.  Every language design looks clean on paper; the hard
problems surface only when you build it.

A three-week prototyping pass on one vertical slice — parse a
two-stage pipeline in CAST-3, elaborate it, extract CHP-3 to
Lean, prove refinement — would either validate the architecture
or expose the first real problem.

**Status:** Acknowledged.  The prototype is the next step.

## 4. Type system complexity

The document introduces `int`, `nat`, `bits`, `sbits`,
subranges, enumerations with ordinals, representations as
separate types with named encoding strategies, sets, typed
channels, `bitsize`/`bytesize`, `external` functions, ghost
variables, and the `represents` type constructor.

Each feature serves a specific purpose: `bits`/`nat` catches
overflow intent, `represents` enables the transformation DAG,
typed channels catch boundary mismatches, sets give bit masks.
None is gratuitous.

**Softened:** The concern is not that the features are wrong but
that implementing all of them before the core elaborator works is
a large surface area.  The mitigation is to layer the
implementation: start with `bits` and `nat`, add `represents`
and enumerations once the core works, add sets and ghost state
last.  If the document made this layering explicit, the risk
would be manageable.

## 5. M3 generics and hardware parameterization

The proposal uses M3-style generics (interfaces as parameters)
with value-parameter sugar.  The concern was that hardware
parameterization involves elaboration-time computation inside
loops (`<i:N: Stage(W, i) s[i](...);>`), and that the
interaction between generic instantiation, elaboration-time
loops, and the type checker has not been worked through.

**Softened:** CAST already does exactly this: parameterized
instantiation inside elaboration-time loops.  The elaborator
unrolls the loop, then instantiates each generic with concrete
values.  By the time the generic is instantiated, the loop
variable is concrete, so the generic parameter is concrete.  The
static-elaboration constraint (§3.4.5 of the proposal) already
guarantees this.  The concern was about a problem that the design
already solves.

## 6. Ghost-state design is the least settled and most critical

The specification features (ghost variables, invariants,
assume-guarantee) are flagged as "less settled" in the document.
They are also the most important: without them, the proof
infrastructure has nothing to reason about.  The cross-level
ghost-state problem (ghost variables visible across module
boundaries in specifications but invisible in implementations)
is genuinely hard and has no precedent in existing CHP/CSP
implementations.

**Status:** The criticism stands.  The document correctly
identifies this as an open question.  A prototyping pass — the
two-stage pipeline with ghost counters — would force concrete
decisions.

## 7. The AI-agent assumption is a bet

The proposal assumes AI agents will write most or all of the
code, proofs, and database entries.  As of April 2026, no agent
has demonstrated the ability to write a correct CHP process from
a natural-language specification, write a Lean refinement proof
for a non-trivial hardware design, or maintain consistency across
a language, a proof assistant, and a relational database.

The language-design decisions motivated by the agent workflow
(unambiguous syntax, explicit over implicit, machine-checkable
invariants) are good engineering regardless of who writes the
code.  But the claim that agents will do the implementation is
an empirical bet.

**Status:** The criticism stands as a risk flag, not as a
showstopper.  The language properties that serve agents also
serve humans.

## 8. The contract database is assumed to exist and work

The proposal references CDB-3 throughout — every relationship,
every trust level, every piece of evidence is "tracked in the
database."  The database schema was designed for a different
project (sky2 NIC verification).  Whether the schema accommodates
CHP-3's ghost variables, the `represents` type constructor,
elaboration-time generic instantiation, and cross-level
ghost-state references is untested.

**Status:** Schema extensions are likely needed.  The document
should acknowledge this and scope the work.

## 9. There is no user other than the author

CAST has users (Intel, Fulcrum legacy).  ACT has users (Yale,
academic groups).  CHP-3/CAST-3 has one user: the author.  A
one-person language is a personal project, not an infrastructure.

**Status:** The criticism stands but is softened by the AI-agent
model: if agents are the primary users of the language, the
community size matters less than the tool quality.  The human
community needs to be large enough to write specifications and
review agent output, not large enough to write all the code.

## 10. What the proposal gets right

- The separation of concerns (language names, database relates,
  Lean proves) is architecturally sound.
- The M3 module system is a good foundation.
- The `bits`/`nat` distinction is a genuine improvement over
  CSP's confused `int(W)`.
- Typed channels catching type errors at process boundaries is
  overdue.
- The `represents` type constructor is elegant.
- The motivation — targeting the DV bottleneck via mechanized
  verification — is the right problem.
- The AI-agent-oriented design principles (unambiguous, explicit,
  machine-checkable, compositional) are good engineering
  regardless of whether agents or humans do the implementation.

The strongest version of this proposal is: "We will build the
first end-to-end toolchain in which a hardware designer writes
a CHP specification, an AI agent produces a verified
implementation, and the Lean kernel confirms the refinement
chain — for a small but real design, targeting synchronous RTL."
That is achievable, demonstrable, and would speak for itself.
