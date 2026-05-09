# RTL Synthesis Status Report

## What Works

The per-statement FSM synthesizer (`synth-rtl.scm`) produces correct
IEEE 1800-2017 SystemVerilog for sequential CHP processes with:

- **recv/send** → elastic valid/ready handshake protocol
- **assign** → combinational next-value logic within a state
- **var-decl** → register pairs (`_r`/`_n`)
- **sel (deterministic selection)** → `if/else if` in `always_comb`
- **loop** → FSM back-edge to start state
- **skip, print, assert, ghost-\*** → dropped/collected for SVA
- **par (assignment-only)** → merged into single cycle

After fixes in this commit, the synthesizer handles the current
elaborator output format (`do`, `if`, `sequence`, `var1`, `integer`
type nodes, symbol identifiers).

### End-to-End Pipeline Verified

```
Buffer.cast3 → parse → elaborate → synth-process → Buffer.sv
```

Generated Buffer.sv: 2-state FSM (S0=recv, S1=send), elastic
protocol, `always_comb` + `always_ff`, active-low async reset.

### Existing Test Coverage

143 generated SystemVerilog modules in `cast3/tests/synth/`.
6 designs tested with marked-graph pipeline (4/6 produce valid SV).

## What Doesn't Work

| Gap | Reference | Status |
|-----|-----------|--------|
| par with communication | cast3-synthesis-plan.tex Phase C | Error: "fork/join deferred" |
| Function calls | cast3-synthesis-plan.tex | Placeholder `/* ?? */` |
| Probe (#channel) | cast3-synthesis-plan.tex | Not implemented |
| `nat-unbounded` types | marked-graph-real-design-results.md | Cannot infer width |
| `det-sel` with 50+ cases | marked-graph-real-design-results.md | MIPS Seq blocks |
| QDI/async synthesis | cast3-synthesis-plan.tex Phase E-F | Not started |

## Fixes in This Commit

1. **`do` loop tag**: The elaborator now emits `(do (if (#t body)))`
   instead of `(loop body)`. Added `do`/`nondet-do` to loop
   recognition in `find-loop-body` and `find-pre-loop`, with
   unwrapping of the `(if (#t ...))` guard wrapper.

2. **`sequence` tag**: Added alongside `seq` in `extract-seq` and
   `collect-vars`.

3. **`var1` tag**: The elaborator wraps var-decl in
   `(var1 (decl1 (id name) type init))`. Added extraction in
   `collect-vars`.

4. **`if`/`det-sel`/`nondet-if` tags**: Added as selection
   alternatives alongside `sel` in `extract-seq`.

5. **`integer` type format**: The elaborator emits
   `(integer #f #f W (lo hi))` instead of `(nat-type lo hi)`.
   Added handler in `type-width` that extracts W directly or
   computes from range.

6. **Symbol identifiers**: The parser now emits symbols for names.
   Added `symbol->string` at the SV emission boundary in `sv-ident`.

## Architecture

```
.cast3 → parse → elaborate → flat-design → synth-process → .sv
                                  ↓
                            marked-graph (experimental)
                                  ↓
                            ASAP schedule → retiming → .sv
```

Phase 1 (per-statement FSM) is the default path. Phase 2
(marked-graph) is controlled by `*synth-use-marked-graph*`.

## Next Steps

1. **Function call inlining**: The synthesizer needs inline
   expansion of procedure bodies (like the adapter's existing
   inliner) to handle designs with helper functions.

2. **Par with communication**: Fork/join synthesis requires
   splitting the FSM into concurrent sub-FSMs with rendezvous
   synchronization. See cast3-synthesis-plan.tex Phase C.

3. **Marked-graph selection**: Model deterministic selection as
   single transitions with worst-case latency. See
   marked-graph-ir-study.tex Section 4.3.

4. **Type width inference**: For `nat-unbounded`, infer width
   from usage context or require explicit annotation.
