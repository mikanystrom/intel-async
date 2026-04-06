import Lake
open Lake DSL

package fulcrumCSP where
  leanOptions := #[⟨`autoImplicit, false⟩]

require "leanprover-community" / "mathlib" @ git "v4.28.0"

@[default_target]
lean_lib FulcrumCSP where
  srcDir := "."
  roots := #[`FulcrumCSP.Syntax,
             `FulcrumCSP.Semantics,
             `FulcrumCSP.LTS,
             `FulcrumCSP.Trace,
             `FulcrumCSP.Simulation,
             `FulcrumCSP.Transform.Reorder,
             `FulcrumCSP.Transform.Project,
             `FulcrumCSP.Examples.ReorderSends]
