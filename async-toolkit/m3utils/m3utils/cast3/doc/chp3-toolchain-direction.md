# Plan: CHP-3 Toolchain — Road to Production

## Context

The CHP-3 toolchain compiles hardware designs from CHP source to native simulation binaries. It has 618 passing type tests, a working MiniMIPS processor, and basic SV synthesis. But it can't yet handle real designs with records, generics, parallel composition, or probes in the synthesis path. The interpreter works but isn't formally connected to the compiler output.

**The work product is the toolchain, not any single design.** We use a RISC-V RV32IMF processor as the forcing function — it exercises every capability the toolchain needs. But each milestone is measured by what the toolchain gains, not by the processor itself.

## Living Document

This document controls the overall project direction. It is subject to amendment as we learn. The RISC-V design is modular — we can swap, extend, or replace components without changing the toolchain goals.

## Toolchain Capabilities — Current vs Target

| Capability | Current | Target |
|-----------|---------|--------|
| Parse CHP-3 | ✓ (618 tests) | ✓ |
| Elaborate (generics, imports, types) | ✓ | ✓ |
| Compile to simulation binary | ✓ (MiniMIPS) | ✓ (RISC-V + FPU + MMU) |
| Interpret CHP (golden model) | ✓ (178 tests) | ✓ (interp = compiled, proven) |
| Synthesize to SV (sequential) | ✓ (143 tests) | ✓ |
| Synthesize records to SV structs | ✗ | ✓ |
| Synthesize generics (instantiation) | ✗ | ✓ |
| Synthesize parallel composition | ✗ | ✓ (fork/join, subcells) |
| Synthesize probe-guarded selection | ✗ | ✓ |
| Multi-package library builds | Partial | ✓ (cast3_library works) |
| Lean extraction (structural) | ✓ (basic) | ✓ (full, per-module) |
| Lean refinement proofs | Partial (sorry) | ✓ (zero sorry) |
| Verilator/iverilog validation | ✗ | ✓ |
| FPGA target | ✗ | Stretch goal |

## 6-Month Milestones

### Month 1: Synthesis of Records and Generics

**Toolchain work:**
- Record types → SV packed structs in `synth-rtl.scm`
- Generic instantiation in synthesis driver (monomorphize before synthesis)
- Variable name format fix (3-line fix, documented)
- Multi-package build verification (cast3_library end-to-end)

**Demonstrated by:**
- New RISC-V type library (rvtypes) with record types and enum representations — synthesizes to SV structs
- RV32I sequential spec (rvcore-seq) compiles to simulation binary, runs test programs
- Existing FP pipeline designs (already generic) elaborate and begin synthesizing

**Toolchain exit criterion:** Any CHP-3 design using records and generics can synthesize to SV. Existing 143 SV tests still pass.

### Month 2: Compiled Simulation at Scale + Interpreter Consistency

**Toolchain work:**
- Compiled simulation infrastructure for multi-file designs (hex loader, memory model, I/O stubs)
- Interpreter ↔ compiled simulation differential testing framework
- Elaboration-time evaluation fully through interpreter (#93 convergence)
- External process mechanism for simulation models (FPU via M3 LONGREAL initially)

**Demonstrated by:**
- C programs (fibonacci, sort) compile and run on RV32IM simulation binary
- FPU attached as external process, F-extension instructions work
- Differential test: interpreter and compiled binary produce identical traces on all programs

**Toolchain exit criterion:** Any CHP-3 design can be compiled to a simulation binary that matches the interpreter output exactly. Framework exists to test this automatically.

### Month 3: Synthesis of Parallel Composition + Hierarchical SV

**Toolchain work:**
- Marked-graph IR → SV emission (roadmap Phase 3.1, currently "connected" but not default)
- Subcells → hierarchical SV modules with channel wiring (valid/ready)
- Fork/join parallel composition in SV emitter
- Automatic elastic protocol generation (back-pressure from CHP semantics)

**Demonstrated by:**
- RISC-V 5-stage pipeline (rvcore-pipe) as 5 processes connected by channels
- Each stage synthesizes independently; top-level wiring generates interconnect SV
- FPU as parallel pipeline process, channels carry operands/results

**Toolchain exit criterion:** Any CHP-3 design with subcells and parallel processes synthesizes to hierarchical SV with correct channel protocols.

### Month 4: Verilator Validation + Probe Synthesis

**Toolchain work:**
- Verilator integration: generated SV compiles and runs in Verilator
- SV testbench generation from CHP test harness
- Probe-guarded selection synthesis (#channel → combinational sensitivity)
- Complete remaining synthesis gaps (communication in selection guards, nat-unbounded width inference)

**Demonstrated by:**
- Full RV32IMF processor (with native CHP FPU) synthesizes to SV
- Verilator simulation matches CHP simulation on test programs
- MMU uses probes for TLB hit detection — compiles to combinational logic

**Toolchain exit criterion:** Generated SV is Verilator-clean and simulation-correct for designs with probes and multi-process communication.

### Month 5: Formal Verification Pipeline

**Toolchain work:**
- Lean extraction: per-module automatic extraction from CHP to Lean specs
- Refinement proof framework: sequential spec → pipeline decomposition
- Per-procedure proof extraction (shared procedures = shared Lean defs = refinement by rfl)
- Zero-sorry audit across all generated proofs
- CDB-3 contract database: link claims to evidence

**Demonstrated by:**
- Pipeline refines sequential spec (Lean proof, zero sorry)
- FPU meets IEEE 754 (Lean proof, zero sorry)
- MMU translates correctly (Lean proof, zero sorry)
- CDB-3 records all claims with machine-checked evidence

**Toolchain exit criterion:** Any CHP-3 design can be extracted to Lean and its refinement properties proved. The proof infrastructure is reusable, not one-off.

### Month 6: Polish, Performance, Documentation

**Toolchain work:**
- Performance optimization (compiled simulation speed)
- FPGA target integration (Yosys + nextpnr, stretch goal)
- User guide covering full flow: design → simulate → synthesize → verify
- Design report documenting methodology and results
- Compliance testing infrastructure (riscv-tests as example)
- End-to-end demo script

**Demonstrated by:**
- Dhrystone/CoreMark benchmarks running on RISC-V
- FPGA bitstream (stretch)
- Complete documentation
- Demo script: one command from CHP source to verified RTL

**Toolchain exit criterion:** A new user can write a CHP-3 design, compile it, simulate it, synthesize it, and verify it using documented tools.

## Modular Design Principle

The RISC-V is built as ~12 independent packages. Any of these can be:
- Replaced (swap RV32 for RV64, swap FPU implementation)
- Reused (rvtypes in a different processor, rvfpu in a coprocessor)
- Extended (add C extension, add D extension)
- Verified independently (each package has its own Lean proofs)

This modularity is a toolchain feature, not just a design choice. The build system (cast3_library/cast3_simulation) and the formal verification framework (per-module extraction) must support this.

## Core Principle: Do It Right

**The entire ethos is to do things right, and take the time and effort to do that.** The demonstrator goal (RISC-V) must never drive workarounds around a broken toolchain. If a design needs a feature the toolchain doesn't support, the answer is to fix the toolchain — not to restructure the design to avoid the missing feature, not to add a compatibility shim, not to hand-edit the generated output.

The quickest path to a demo is NOT the goal. The goal is a correct, complete, reusable toolchain. The RISC-V demonstrates that the toolchain works; it does not justify cutting corners to make the RISC-V work.

Concretely:
- If the synthesizer can't handle records → fix the synthesizer, don't flatten records
- If generics don't synthesize → fix generic synthesis, don't manually monomorphize
- If probes don't compile to SV → implement probe synthesis, don't replace probes with polling
- If the build system can't handle multi-package → fix the build system, don't put everything in one file
- If Lean extraction misses a construct → extend extraction, don't hand-write the Lean

Every shortcut becomes permanent debt. We own the toolchain — if it's broken, we fix it.

## What This Document Controls

- **Toolchain priorities:** synthesis blockers before new features
- **Quality bar:** every capability demonstrated with tests, not just "it compiles"
- **No shortcuts:** if the synthesizer can't handle a construct, fix the synthesizer
- **The RISC-V is a means, not an end:** if the toolchain needs something the RISC-V doesn't exercise, add a test design that does
- **Timeline is guidance, not a deadline:** if Month 1 takes 6 weeks because records need proper SV struct emission, that's the right call

## Files

- Toolchain: `elaborate/src/synth-rtl.scm`, `cast3c/src/cast3c-driver.scm`, `cast3c/src/setup.scm`
- Designs: `designs/riscv/` (new tree)
- Proofs: `formal/Cast3/` (extend existing)
- Docs: `doc/roadmap-to-production.tex` (update), `doc/rv32-design-report.tex` (new)
