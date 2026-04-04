# csp/formal/

Mechanically verified Fulcrum CSP decomposition framework.
See `../doc/csp/decomposition-plan.tex` for the research plan.

## Status

**Phase 1 (CSP semantics in Lean 4):** Complete.  All definitions
compile with `lake build`; one `sorry` in `ForwardSim.soundness`
(deferred to Phase 2).

## Building

```
cd formal/
lake update      # fetch mathlib (first time only)
lake build       # type-check everything
```

Requires Lean 4.28.0 (`elan` will install it automatically from
`lean-toolchain`).

## Structure

```
formal/
  lean-toolchain          -- Lean 4.28.0 (matches Sky2c)
  lakefile.lean           -- Lake build configuration
  FulcrumCSP/
    Syntax.lean           -- Abstract syntax: Expr, Stmt, BinOp, UnOp
    Semantics.lean        -- CspVal typeclass, Store, eval, Action,
                             small-step Step relation, Steps (multi-step)
    LTS.lean              -- LTS structure, processLTS, product LTS
                             (CSP parallel composition), deadlock
    Trace.lean            -- ValidTrace, traces, observeChan, observe,
                             ObsEquiv (equivalence relation on traces)
    Simulation.lean       -- ForwardSim structure, compose (proved),
                             soundness (sorry), identity simulation
```

## Planned (Phase 2+)

```
  Transform/
    Reorder.lean          -- Certified: commutativity of independent stmts
    Project.lean          -- Certified/parameterized: projection
    SlackElastic.lean     -- Certified: slack elasticity (D-CHP)
    HSE.lean              -- Certified: handshake expansion (per protocol)
    PRS.lean              -- Certified: production rule extraction
  Catalog/
    DetReceiver.lean      -- Parameterized: deterministic-receiver slack
    SeqServer.lean        -- Parameterized: single-port sequential server
    LoopPipeline.lean     -- Parameterized: projection for loop pipelines
  Example/
    MIPS/
      Spec.lean           -- Sequential MIPS specification
      Decomp.lean         -- Decomposition witnesses
      AXI.lean            -- AXI bridge and protocol compliance
      EndToEnd.lean       -- Composed simulation: spec -> impl
```
