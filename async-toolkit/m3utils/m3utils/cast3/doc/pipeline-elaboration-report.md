# MiniMIPS Pipeline Elaboration Report

**Date**: 2026-04-10
**Branch**: cast3-agent-b

## Parse Results: 8/8 pass

| File | Lines | Parse |
|------|-------|-------|
| minimips_fetch.cast3 | 63 | PASS |
| minimips_decode.cast3 | 78 | PASS |
| minimips_execute.cast3 | 303 | PASS |
| minimips_memstage.cast3 | 70 | PASS |
| minimips_writeback.cast3 | 47 | PASS |
| minimips_regfile.cast3 | 46 | PASS |
| minimips_datamem.cast3 | 96 | PASS |
| minimips_pipeline_top.cast3 | 91 | PASS |

## Elaborate Results: 8/8 pass

### Individual modules: 7/7 OK

Each process module elaborates cleanly as a standalone file.
The elaborator produces a `(flat-design (process ...))` with
the CHP body fully resolved.

### Top-level with imports: OK (with symlinks)

The top-level `minimips_pipeline_top.cast3` imports 7 interfaces
(Fetch, Decode, Execute, MemStage, Writeback, RegFile, DataMem).
The elaborator's `interface-name->filename` converts PascalCase
to snake_case:

| Interface | Expected file |
|-----------|--------------|
| Fetch | fetch.cast3 |
| Decode | decode.cast3 |
| Execute | execute.cast3 |
| MemStage | mem_stage.cast3 |
| Writeback | writeback.cast3 |
| RegFile | reg_file.cast3 |
| DataMem | data_mem.cast3 |

Symlinks created in the pipeline directory to map these names
to the actual `minimips_*.cast3` files.

### Elaborated output structure

The elaborated `flat-design` contains:

- **32 channel declarations**: all pipeline, feedback, server
  channels with concrete types (bits[32], bits[5], bits[4], bits[1])
- **7 instance declarations**: each with resolved process-type
  ports from the imported interfaces
- **1 top-level process** (MiniMipsPipeline/T) with subcells block

### What works

- Multi-file import resolution via search path
- Port type resolution from imported interfaces to concrete types
- Channel type resolution in subcells
- Instance binding resolution

### What doesn't work (yet)

- **Subcell process expansion**: Pass 4.5 of the elaborator tries
  to find module declarations in the same file's decl list.  For
  imported modules, the CHP bodies are in separate files and aren't
  expanded into the flat-design.  The elaborated output has instance
  declarations but no CHP bodies for the subcell processes.

- **Multi-process interpreter**: To run the pipeline, the interpreter
  would need to:
  1. Elaborate each process file separately
  2. Extract CHP bodies from each flat-design
  3. Build sproc records with port-to-channel renaming
  4. Run the 7-process scheduler

  This is the same approach used by `run-harness.scm` for the
  3-process sequential MIPS harness (CPU + Loader + ResultSink),
  which already works.

### How close are we to running the pipeline?

**Architecture**: ready.  The `run-harness.scm` infrastructure
handles multi-process execution with channel renaming.  Extending
it from 3 to 7 processes is straightforward.

**Blocking issue**: the `interp-loop` nested-blocking fix
(make-loop-cont) is already in place.  The pipeline's cyclic
feedback (Writeback → Fetch) requires the scheduler to handle
blocked processes correctly — this should work with the existing
rendezvous matcher.

**Performance**: each MIPS instruction traverses 5 pipeline stages
+ 2 server processes, each requiring multiple channel rendezvous.
At ~170 eval-expr calls per stage per instruction, the pipeline
will be ~7x slower than the sequential MIPS.  trivial.hex (5
instructions) might take ~10 seconds.

**Estimated effort to run**: 1-2 hours to extend run-harness.scm
for 7 processes with hex loading into the Fetch process's imem
and data loading into DataMem's mem.
