# CAST-3 Phase 2 Project Plan

## Context

Phase 1 produced a working pipeline: CAST-3 source → parse →
elaborate → extract to Lean → synthesize to SystemVerilog →
extract SV to Lean → prove refinement. 281 files, 9 proofs,
~24K lines. The verification loop is structurally closed.

Phase 2 has two goals: fix the gaps from Phase 1, and tackle
strategically important work that demonstrates the system on
real hardware designs.

## Part A: Fix Phase 1 Gaps (1-2 weeks)

### A1. Lean build failures (1 day)
BufferRefinement.lean and StageRefinement.lean don't compile
(BEq decidability issue on CEvent). Fix the proofs so all 9
proof files compile with `lake build` — zero sorry, zero errors.

Agent: D (owns the proofs)

### A2. Slack-elasticity generalization (2-3 days)
SlackElasticityReal has the two-process case proved and the
general case as P→P tautology. Replace with:
- An explicit channel-independence axiom (honest assumption)
- The general theorem built on the axiom
- Update the formal report

Agent: D (already working on this)

### A3. Elaborator type checking (3-5 days)
The elaborator performs no type checking. Add:
- Channel compatibility at connection points (port types must match)
- Subrange checking (nat[0..99] := 100 is an error)
- Branded type enforcement (branded nat[32] ≠ branded nat[32])
- <: subtype checking per the design doc
- Run the 15 error tests through the elaborator

Agent: B (owns the elaborator)

### A4. Extends/replace elaboration (2-3 days)
Parsed but not elaborated. Implement:
- Copy parent's subcells graph
- Apply each replace (check port compatibility)
- Record proof obligations for CDB-3

Agent: B

### A5. CLAUDE.md update (0.5 days)
Reflect the current state accurately. Remove stale gap
references. Add Phase 2 info.

Agent: C

## Part B: Dehandshaked Multi-Cycle Synthesis (2-3 weeks)

The current synthesis backend generates one handshake state per
communication. Real hardware needs: elastic protocol at the
boundary, plain synchronous RTL internally.

### B1. Dehandshaking model (3 days)
Design the synthesis model:
- Identify atomic blocks (sequences between external comms)
- Generate boundary wrapper (input latch + v/r, output latch + v/r)
- Generate internal logic as plain clocked RTL (no v/r)
- Fixed-latency blocks: counter, combinational logic
- Variable-latency blocks: loops with data-dependent iteration count

Write up as an update to cast3-synthesis.tex.

Agent: B (owns the synthesis backend)

### B2. Implement dehandshaked synthesis (5-7 days)
Rework synth-rtl.scm:
- Boundary wrapper generator
- Internal FSM generator (plain sync, no v/r)
- Variable-latency support (busy signal, input stall)
- Test on: buffer (0 internal cycles), counter (1 cycle),
  stage (1 cycle), a multi-cycle ALU (variable)

Agent: B

### B3. Prove dehandshaked synthesis correct (3-5 days)
For each dehandshaked module, prove the wrapped RTL refines
the CHP spec. The proof has two parts:
- The boundary wrapper correctly implements the elastic protocol
- The internal RTL computes the correct result

Agent: D

## Part C: Port Existing Formal Work to CHP-3 (2-3 weeks)

Two designs from sky2-git have complete Lean proofs. Porting
them to CAST-3 demonstrates the system on real designs and
tests whether CHP makes the specifications clearer.

### C1. GCD machine in CAST-3 (3-5 days)
Port sky2-git/formal/experiments/euclid/ to CAST-3:
- Write gcd.cast3: interface with type T <: process(port -A, -B : nat[W]; port +GCD : nat[W]; port -Start : bool; port +Done : bool)
- Module with chp: *[ Start?_; A?a; B?b; *[ a # b -> [ a > b -> a := a - b : b > a -> b := b - a ] ]; GCD!a; Done!true ]
- Synthesize to SystemVerilog (dehandshaked: elastic boundary, internal FSM is plain sync)
- Extract both sides to Lean
- Prove refinement
- Compare proof effort vs the sky2-git RTL-extraction proof

This is a multi-cycle, variable-latency process. The internal
loop runs for a data-dependent number of cycles. It exercises
dehandshaking, the v/r wrapper, and the variable-latency FSM.

Agent: A (write CHP) + B (synthesize) + D (prove)

### C2. Brent-Kung accumulator in CAST-3 (5-7 days)
Port sky2-git/formal/Sky2c/BrentKungAccum/ to CAST-3:
- Write bk_accum.cast3 as a hierarchical design:
  - Interface for the GP cell (generate/propagate)
  - Generic GP cell process
  - Recursive tree composition via subcells (the parallel-prefix structure)
  - Top-level accumulator: receive data, compute prefix sum via tree, send result
- The CHP should express the tree structure naturally using
  parameterized generics and elaboration-time recursion
- Synthesize to SystemVerilog
- Extract both sides to Lean
- Prove the tree computes the correct prefix sum (port the 2-adic induction from sky2-git)

The question: does CHP make the Brent-Kung specification
cleaner than raw RTL? The parallel-prefix tree is a natural
fit for CHP's parallel composition and parameterized generics.
The answer matters for the project's thesis.

Agent: A (write CHP) + B (synthesize) + D (prove)

### C3. Compare proof efforts (2 days)
Write a comparison report:
- Lines of spec (CHP vs RTL)
- Lines of proof (CAST-3 path vs sky2-git extraction path)
- Proof techniques (same or different?)
- What CHP made easier, what it made harder
- Lessons for future designs

Agent: C (documentation)

## Part C-extra: Cryptographic cores (2-3 weeks, parallel with C)

Crypto algorithms exercise the system differently: multi-cycle
ring arithmetic, loop unrolling as a refinement step, and
commercially relevant output.

### Cx1. SHA-256 reference implementation (3-5 days)
Write a reference SHA-256 core in CAST-3:
- Interface: receive 512-bit message block, output 256-bit hash
- Module: the 64-round compression function, one round per cycle
- Uses bits[32] throughout (ring arithmetic IS the spec)
- Synthesize (dehandshaked: 64-cycle variable-latency, v/r at boundary)

### Cx2. SHA-256 optimized (loop unrolling) (3-5 days)
Write an optimized SHA-256:
- 2-way unrolled: 32 cycles instead of 64
- Use extends/replace: the optimized module extends the reference
- Prove the unrolled version refines the reference
- Each unrolling level is a transformation DAG edge

### Cx3. SHA-256 pipeline (2-3 days)
Compose multiple hash engines in a pipeline (for mining or
Merkle tree computation). Demonstrate the elastic composition:
hash engines connected by channels, with elastic buffers for
throughput.

### Cx4. Keccak/SHA-3 (optional, 5-7 days)
Same pattern, different algorithm. Keccak uses 64-bit lanes
and 24 rounds. The 1600-bit state is a 5×5 matrix of bits[64].
The specification is naturally expressed as ring arithmetic
on the matrix.

The crypto work demonstrates:
- Ring arithmetic where wrap-around IS the spec (not a bug)
- Loop unrolling as compositional refinement
- Multi-stage pipelining with elastic channels
- Commercially relevant proved-correct hardware

## Part C-extra-2: IEEE 754 floating-point converter (3-4 weeks)

The ultimate showcase for the generics system. A fully
parameterized floating-point format converter, proved correct
against the IEEE 754 standard, for ALL source and destination
precision combinations.

### Cx5. FP type library (2-3 days)
The generic interface fp(mbits, ebits) already exists in the
examples. Extend it with IEEE 754 specifics:
- Bias, emax, emin computed from ebits
- Special values: +Inf, -Inf, NaN, +0, -0, denormals
- Rounding modes: roundTiesToEven, roundTowardPositive, etc.
- Classification function (normal, denormal, zero, inf, nan)

### Cx6. Reference converter (3-5 days)
Write the reference implementation in CHP-3:
- Generic: FPConvert(Src : interface, Dst : interface)
- Unpack source to (sign, exponent, mantissa) triple
- Compute exact result in unbounded int arithmetic
- Round to destination precision (per rounding mode)
- Handle overflow → ±Inf, underflow → zero/denormal
- Handle NaN propagation
- Pack result

This is the SPEC — it uses unbounded int for intermediate
computation, so there are no overflow issues in the spec
itself. The spec IS the IEEE 754 rule.

### Cx7. Optimized converter (3-5 days)
Write the implementation in CHP-3:
- Same interface, same behavior, but uses bits[W] for
  intermediate computation
- Multi-cycle: unpack (1 cycle), shift (1 cycle), round (1 cycle),
  pack (1 cycle)
- Use extends/replace for optimization levels

### Cx8. IEEE 754 in Lean (5-7 days)
Express the IEEE 754 rounding rules in Lean:
- Exact real-number value of an FP representation
- Rounding function: real → FP representation
- Overflow/underflow rules
- NaN propagation rules
- These become the specification that the proof targets

### Cx9. Parametric proof (5-7 days)
Prove:
- For all Src precision (mbits_s, ebits_s)
- For all Dst precision (mbits_d, ebits_d)
- For all rounding modes
- For all input values
- The converter produces the correct IEEE 754 result

This is one theorem covering half→single, single→double,
double→half, bfloat16→single, and any custom precision
combination. It demonstrates the full power of the M3-style
generic parameterization: one proof, all instantiations.

### Cx10. Synthesize and verify (3-5 days)
- Synthesize the optimized converter (dehandshaked)
- Extract SV to Lean
- Prove RTL refines CHP
- Simulate in Verilator against a reference model

## Part D: Selection, Probes, and Parallel Composition (2-3 weeks)

### D1. Selection synthesis (3-5 days)
Extend synth-rtl.scm:
- Deterministic selection → if/else chain in RTL
- Probe-guarded selection → priority mux on valid signals
- Nondeterministic selection → arbiter (flag as requiring special treatment)

Agent: B

### D2. Parallel composition synthesis (3-5 days)
Extend synth-rtl.scm:
- Fork: assert valid on multiple outputs simultaneously
- Join: wait for all ready signals, with per-branch done tracking
- Test on processes with parallel sends

Agent: B

### D3. Proofs for selection and parallelism (5-7 days)
Extend the Lean proof framework:
- Selection refinement: guard evaluation, mux correctness
- Fork/join refinement: concurrent output delivery

Agent: D

## Part E: Integration and Real Design (1-2 weeks)

### E1. UART through the full pipeline (3-5 days)
The UART transmitter already exists in cast3/designs/.
Put it through the complete pipeline:
- Parse → elaborate → extract to Lean
- Synthesize (dehandshaked) → extract SV to Lean
- Prove RTL refines CHP
- Simulate in Verilator
- Report

This is the first real design through the full verified
pipeline.

Agent: A (drive) + B (synthesize) + D (prove)

### E2. CDB-3 population (2-3 days)
Populate the contract database from the GCD and Brent-Kung
designs. Each proof edge becomes a database edge with trust
level T3. Demonstrate the full trust-tracking story.

Agent: A (owns cdb-emit.scm)

### E3. Final status report and demo (2 days)
Updated status report covering all of Phase 2. A demo script
that runs the full pipeline on one design end-to-end.

Agent: B (status report) + C (demo script)

## Timeline

| Part | Duration | Dependencies |
|------|----------|-------------|
| A: Fix gaps | 1-2 weeks | None |
| B: Dehandshaking | 2-3 weeks | A1 (Lean build) |
| C: Port designs | 2-3 weeks | B1-B2 (dehandshaking) |
| D: Selection/parallel | 2-3 weeks | B1-B2 |
| E: Integration | 1-2 weeks | C1 or C2, D1 |

Parts B, C, D overlap. Total: **6-8 weeks** with 4 agents.

Critical path: A (fix gaps) → B (dehandshaking) → C (port GCD) → E (full demo).

## Success Criteria

Phase 2 is complete when:
1. All Lean proofs compile (zero sorry, zero errors)
2. The GCD machine goes from CHP source to proved synthesized RTL
3. The Brent-Kung accumulator is expressed in CHP with a
   parametric correctness proof
4. A comparison shows whether CHP makes these proofs easier
5. The UART transmitter goes through the full pipeline
6. The contract database is populated with real evidence
