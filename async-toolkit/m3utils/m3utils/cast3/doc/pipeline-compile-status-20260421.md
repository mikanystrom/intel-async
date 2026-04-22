# Pipeline Compilation Status — 2026-04-21

## Goal

Compile MiniMipsPipeline.cast3 (7-process MIPS pipeline) through the
full cast3c pipeline and run it on trivial.hex producing `42[exit]`.

## What Works

1. **Parsing**: All 8 pipeline .cast3 files parse successfully.
2. **Elaboration**: Produces 15 processes (7 module-level + 7 instance
   copies + 1 top-level with subcells). Takes ~5 seconds.
3. **Topology extraction infrastructure**: `cast3c-topology.scm` (755 lines)
   has the data structures and M3 code generation for multi-process
   designs.
4. **Single-process cspc compilation**: Works for MipsSeq (7/7 e2e_mips).
5. **Interpreter multi-process**: `interp.scm` has `run-multi-process`
   with channel rendezvous and deadlock detection.

## What's Blocking

### 1. Instance type expression mismatch

The elaborator produces instance types like:
```scheme
(process "fetch" "T" (ports ...) (chp ...))
```

The topology extractor's `cast3c-instance-proc-name` expects:
```scheme
(instance "fetch" (qualified-type "Fetch" "T") (bindings ...))
```

But the flat-design has no explicit `(instance ...)` nodes — the
instances are expanded into separate `(process ...)` entries by the
elaborator. The topology must be reconstructed from the original
subcells block.

### 2. Subcells not in flat-design

The flat-design format expands subcells into separate processes.
But the topology information (which channel connects to which port
of which instance) is LOST during this expansion. The topology
generator needs the ORIGINAL subcells block, which is only in the
top-level process.

### 3. Process body compilation

Each of the 7 leaf processes must compile through cspc's 9-pass
pipeline. This requires:
- CHP-3 to cspc adapter conversion of each process body
- cspc's `compile!` on the adapted body
- M3 code generation for each process module

The single-process path (cast3c-compile-sexp!) works for MipsSeq
but hasn't been tested on the pipeline's individual processes
(Fetch, Decode, Execute, etc.) which use multi-value channel
operations and different port configurations.

### 4. Top-level M3 module generation

`cast3c-emit-toplevel-m3` generates the M3 module that wires
everything together. It needs:
- Channel instantiation (40+ channels with correct widths)
- Process instantiation (7 instances)
- Port binding (mapping channels to ports)
- Scheduler integration (Scheduler.SchedulingLoop)
- Main program entry point

### 5. cm3 build integration

After M3 code generation, `cm3 -override` must compile and link:
- 7 process modules
- 1 top-level module
- Channel/scheduler runtime libraries
- Hex file loader (for instruction memory)

## Estimated Work

| Item | Effort | Dependencies |
|------|--------|-------------|
| Fix topology extraction | 2-4 hours | None |
| Test individual process compilation | 4-8 hours | Topology fix |
| Fix adapter for pipeline-specific patterns | 4-8 hours | Process compilation |
| Top-level M3 generation | 2-4 hours | All above |
| cm3 build integration | 2-4 hours | M3 generation |
| Hex loader integration | 1-2 hours | Build working |
| **Total** | **15-30 hours** | Sequential |

## Alternative: Interpreter Path

The interpreter already runs the sequential MIPS model (MipsSeq)
on all 7 hex tests. The multi-process interpreter could potentially
run the pipeline design WITHOUT cspc compilation:

1. Elaborate MiniMipsPipeline.cast3 (works)
2. Load flat-design into interpreter
3. `run-multi-process` schedules all 7 processes
4. Channel rendezvous handles communication
5. Hex file loading via inject-hex-load

This bypasses cspc entirely and could be done in ~4 hours, but
it's an INTERPRETER execution, not a compiled M3 binary.

## Recommendation

Start with the interpreter path to prove the pipeline design is
correct, then tackle cspc compilation as a separate multi-day task.
