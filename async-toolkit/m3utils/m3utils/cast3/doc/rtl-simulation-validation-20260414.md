# RTL Simulation Validation

**Date**: 2026-04-14
**Author**: Agent D
**Simulator**: Verilator 5.028 (2024-08-21)

## Simulation Results

### Marked-Graph Combinational SV

| Design | Test Vectors | Pass | Fail | Cycles | Result |
|--------|-------------|------|------|--------|--------|
| Buffer `*[L?x; R!x]` | 4 (42, 100, 255, 0) | 4 | 0 | 80ps | **PASS** |
| ALU `*[A?a; B?b; R!(a+b)]` | 4 (30, 155, 0, 0) | 4 | 0 | 80ps | **PASS** |

Both designs are combinational (no FSM, no clock edges needed for data transfer).
Test vectors verify:
- Buffer: pass-through correctness (L_data → R_data)
- ALU: addition (10+20=30), large values (100+55=155), truncation (255+1=0), zero (0+0=0)

### Per-Statement FSM SV (comparison)

| Design | Test Vectors | Pass | Fail | Result |
|--------|-------------|------|------|--------|
| Buffer FSM | 2 | 2 | 0 | **PASS** |

The FSM version requires multiple clock cycles per transfer (recv state → send state).
The testbench waits for valid/ready handshakes, confirming the state machine works correctly.

## Lint Results

### Marked-Graph Generated SV (all PASS)

| File | Lint |
|------|------|
| buf_mg.sv | **PASS** |
| alu_mg.sv | **PASS** |
| buf_fsm.sv | **PASS** |
| alu_fsm.sv | **PASS** |

### Existing Synth SV (tests/synth/)

| Result | Count |
|--------|-------|
| PASS | 58 |
| FAIL | 85 |
| Total | 143 |

The 85 failures are in older generated files from the per-statement
emitter. Common Verilator errors:
- Duplicate register declarations (known synthesis artifact)
- Missing default cases in `case` statements
- Unused signals
- Width mismatches

The marked-graph emitter's output is clean on Verilator because
it generates simpler SV (combinational for 1-cycle designs, no
state machine overhead).

## Key Findings

1. **First simulation of auto-generated SV**: both marked-graph
   combinational designs produce functionally correct output.

2. **Combinational buffer is correct**: L_data passes through
   to R_data in the same cycle, gated by valid/ready.

3. **ALU truncation is correct**: 255+1=0 (8-bit wrap) matches
   the CHP semantics for bits[8] assignment.

4. **The existing synth output has lint issues**: 85/143 files
   fail Verilator lint. These are from the older per-statement
   emitter and predate the marked-graph improvements.

5. **Verilator 5.028 confirmed working** as our SV validation tool.
