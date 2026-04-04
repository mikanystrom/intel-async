# csp/formal/

Mechanically verified Fulcrum CSP decomposition framework.
See `../doc/csp/decomposition-plan.pdf` for the research plan.

## Structure (planned)

```
formal/
  lakefile.lean          -- Lean 4 build configuration
  FulcrumCSP/
    Syntax.lean          -- Fulcrum CSP abstract syntax (Layer 1)
    Semantics.lean       -- Small-step operational semantics
    LTS.lean             -- LTS extraction from semantics
    Trace.lean           -- Trace and observation definitions
    Simulation.lean      -- Forward simulation framework
  Transform/
    Reorder.lean         -- Certified: commutativity of independent stmts
    Project.lean         -- Certified/parameterized: projection
    SlackElastic.lean    -- Certified: slack elasticity (D-CHP)
    HSE.lean             -- Certified: handshake expansion (per protocol)
    PRS.lean             -- Certified: production rule extraction
  Catalog/
    DetReceiver.lean     -- Parameterized: deterministic-receiver slack
    SeqServer.lean       -- Parameterized: single-port sequential server
    LoopPipeline.lean    -- Parameterized: projection for loop pipelines
  Example/
    MIPS/
      Spec.lean          -- Sequential MIPS specification
      Decomp.lean        -- Decomposition witnesses
      AXI.lean           -- AXI bridge and protocol compliance
      EndToEnd.lean      -- Composed simulation: spec -> impl
```
