# FP Multiply Pipeline Synthesis Report

**Date**: 2026-04-14
**Author**: Agent D

## FP Multiply Sequential — Status

Source: `designs/fp/fp_mul.cast3`

**BLOCKED**: Parse failure at line 67. The `xor` keyword conflicts
with the parser — `var r_sign : bits[1] = a_sign xor b_sign;`
produces a syntax error. The fix is to use `^` operator instead
of the `xor` keyword.

This is a source-level issue, not a synthesis limitation.

## FP Multiply Pipeline — Status

Source: `designs/fp/pipeline/fp_mul_*.cast3` (6 files)

All 6 files parse OK:
- fp_mul_unpack.cast3
- fp_mul_multiply.cast3
- fp_mul_normalize.cast3
- fp_mul_round.cast3
- fp_mul_pack.cast3
- fp_mul_pipeline.cast3 (top-level wiring)

**BLOCKED**: Same as fadd pipeline — the pipeline stages import
`FPPipelineTypes` which has record-type declarations that
`build-interface-record` cannot handle.

## Full Marked-Graph + SV + Lean Pipeline Results

Tested on all 6 working designs with auto-Lean-refinement emission:

| Design | MG Cycles | SV | Lean | Lean Proof |
|--------|----------|-----|------|-----------|
| Buffer `*[L?x; R!x]` | 1 | 36 lines, combinational | **COMPILES** | `rfl` (0 sorry) |
| ALU `*[A?a; B?b; R!(a+b)]` | 1 | 36 lines, combinational | **COMPILES** | `rfl` (0 sorry) |
| Counter `*[Count!n; n:=n+1]` | 1 | 58 lines, FSM | ERRORS | send uses assigned var |
| FP Adder (290 lines) | 1 (T=20) | 36 lines, combinational | ERRORS | multi-output vars |
| Fetch (MiniMIPS) | 2 | 106 lines, FSM | **COMPILES** | placeholder (multi-cycle) |
| MIPS Seq (full CPU) | 2 | 213 lines, FSM | ERRORS | type mismatch on tuple |

### Lean Compilation Successes (3/6)

**Buffer**: `def chpStep (L_data : Nat) : Nat := L_data` — proof by `rfl`.

**ALU**: `def chpStep (A_data B_data : Nat) : Nat := (A_data + B_data)` — proof by `rfl`.

**Fetch**: Multi-cycle placeholder — compiles with `True` theorem (to be filled in).

### Lean Compilation Failures (3/6)

**Counter**: The send expression `Count!n` uses `n` which is an assigned variable
(`n := n + 1`), not a recv variable. The Lean emitter only substitutes recv variables
with `port_data`; it doesn't track assignments. Fix: extend `collect-recv-substs-lean`
to also track assignments in the CHP body.

**FP Adder**: Multiple output ports (`Result`, `Flags`) where the send expressions
use intermediate assigned variables. Same root cause as Counter.

**MIPS Seq**: Multi-output tuple type `(Nat × Nat)` doesn't match the expected
`OfNat` synthesis. The Lean emitter needs to handle multiple output ports with
proper tuple construction.

## Key Findings

1. **The end-to-end pipeline works** for simple designs (Buffer, ALU): CHP → marked
   graph → schedule → retime → SV + Lean proof → `lake env lean` COMPILES → 0 sorry.

2. **3 Lean gaps identified** for more complex designs:
   - Assignment tracking in send expressions
   - Multi-output port tuple construction
   - These are Lean-emitter issues, not synthesis or marked-graph issues

3. **Both FP pipelines blocked** on record-type elaboration — shared issue #48.

4. **FP multiply also blocked** on `xor` keyword parse — trivial source fix needed.

## Summary Table

| Design Category | Parse | Elaborate | MG Analysis | SV Emit | Lean Proof |
|----------------|-------|-----------|-------------|---------|-----------|
| Simple (buf/alu) | ✓ | ✓ | ✓ | ✓ | ✓ (0 sorry) |
| Medium (counter) | ✓ | ✓ | ✓ | ✓ | ✗ (assign gap) |
| Complex (fadd) | ✓ | ✓ | ✓ | ✓ | ✗ (multi-out gap) |
| Pipeline (fadd) | ✓ | ✗ | — | — | — |
| Pipeline (fmul) | ✓ | ✗ | — | — | — |
| Full CPU (mips) | ✓ | ✓ | ✓ | ✓ | ✗ (tuple gap) |
