import Lake
open Lake DSL

require mathlib from git
  "https://github.com/leanprover-community/mathlib4"

package cast3 where
  leanOptions := #[
    ⟨`autoImplicit, false⟩
  ]

require mathlib from git
  "https://github.com/leanprover-community/mathlib4" @ "v4.16.0"

@[default_target]
lean_lib Cast3 where
  roots := #[`Cast3.Basic, `Cast3.Syntax, `Cast3.RTL]

lean_lib Cast3Examples where
  roots := #[`Cast3.Examples.AssumeGuarantee,
             `Cast3.Examples.BitOps,
             `Cast3.Examples.Branded,
             `Cast3.Examples.Buffer,
             `Cast3.Examples.ClockMod,
             `Cast3.Examples.CompletionDetect,
             `Cast3.Examples.Counter,
             `Cast3.Examples.DeepQualified,
             `Cast3.Examples.ElabFunction,
             `Cast3.Examples.EnumDecode,
             `Cast3.Examples.EnumRepr,
             `Cast3.Examples.Extends,
             `Cast3.Examples.External,
             `Cast3.Examples.FifoGeneric,
             `Cast3.Examples.FirmwareParam,
             `Cast3.Examples.FpConverter,
             `Cast3.Examples.FuncParam,
             `Cast3.Examples.GenericIntf,
             `Cast3.Examples.Ghost,
             `Cast3.Examples.GhostCounter,
             `Cast3.Examples.Hello,
             `Cast3.Examples.MergerTree,
             `Cast3.Examples.MultiExport,
             `Cast3.Examples.MultiReplace,
             `Cast3.Examples.NestedGeneric,
             `Cast3.Examples.PartialReveal,
             `Cast3.Examples.Pipeline,
             `Cast3.Examples.Prs,
             `Cast3.Examples.RecordChannel,
             `Cast3.Examples.Ring,
             `Cast3.Examples.SaturatingAdder,
             `Cast3.Examples.Sets,
             `Cast3.Examples.SubrangeOps,
             `Cast3.Examples.TwoStageProof,
             `Cast3.Examples.WchbPrs]

lean_lib Cast3RTLExamples where
  roots := #[`Cast3.RTL.Buffer, `Cast3.RTL.Counter, `Cast3.RTL.Stage]

lean_lib Cast3Generated where
  roots := #[`Cast3.Generated.Gcd_CHP, `Cast3.Generated.Gcd_RTL,
             `Cast3.Generated.Counter_CHP, `Cast3.Generated.Counter_RTL,
             `Cast3.Generated.Pipeline_s0_CHP, `Cast3.Generated.Pipeline_s0_RTL,
             `Cast3.Generated.Pipeline_s1_CHP, `Cast3.Generated.Pipeline_s1_RTL,
             `Cast3.Generated.Pipeline_Wiring, `Cast3.Generated.Pipeline_Hierarchy,
             `Cast3.Generated.SHA256Top_Wiring,
             `Cast3.Generated.SHA256Top_SHA256Compress_CHP,
             `Cast3.Generated.ConcreteCount_to_AbstractCount,
             `Cast3.Generated.gcd_abs,
             `Cast3.Generated.MipsSeq_Step,
             `Cast3.Generated.MipsPipe_Steps,
             `Cast3.Generated.FPAdd_Step,
             `Cast3.Generated.Decode_Step,
             `Cast3.Generated.MemStage_Step,
             `Cast3.Generated.Writeback_Step,
             `Cast3.Generated.FPAddPipe_Steps,
             `Cast3.Generated.FPMul_Step,
             `Cast3.Generated.MipsShared,
             `Cast3.Generated.FPMulPipe_Steps]
-- Note: Fetch_Step, Execute_Step, RegFile_Step, DataMem_Step excluded
-- due to extraction errors (imem reference, function application).
-- Re-add after B fixes extraction.

lean_lib Cast3Proofs where
  roots := #[`Cast3.Proofs.PipelineRefinement,
             `Cast3.Proofs.ElasticBuffer,
             `Cast3.Proofs.SlackElasticity,
             `Cast3.Proofs.NetworkSemantics,
             `Cast3.Proofs.BufferInsertion,
             `Cast3.Proofs.SlackElasticityReal,
             `Cast3.Proofs.Refinement,
             `Cast3.Proofs.BufferRefinement,
             `Cast3.Proofs.StageRefinement,
             `Cast3.Proofs.GCDRefinement,
             `Cast3.Proofs.SHA256Spec,
             `Cast3.Proofs.SHA256Refinement,
             `Cast3.Proofs.GaloisConnection,
             `Cast3.Proofs.BitwiseLib,
             `Cast3.Proofs.FPAddCorrectness,
             `Cast3.Proofs.MipsPipelineRefinement,
             `Cast3.Proofs.FPAddPipelineRefinement,
             `Cast3.Proofs.FPMulCorrectness,
             `Cast3.Proofs.FPMulPipelineRefinement,
             `Cast3.Proofs.CDCFifoCorrectness,
             `Cast3.Proofs.Transformations]
