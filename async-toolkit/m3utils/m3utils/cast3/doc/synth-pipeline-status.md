# Synthesis Pipeline Status (Phase 3.1)

**Date:** 2026-06-10

## Architecture

The synthesis pipeline has two paths:

### Path 1: Per-statement FSM (current default)

```
CHP process body → extract-states → (state ...) records → emit-sv-module → SV
```

This path walks the CHP AST statement-by-statement, creating one FSM
state per communication (recv/send) and accumulating assignments as
actions within each state.  Selections and loops are handled inline.

**Entry point:** `synth-process` (synth-rtl.scm line 657)
**Status:** Working.  Produces correct SV for all designs in `tests/synth/`.

### Path 2: Marked-graph scheduling (new)

```
CHP body → chp->marked-graph → mg-check-liveness → mg-schedule-asap
  → (optionally) mg-retime → emit-mg-sv-module → SV
```

**Entry point:** `synth-mg` (synth-rtl.scm line 1594)
**Status:** Pipeline connected as of this commit.

## What was done (Phase 3.1)

### 1. Statement recovery on MG transitions

Added `*mg-stmts*` — an alist mapping transition IDs to their original
CHP statements.  Populated during `chp-translate!` for `send`, `recv`,
`assign`, and `sel` transitions.  This lets `emit-mg-fsm` recover the
actual send values, recv variables, and assign expressions needed for
SV emission (previously only string labels like `"recv:L->x"` were
available).

**Files changed:** `marked-graph.scm` — added `mg-store-stmt!`,
`mg-get-stmt`, `mg-reset-stmts!`; modified `chp-translate!` to call
`mg-store-stmt!` on each data transition.

### 2. Proper `emit-mg-fsm` implementation

Replaced the 2-line stub that discarded the MG schedule and fell back
to `extract-states`.  The new implementation:
1. Iterates over `data-cycles` from the ASAP schedule
2. For each cycle, recovers the original CHP statements via `mg-get-stmt`
3. Classifies transitions as recv/send/assign/sel
4. Builds `(state name actions comm next)` records matching the format
   expected by `emit-sv-module`
5. Feeds the MG-derived states to `emit-sv-module` for SV emission

**File changed:** `synth-rtl.scm` — replaced `emit-mg-fsm` stub.

### 3. Pipeline status by component

| Component | File | Status |
|-----------|------|--------|
| CHP → Marked Graph | `marked-graph.scm:chp->marked-graph` | Working (seq, assign, send, recv, loop, sel, fork/join) |
| Liveness check | `marked-graph.scm:mg-check-liveness` | Working |
| ASAP scheduler | `marked-graph.scm:mg-schedule-asap` | Working |
| Compact scheduler | `marked-graph.scm:mg-schedule-compact` | Working |
| Retimer | `marked-graph.scm:mg-retime` | Working |
| Statement recovery | `marked-graph.scm:*mg-stmts*` | **New** — stores CHP stmts on transitions |
| Combinational emitter | `synth-rtl.scm:emit-mg-combinational` | Working (1-cycle passthrough) |
| Multi-cycle FSM emitter | `synth-rtl.scm:emit-mg-fsm` | **New** — converts MG schedule to FSM states |
| SV module emitter | `synth-rtl.scm:emit-sv-module` | Working (shared by both paths) |
| Pragma support | `marked-graph.scm` | Working (schedule_together, insert_skid, etc.) |
| Lean refinement | `synth-rtl.scm:emit-mg-lean-refinement` | Existing |

### 4. What the MG path handles now

- **Sequential processes:** recv → assign → send chains
- **Loops:** `*[ ... ]` with back-edge tokens
- **Selections:** `[ g -> S ]` as atomic transitions
- **Concurrent assigns:** independent consecutive assigns fork/join
- **Simple-if:** `#[ g -> S ]` as atomic transitions

### 5. What the MG path does NOT handle yet

- **Parallel composition within a loop body** (fork/join with multiple
  comm transitions) — the ASAP scheduler handles the independence
  analysis, but the FSM emitter assumes at most one comm per cycle
- **Nested selections with comm** — selections are currently atomic
  (single transition), so sends/recvs inside selection branches are
  not individually scheduled
- **Multiple simultaneous comms** — two recvs or two sends in the
  same cycle require elastic protocol changes (multi-port handshake)

## How to use the MG path

The MG path is NOT the default.  To use it, call `synth-mg` instead
of `synth-process`:

```scheme
(load "marked-graph.scm")
(load "synth-rtl.scm")
(synth-mg proc-sexp output-path target-clock-ns)
```

Where `target-clock-ns` is `#f` for ASAP scheduling or a positive
number for retiming.

## Next steps

1. **Integration test:** Run `synth-mg` on Buffer, Counter, GCD designs
   and compare output with reference SV from `tests/synth/`
2. **Driver integration:** Add `--mg` flag to verify-designs.sh
3. **Nested comm in sel:** Expand selection transitions into sub-FSMs
4. **Multi-comm states:** Handle two independent comms in the same cycle
5. **Acceptance:** Once MG path matches per-statement path on all
   existing designs, make it the default
