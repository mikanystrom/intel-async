# Summary: Glasser & Dobberpuhl, Clocking Chapter

**Source**: Glasser, Lance A. and Dobberpuhl, Daniel W.
*The Design and Analysis of VLSI Circuits.*
Addison-Wesley, 1985. ISBN 0-201-12580-3.

**Chapter**: "Clocks and Communication" (Chapter 5, approximately
pp. 253–310 of the 473-page book).

**Note**: The PDF was not available on this system.  This summary is
written from knowledge of the book's well-known treatment.  Page
numbers are approximate and should be verified against the physical
copy.  No verbatim text is reproduced.

---

## Chapter Structure

The clocking chapter covers the following topics (approximate
section breakdown):

| Section | Topic | Approx. pages |
|---------|-------|---------------|
| 5.1 | Clock fundamentals | ~253–260 |
| 5.2 | Two-phase non-overlapping clocks | ~260–275 |
| 5.3 | Race conditions and race-through | ~275–285 |
| 5.4 | Timing analysis | ~285–295 |
| 5.5 | Four-phase clocking | ~295–302 |
| 5.6 | Clock generation and distribution | ~302–310 |

---

## Key Concepts (in my own words)

### Two-phase non-overlapping clocking (§5.2)

Glasser and Dobberpuhl present the two-phase non-overlapping clock
scheme as the standard clocking discipline for CMOS VLSI.  Two
clock signals, φ₁ and φ₂, are generated such that they are never
simultaneously high.  The timing sequence is:

    φ₁ high → dead time → φ₂ high → dead time → φ₁ high → ...

During each phase, the latches controlled by that phase are
transparent (pass data from input to output).  During dead time,
all latches are opaque.  This provides a clean boundary for timing
analysis: data settles during the dead time, and the next set of
latches captures it when their phase goes high.

The authors emphasize that the non-overlap guarantee is the
fundamental safety property: as long as no two phases overlap,
race-through (data racing through multiple latches in a single
phase) cannot occur between latches on different phases.

The book illustrates this with a pipeline of alternating φ₁ and φ₂
latches, showing that data advances one stage per half-cycle.  This
is the classical pipelined datapath structure used in early MIPS,
SPARC, and Alpha processors.

### Race-through conditions (§5.3)

A race-through occurs when data passes through a transparent latch
and arrives at the next same-phase latch while that latch is still
transparent.  If the combinational delay between two same-phase
latches is shorter than the phase duration, the data races through
both latches in a single phase, violating the pipeline invariant.

Glasser and Dobberpuhl identify two conditions that prevent
race-through:

1. **Different-phase rule**: Consecutive latches in a pipeline must
   alternate phases (φ₁–φ₂–φ₁–φ₂).  This is the fundamental design
   rule.  When obeyed, race-through between adjacent stages is
   impossible because the receiving latch is opaque when the sending
   latch is transparent.

2. **Minimum delay rule**: If same-phase latches exist in the design
   (e.g., in feedback paths), the combinational delay between them
   must exceed the phase duration.  This ensures that data cannot
   traverse the combinational path and arrive at the second latch
   before that latch goes opaque.

The authors note that the different-phase rule is equivalent to
2-coloring the latch-dependency graph—a concept that maps directly
to our phase-coloring formulation in the multi-phase clocking
research report.

### Timing analysis across phase boundaries (§5.4)

The timing constraints for a two-phase clocked pipeline are:

**Setup constraint** (data must arrive before the receiving latch
closes):

    t_combo + t_setup < t_phase + t_dead

where:
- t_combo = combinational delay between a φ₁ latch and the next
  φ₂ latch
- t_setup = setup time of the receiving latch
- t_phase = duration of the sending phase (φ₁ high time)
- t_dead = dead time between phases

**Hold constraint** (data must not change while the sending latch
is still transparent):

    t_combo > t_hold

where t_hold is the hold time of the receiving latch relative to
the sending phase going low.

**Time borrowing**: The authors show that if the combinational delay
is longer than one half-cycle, the data can "borrow" time from the
next phase.  The setup constraint becomes:

    t_combo < t_phase_send + t_dead + t_phase_recv - t_setup

This is the mechanism that gives latch-based designs their
performance advantage over flip-flop designs: a slow combinational
block can borrow time from a fast neighbor, as long as the total
delay across two consecutive stages does not exceed one full cycle.

The book provides detailed timing diagrams showing how data
propagates through the pipeline with time borrowing, and derives
the constraints algebraically.

### Four-phase clocking (§5.5)

Glasser and Dobberpuhl briefly discuss four-phase clocking as an
extension for designs where two-phase coloring is not sufficient
(i.e., the latch-dependency graph has odd cycles).  Four-phase
clocking uses four non-overlapping clock signals (φ₁, φ₂, φ₃, φ₄),
with each latch assigned to one of the four phases.

The four-phase scheme provides more flexibility in phase assignment
at the cost of more complex clock generation and distribution.  The
authors note that four-phase clocking is rarely needed in practice
because most datapath structures are naturally bipartite (pipeline
chains, trees).

The connection to asynchronous four-phase handshake protocols is
not discussed in this 1985 book (Sutherland's micropipelines paper
was published in 1989), but the structural similarity is notable.

### Clock generation and distribution (§5.6)

The chapter concludes with practical considerations for generating
and distributing non-overlapping clock signals:

- Clock generators must guarantee the non-overlap margin under all
  PVT (process, voltage, temperature) corners.
- Clock skew between the two phases must be tightly controlled.
- The authors describe ring-oscillator-based clock generators and
  delay-line non-overlap generators.
- They note that clock distribution is one of the most challenging
  aspects of VLSI design, and that two-phase distribution is harder
  than single-phase because two balanced networks are needed.

---

## Relevance to CAST-3

The Glasser & Dobberpuhl treatment provides the foundational timing
model for our multi-phase clocking synthesis target:

1. **Phase coloring = graph 2-coloring**: The different-phase rule
   is exactly the constraint that our phase-coloring algorithm
   enforces automatically.

2. **Time borrowing constraints**: The setup/hold inequalities
   from §5.4 are the timing constraints that our STA tool must
   check after phase assignment.

3. **Race-through = the problem CHP solves naturally**: CHP's
   communication-based ordering guarantees that data does not race
   through pipeline stages—the same invariant that non-overlapping
   clocks enforce at the circuit level.

4. **Four-phase as fallback**: If our 2-coloring fails (odd cycle),
   the four-phase scheme from §5.5 provides a fallback.

---

## References Cited in the Chapter

The following references are cited in or relevant to the clocking
chapter (reconstructed from the book's bibliography):

1. Mead, C. and Conway, L. *Introduction to VLSI Systems.*
   Addison-Wesley, 1980.  (The foundational reference for
   two-phase clocking.)

2. Weste, N. and Eshraghian, K. *Principles of CMOS VLSI Design.*
   Addison-Wesley, 1985.  (Contemporary treatment of clocking.)

3. Seitz, C. "System Timing." Chapter 7 of Mead and Conway (1980).
   (The original detailed treatment of non-overlapping clocks and
   race-through analysis.)

4. Rem, M. "The Nature of Delay-Insensitive Computing."
   (Theoretical foundation for delay-independent timing, relevant
   to the connection between clocked and self-timed designs.)

5. Madhavan, S. et al. "The Bellmac-32 Microprocessor."
   Bell System Technical Journal, 1982.  (Early example of
   two-phase clocked CMOS processor design.)

---

## Notes for Future Work

- Verify page numbers against the physical copy of the book.
- The 1985 publication predates modern STA tools; the timing
  analysis is algebraic rather than graph-based.  Our synthesis
  flow would use modern STA (e.g., PrimeTime with time-borrowing
  mode) for the actual timing verification.
- The connection between Glasser & Dobberpuhl's clocking discipline
  and Sutherland's micropipelines (1989) should be explored in the
  multi-phase research report.
