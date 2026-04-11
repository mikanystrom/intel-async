# Channel Refinement Issue — Critical Review

**Reviewer**: Agent C
**Date**: 2026-04-10
**Documents reviewed**:
- `cast3/doc/multi-level-design-study.tex` (830 lines)
- `cast3/doc/multi-level-design-review.md` (Agent D's review)
- `cast3/designs/minimips/levels/` (three-level MiniMIPS)
- `cast3/doc/open-decisions.md` (Galois connection model)

---

## Context

The multi-level design study establishes Galois connections as the
refinement mechanism for relating process types at different
abstraction levels. The framework handles *data refinement* well:
one abstract value maps to one concrete value (e.g., `int` →
`bits[32]`). But it has a gap:

**What happens when the abstract level has one channel but the
concrete level has multiple channels?**

This arises in real hardware designs:
- A 32-bit data bus decomposed into 4 byte-wide channels
- A single instruction fetch split into address + data phases
- A packet channel split into header and payload channels
- The chunked MiniMIPS level (`array[0..15] of bits[2]` as a
  single array value, but physically 16 separate 2-bit transfers)

The design study does not address this case. This review examines
two possible framings and recommends a path forward.

---

## Framing A: Channel-Level Abstraction with Protocol Clause

**Idea**: Extend the `abstraction` declaration with a `protocol`
clause that specifies how multiple concrete communications
correspond to one abstract communication.

```
abstraction ChunkedBus.T -> WordBus.T by
  alpha(chunks : -array [0..15] of bits[2]) : bits[32] = begin
    ... assemble ...
  end;
  gamma(w : -bits[32]) : array [0..15] of bits[2] = begin
    ... disassemble ...
  end;

  protocol LoadData :
    (* One abstract recv = 16 concrete recvs, LSB first *)
    <i : 16 : ChunkIn?chunk[i]>;
    LoadData := assemble(chunk);
  end;
end;
```

**Pros**:
- The refinement is fully specified in one place
- The protocol clause is a CHP fragment (familiar syntax)
- Compositionality is clear: compose α/γ on values, compose
  protocols on sequences
- The proof obligation is well-defined: show that the protocol
  implements the abstract channel contract

**Cons**:
- New syntax construct (`protocol` clause)
- The protocol clause is a mini-process; it has state (the chunk
  array), ordering constraints, and potentially its own guards
- Proof complexity increases: must show the protocol is deadlock-
  free and data-preserving
- The parser, elaborator, and proof system all need extensions

### Framing B: Auxiliary Bundler Process

**Idea**: Don't extend the abstraction declaration. Instead, write
an explicit "bundler" process that sits between levels and
translates between one abstract channel and multiple concrete
channels.

```
interface Bundler;
  type T <: process (
    port +WordOut : bits[32];         (* abstract side *)
    ChunkIn  : -array [0..15] of bits[2]  (* concrete side *)
  );
end Bundler.

module Bundler;
  reveal T = process
    chp {
      var chunks : array [0..15] of bits[2];
      var word : bits[32];
      *[
        <i : 16 : ChunkIn?chunks[i]>;
        word := assemble(chunks);
        WordOut!word
      ]
    }
  end;
begin
end Bundler.
```

The abstraction declaration stays simple (one-to-one channel
mapping). The bundler process is composed in `subcells`:

```
subcells {
  var chunk_chan : array [0..15] of channel(bits[2]);
  var word_chan : channel(bits[32]);
  var b := new Bundler.T(word_chan, chunk_chan);
  var cpu := new MipsSpec.T(word_chan, ...);
  var mem := new ChunkedMem.T(chunk_chan, ...);
}
```

**Pros**:
- No new syntax — uses existing language constructs
- The bundler is a normal process; it can be simulated, tested,
  and proved like any other
- The proof decomposes naturally: prove the bundler correct, then
  prove the rest using the existing one-to-one abstraction
- Implementation is immediate: no parser/elaborator changes

**Cons**:
- The channel decomposition is implicit (in the subcells wiring),
  not declared as a refinement relationship
- CDB-3 doesn't see the decomposition as a refinement step; it
  just sees extra processes
- Composition of refinement chains requires explicitly threading
  bundler processes through each level
- The designer must manually ensure that the bundler is placed at
  every level boundary

---

## Question 1: Are the Two Framings Actually Distinct?

**Yes, but they converge under the hood.**

Framing A's protocol clause *is* a bundler process — it's just
declared inline within the abstraction rather than as a separate
process. The key difference is where the bundler lives:

- Framing A: bundler is *inside* the abstraction declaration
  (invisible to the process hierarchy)
- Framing B: bundler is *outside* the abstraction declaration
  (visible as a process in the subcells hierarchy)

This distinction matters for:
1. **CDB-3 tracking**: Framing A records the decomposition as part
   of the refinement edge; Framing B requires the user to annotate
   the bundler's role manually.
2. **Compositionality**: Framing A composes automatically (the
   protocol clause threads through the Galois connection composition);
   Framing B requires explicit composition at the subcells level.
3. **Proof structure**: Framing A produces a single proof obligation
   (the protocol preserves the α/γ contract); Framing B produces
   two (bundler correctness + one-to-one abstraction).

**Under closer examination**, Framing A's protocol clause desugars
to Framing B's bundler process with an implicit subcells
composition. The two framings are *not* the same: Framing A is
semantically richer because it records the relationship in the type
system, while Framing B is a manual encoding.

---

## Question 2: Literature Survey Accuracy

The design study cites:

1. **Abadi-Lamport (1991)**: "The existence of refinement mappings."
   Used for comparison with TLA+ refinement. The study claims TLA+
   mappings "do not compose automatically." Agent D's review
   correctly notes this is overstated — Abadi-Lamport proved
   composition under machine-closure. The practical point (no
   syntactic support) is valid.
   **Verdict**: Citation is correct; claim needs softening (already
   flagged by Agent D).

2. **Lynch-Tuttle**: Not explicitly cited in the study. If intended
   as a reference for I/O automata simulation relations, this is a
   gap. Lynch and Tuttle's framework for I/O automata (1989) is
   directly relevant to CHP process refinement — CHP processes are
   essentially I/O automata with synchronous channels. The study
   should cite this.
   **Verdict**: Missing citation. Should be added.

3. **Honda session types**: Not cited in the study. Session types
   (Honda 1993, Honda-Vasconcelos-Kubo 1998) are relevant to the
   channel protocol clause (Framing A): a protocol clause is
   essentially a session type that describes the sequence of
   communications on a channel. If Framing A is adopted, session
   type theory provides the right foundations.
   **Verdict**: Missing citation. Relevant if Framing A is adopted.

4. **Burch-Dill**: Not explicitly cited. Burch and Dill (1994)
   developed the flushing-based approach to verifying pipelined
   processors — directly relevant to the MiniMIPS decomposition.
   Their abstraction function (flush the pipeline, compare with
   unpipelined spec) is a specific instance of a Galois insertion
   where α = flush and γ = inject.
   **Verdict**: Missing citation. Highly relevant to the MiniMIPS
   pipeline proofs.

5. **Cousot-Cousot (1977)**: Correctly cited as the source of the
   Galois connection framework.
   **Verdict**: Correct.

6. **Roscoe (1998)**: Correctly cited for CSP trace/failures
   semantics.
   **Verdict**: Correct.

---

## Question 3: Does the Recommendation Hold?

The implicit recommendation in the design study is to proceed with
what amounts to Framing B (no protocol clause, just Galois
connections on data) with Framing A deferred.

**This is the right call.** Here's why:

1. **Framing B is sufficient for Phase 2.** All three worked
   examples (counter, register file, packet header) are one-to-one
   channel mappings. The MiniMIPS levels I created also work with
   Framing B: the chunked level uses `array [0..15] of bits[2]` as
   a single value on a single channel, not 16 separate channels.

2. **Framing A requires substantial infrastructure.** The protocol
   clause needs parser support, elaborator support, a mini-interpreter
   for the protocol body, and proof-system integration. This is 2-4
   weeks of work across all four agents.

3. **Going straight to Framing A would block the pipeline proofs.**
   The MiniMIPS pipeline decomposition (fetch→decode→execute→
   memory→writeback) doesn't need channel decomposition — it needs
   *stuttering refinement* (one abstract step = five concrete steps).
   The pipeline proofs are higher priority than channel decomposition.

4. **Framing B naturally evolves into Framing A.** When we
   eventually add the protocol clause, the bundler processes already
   written for Framing B become the desugared form. No work is
   thrown away.

**Recommendation**: Keep Framing B for now. Add Framing A when the
pipeline proofs are done and a real design needs multi-channel
decomposition (e.g., AXI bus protocol decomposition).

---

## Question 4: Other Framings Missed?

### Framing C: Protocol Clause as a CHP Fragment (Hybrid)

The protocol clause could be written as a CHP fragment rather than
as a new syntactic construct:

```
abstraction ChunkedBus.T -> WordBus.T by
  alpha ... ;
  gamma ... ;
  channel_protocol LoadData = chp {
    var chunks : array [0..15] of bits[2];
    <i : 16 : ChunkIn?chunks[i]>;
    LoadData := assemble(chunks)
  };
end;
```

This reuses the existing CHP sublanguage. The protocol body is
type-checked and interpreted like any CHP block. This is a minimal
extension of Framing A that avoids inventing new syntax.

**Assessment**: This is the most likely form of Framing A when we
get there. The CHP fragment approach reuses existing infrastructure.

### Framing D: Refinement by Subcell Composition

Instead of any explicit channel mapping, use `extends`/`replace`
to compose the bundler:

```
module BundledMips extends MipsSpec;
  replace LoadData_channel with BundledChannel.T;
end BundledMips.
```

**Assessment**: This doesn't work well because `extends`/`replace`
operates on subcell instances, not on channels directly. And it
conflates structural composition with data refinement. Not
recommended.

### Framing E: Data-Parallel Abstraction

For the specific case of chunking (one wide value → N narrow
values), the abstraction could be expressed as a parameterized
fold/unfold:

```
abstraction_parallel(N : nat; W : nat)
  array [0..N-1] of bits[W] -> bits[N*W]
  alpha = parallel_assemble;
  gamma = parallel_disassemble;
end;
```

**Assessment**: This is a specialization of Framing A for the
parallel-decomposition case. Worth considering as syntactic sugar
but not as a separate framing.

---

## Question 5: Are the Worked Examples Realistic?

### Counter (Example A)

**Realistic but trivial.** The counter example demonstrates the
mechanism but doesn't exercise any hard cases. The α and γ are
identity and modular reduction — the simplest possible maps. No
channel decomposition, no state mapping beyond a single variable.

**Hard case not exercised**: What happens when the abstract and
concrete processes have *different numbers of state variables*?
E.g., a concrete pipelined counter with three registers mapping to
an abstract counter with one register.

### Register file (Example B)

**Realistic and useful.** This is the actual MiniMIPS use case.
The α/γ maps are straightforward but the proof structure (per-
register invariant relating 32 concrete registers to 32 abstract
registers) is non-trivial. The ghost state formulation is correct.

**Hard case partially exercised**: Array-to-array mapping with
element-wise α. But the example doesn't handle *different array
sizes* (e.g., 32 architectural registers mapping to 64 physical
registers with register renaming). This would arise in an out-of-
order MiniMIPS.

### Packet header (Example C)

**Realistic and exercises the record-to-bits case.** This is a
genuine hardware pattern (packed protocol headers). The α/γ maps
use bit-range extraction and shift-or packing — real operations.

**Hard case exercised**: Different *types* at each level (record
vs bits[48]). This is the strongest example.

### Missing examples

1. **Stuttering refinement**: No example shows the pipelined case
   where one abstract step = N concrete steps. This is the most
   important case for MiniMIPS and is not covered.

2. **Channel decomposition**: No example shows one abstract channel
   becoming multiple concrete channels. This is the channel
   refinement issue itself.

3. **State augmentation**: No example shows the concrete process
   having *more* state than the abstract (pipeline registers,
   caches, buffers). This is the common case in hardware
   refinement.

---

## Summary

| Question | Finding |
|----------|---------|
| Are A and B distinct? | Yes — A is semantically richer (records decomposition in type system); B is a manual encoding. They converge: A's protocol clause desugars to B's bundler. |
| Literature accuracy | Cousot-Cousot and Roscoe correct. Abadi-Lamport overstated (flagged). Lynch-Tuttle, Honda session types, Burch-Dill missing. |
| B short-term, A long-term? | **Yes, this is correct.** B is sufficient now; A blocked on infrastructure. Pipeline proofs are higher priority. |
| Other framings? | Framing C (protocol as CHP fragment) is the natural form of A. Framings D and E are not useful. |
| Examples realistic? | Counter is trivial; register file is good; packet header is strongest. Missing: stuttering, channel decomposition, state augmentation. |

### Recommended Actions

1. **Add missing citations**: Lynch-Tuttle (I/O automata), Burch-Dill
   (pipeline flushing), Honda (session types — for future Framing A).
2. **Add stuttering refinement example**: Use the MiniMIPS pipeline
   (one sequential step → five pipeline stages).
3. **Add a note on channel decomposition**: Acknowledge the gap and
   state that Framing B (bundler processes) is the current approach.
4. **Soften the TLA+ compositionality claim** (per Agent D's review).
5. **When Framing A is needed**: Use the CHP-fragment form (Framing C).
   The protocol clause is a CHP block with channel send/recv.
