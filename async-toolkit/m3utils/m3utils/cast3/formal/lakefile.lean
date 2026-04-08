import Lake
open Lake DSL

package cast3 where
  leanOptions := #[
    ⟨`autoImplicit, false⟩
  ]

@[default_target]
lean_lib Cast3 where
  roots := #[`Cast3.Basic, `Cast3.Syntax]

lean_lib Cast3Examples where
  roots := #[`Cast3.Examples.Buffer, `Cast3.Examples.Counter,
             `Cast3.Examples.Pipeline, `Cast3.Examples.FpConverter]

lean_lib Cast3Proofs where
  roots := #[`Cast3.Proofs.PipelineRefinement,
             `Cast3.Proofs.ElasticBuffer,
             `Cast3.Proofs.SlackElasticity]
