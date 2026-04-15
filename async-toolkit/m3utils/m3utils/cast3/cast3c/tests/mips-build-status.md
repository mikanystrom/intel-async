# MIPS M3 Build & Run Status

**Date:** April 15, 2026
**Agent:** D

## Build Pipeline: PASS

| Step | Status | Details |
|------|--------|---------|
| Parse (cast3fe) | PASS | 434-line S-expression |
| Function inlining | PASS | 5 procedures inlined at call sites |
| Record registration | PASS | 3 record types (rtype/itype/jtype_fields) |
| Adapter + pack/unpack | PASS | Expanded to bit operations |
| compile! (9 passes) | PASS | All passes complete |
| do-m3! (codegen) | PASS | 1.9MB M3 process module |
| cm3 build | PASS | 2.3MB simulation binary |
| Simulation | **RUNS** | 3 processes communicate via channels |

## Hex Test Execution

`run-mips-hex.sh` builds a 3-process simulation:
- Loader (instruction memory server with embedded hex data)
- MipsSeq (compiled MIPS R3000)
- ResultSink (prints syscall outputs)

The simulation runs but produces incorrect output for `trivial.hex`.
Expected: `42`. Actual: repeated `0x0` then abort.

**Root cause (suspected):** Loader array initialization may not complete
before MIPS begins fetching, or the embedded hex data constants don't
reach the array correctly through the compiled code.

## What's Working

- Full cast3c pipeline: parse → inline → adapt → compile → codegen → cm3
- Multi-process CSP simulation: channels, scheduling, concurrent execution
- Channel communication: LoadAddr/LoadData/Result rendezvous works

## What Needs Debugging

1. Verify Loader imem array initialization completes before first fetch
2. Verify `imem[addr >> 2]` produces correct instruction words
3. May need to use a Modula-3 Loader instead of a compiled CHP-3 one
