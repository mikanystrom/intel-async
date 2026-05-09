# CAST-3 Document Catalog

340 documents indexed. Generated 2026-05-08.

## Key Documents — Read These First

| # | File | What It Is |
|---|------|------------|
| 1 | `cast3-manual.tex` | **Language reference manual** — the authority on CHP-3 syntax and semantics |
| 2 | `coding-practices.tex` | **Mandatory coding rules** — abstraction boundaries, fail-fast, style |
| 3 | `cast3-grammar.md` | **Grammar specification** — every production rule |
| 4 | `cast-redesign.tex` | **Architecture rationale** — why CAST-3/CHP-3/CDB-3 exist |
| 5 | `cast3-examples.tex` | **Examples booklet** — real patterns in the language |
| 6 | `cast3-tutorial.tex` | **Step-by-step tutorial** — for new developers |
| 7 | `cast3-build-system.tex` | **Build system** — CM3 integration, m3makefiles |
| 8 | `cspc-internals.tex` | **Compiler internals** — cspc's 9-pass pipeline |
| 9 | `chp-transformation-catalog.tex` | **Transformation handbook** — semantics-preserving rewrites |
| 10 | `enum-set-implementation.tex` | **Type system** — enums, sets, representations |
| 11 | `parameter-passing-report.tex` | **Parameter modes** — -, +, +- semantics and codegen |
| 12 | `adapter-elimination-plan-v2.tex` | **Current architecture plan** — elaborator emits cspc format |

---

## SPECIFICATION

These documents are **law**. They define what the language IS,
how code must be written, and what the tools must accept.

| File | Title | Date | Summary |
|------|-------|------|---------|
| `cast3-manual.tex` | The CAST-3 and CHP-3 Languages | Apr 27 | 21-chapter language reference manual |
| `cast3-grammar.md` | CAST-3 / CHP-3 Grammar Specification | — | Every production rule |
| `coding-practices.tex` | Coding Practices for CAST-3 / CHP-3 / cspc | May 4 | Mandatory: abstraction, fail-fast, style |
| `chp-style-guide.tex` | CHP-3 Coding Style Guide | Apr 14 | Naming, formatting, idiom conventions |
| `enum-set-implementation.tex` | Integer Subranges, Enumerations, Representations, Sets | Apr 30 | Type system: enums, sets, encoding |
| `parameter-passing-report.tex` | Parameter Passing Modes in CHP-3 | Apr 27 | -, +, +- semantics and M3 mapping |
| `type-mapping.tex` | CHP-3 to cspc Type Mapping | May 1 | How CHP-3 types map to cspc types |
| `cast3-examples.tex` | CAST-3 and CHP-3 by Example | Apr 12 | Worked examples of real patterns |
| `cast3-tutorial.tex` | CAST-3 and CHP-3 Tutorial | Apr 12 | Step-by-step guide for new users |
| `cast3-user-guide.tex` | CAST-3 / CHP-3 User Guide | Apr 30 | How to write, build, and test designs |
| `delta-enum-scoped-values.md` | LRM Delta: Enum Values Scoped to Type | May 1 | Scoped enumeration values |
| `delta-return-value-consumed.md` | LRM Delta: Return Values Must Be Consumed | Apr 30 | Issue #6 |
| `delta-type-covariance.md` | LRM Delta: Array/Record Assignment Covariance | May 1 | Covariance rules |
| `manual-delta-procedures-blocks.md` | LRM Delta: Procedures and Blocks | Apr 17 | Procedure semantics |
| `manual-delta-interfaces-modules.md` | LRM Delta: Interfaces, Modules, Generics | Apr 17 | Module system |
| `manual-delta-shared-variables.md` | LRM Delta: Shared Variables | Apr 17 | Replacing straps |
| `manual-delta-strings.md` | LRM Delta: Strings | Apr 17 | String type |
| `manual-delta-subtype.md` | LRM Delta: Subtype Relationship | Apr 17 | Subtype rules |
| `manual-delta-chapter-reorg.md` | LRM Delta: Chapter Reorganization | Apr 18 | CHP chapter reorg |
| `manual-delta-external-process.md` | LRM Delta: External Processes | Apr 18 | External process FFI |
| `manual-delta-m3-interop.md` | LRM Delta: M3 Interoperability | Apr 18 | Appendix on M3 interop |
| `manual-delta-cast-runtime.md` | LRM Delta: Cast* Runtime Interfaces | Apr 18 | Runtime interface docs |
| `manual-delta-derived-interface.md` | LRM Delta: Derived Interfaces | Apr 19 | Generic instantiation |
| `manual-delta-new-syntax.md` | LRM Delta: `new` as a Function | Apr 22 | new() syntax |
| `manual-delta-paren-replication.md` | LRM Delta: Parenthesized Replication | Apr 20 | Replication syntax |
| `manual-delta-type-inference.md` | LRM Delta: Type Inference | Apr 20 | Type inference from init |
| `manual-delta-bnf-missing.md` | LRM Delta: BNF Missing Productions | Apr 19 | BNF completeness |
| `manual-delta-terminology-forms-bnf.md` | LRM Delta: Terminology and BNF Gaps | Apr 19 | Terminology updates |
| `manual-blocking-delta.md` | LRM Delta: Blocking Operations | Apr 28 | Procedure restrictions |
| `lrm-delta-channel-struct-packing.md` | LRM Delta: Channel Struct Packing | — | Packing rules |
| `lrm-delta-channel-type-rules.md` | LRM Delta: Channel Port Type Rules | — | Type rules |
| `lrm-delta-structural-identity.md` | LRM Delta: Structural Type Identity | — | Type equivalence |
| `lrm-mixed-replicated-guards.md` | LRM Delta: Mixed Replicated Guards | — | Issue #71 |
| `manual-proposed-constructors.md` | Proposed: Record/Array Constructors | — | Proposed LRM addition |
| `manual-proposed-edits-compilation-unit.md` | Proposed: Compilation Unit Convention | — | Proposed edits |
| `chp3-channel-types.tex` | Typed Channels for CHP-3 | May 7 | Channel type design and rules |
| `channel-types-proposal.tex` | Channel Data Type Support | May 3 | Proposal for typed channels (#31) |

## DESIGN

Architecture decisions and plans that are **current** and affect
how the system is built. These are lasting documents.

| File | Title | Date | Summary |
|------|-------|------|---------|
| `cast-redesign.tex` | CAST-3, CHP-3, and CDB-3 Co-Design | Apr 12 | Architecture rationale and design choices |
| `cast3-build-system.tex` | The CAST-3 Build System | Apr 24 | CM3 integration, cast3.tmpl, m3makefiles |
| `cast3-lean-extraction.tex` | Lean Extraction: Design and Architecture | Apr 26 | CHP-3 to Lean 4 extraction strategy |
| `adapter-elimination-plan-v2.tex` | Adapter Elimination Plan (v2) | May 5 | Elaborator emits cspc-format directly |
| `cast3-synthesis.tex` | Synthesis to Synchronous RTL | Apr 2026 | Elastic channel synthesis strategy |
| `cast3-synthesis-plan.tex` | Synthesis-to-RTL Pipeline Plan | Apr 13 | RTL synthesis architecture |
| `cast3-pipeline-decomposition.tex` | Decomposing MipsSeq into Multi-Process | Apr 25 | Multi-process CHP decomposition |
| `nested-procedures-plan.tex` | Nested Procedures with Captured Variables | May 2 | Static link / display design |
| `multi-file-elaboration-plan.tex` | Multi-File Elaboration Plan | Apr 12 | Import resolution and demand-loading |
| `multi-level-representation-plan.tex` | Multi-Level Representation | Apr 10 | Abstraction level management |
| `cast3i-artifact-plan.tex` | The .cast3i Artifact Format | May 6 | Pre-compiled interface format |
| `port-refinement-design.tex` | Port Refinement in CHP-3 | Apr 17 | First-class port type design |
| `channel-refinement-issue.tex` | Channel-Structure Refinement | Apr 10 | When channels change during refinement |
| `regression-infrastructure-plan.tex` | Regression Testing Infrastructure | May 6 | Unified test orchestration design |
| `channel-implementation-plan.md` | Channel Implementation Plan | — | Typed channel generic steps |
| `mipsseq-redesign.md` | MipsSeq Redesign | — | Process body redesign spec |
| `stack-allocated-mpz.tex` | Stack-Allocated Mpz for CHP-3 Codegen | May 5 | MpzStack for scratch variables |

## IMPLEMENTATION

How specific features are implemented. Compiler internals,
codegen details, lasting technical documentation.

| File | Title | Date | Summary |
|------|-------|------|---------|
| `cspc-internals.tex` | cspc Compiler: Internals and Architecture | Apr 14 | 9-pass pipeline architecture |
| `cast3-compiler-architecture.tex` | CHP-3 Compiler Architecture | Apr 14 | Porting cspc for CHP-3 |
| `cspc-feature-inventory.tex` | cspc Feature Inventory | Apr 14 | Module-by-module analysis |
| `chp3-compiler-reuse.tex` | CHP-3 Compiler: Reuse Analysis | Apr 14 | What to reuse from cspc |
| `debugger-manual.tex` | CHP-3 Interpreter Debugger Manual | Apr 28 | Debugger user manual |
| `mpz-scratch-investigation.tex` | Caller-Managed Mpz Scratch Variables | May 3 | Issue #43: scratch variable management |
| `recursive-procedure-investigation.md` | Recursive Procedure Naming (#69) | May 6 | Return-value VAR shadows PROCEDURE name |
| `issue-56-study.md` | Nested Codegen Failures (#56) | May 6 | 291 test failures, 6 root causes |
| `interpreter-integration.md` | Interpreter Build Integration (#29) | May 6 | cast3interp build status and blockers |
| `multi-version-procedures.md` | Multi-Version Procedure Compilation | — | Issue #47 Mpz elimination |
| `replicated-guards-study.md` | Replicated Guard Handling | — | Issue #62 status |
| `warnings-study.md` | Compiler Warnings Study | May 6 | Issue #51 analysis |
| `cspc-globals-classification.md` | cspc Global State Variables | — | Mutable global classification |

## REFERENCE

External references, literature surveys, methodology,
transformation theory. Lasting scholarly value.

| File | Title | Date | Summary |
|------|-------|------|---------|
| `chp-transformation-catalog.tex` | CHP Transformation Handbook | Apr 19 | Semantics-preserving transformations |
| `chp-transformation-proofs.tex` | Proof Methods for CHP Transformations | Apr 12 | Proof techniques |
| `chp-transformation-soundness.tex` | Soundness Conditions | Apr 10 | Transformation correctness conditions |
| `chp-transformations-unified.tex` | Unified Catalog | Apr 12 | Combined transformation reference |
| `transformation-literature-review.tex` | CHP Transformation Methods: Literature Survey | Apr 12 | Foundational work survey |
| `unified-pipeline-transformations.tex` | DDD, Retiming, Marked Graph | Apr 13 | Pipeline transformation unification |
| `cdc-deep-dive.tex` | Clock Domain Crossing | Apr 14 | Metastability, MTBF, axioms |
| `multiphase-clocking-research.tex` | Multi-Phase Clocked Latch Design | Apr 12 | Synthesis target research |
| `study-fp-proofs.tex` | IEEE 754 FP Correctness in Lean 4 | Apr 22 | FP proof literature survey |
| `fp-verification-report.tex` | FP Verification in CHP-3 | Apr 23 | From design bugs to proofs |
| `cast3-formal-report.tex` | Formal Verification in CAST-3 | Apr 12 | Machine-checked proofs overview |
| `comparative-study.tex` | CHP-3 vs ACT, FCAST | Apr 10 | Comparative study |
| `cast3-comparison.tex` | CHP-3 vs Direct-RTL Verification | Apr 12 | Verification approach comparison |
| `fp-unit-feasibility.tex` | IEEE 754 FP Unit Feasibility | Apr 12 | FP parameterization study |
| `fcsp-chp3-sync-comparison.tex` | FCSP vs CHP-3 Synchronization | Apr 14 | Detailed primitive comparison |
| `fp-comparative-study.tex` | Synthesized FP vs Open-Source | Apr 14 | Area/performance comparison |
| `fadd-decomposition-example.tex` | FP Adder Pipeline Decomposition | Apr 15 | Worked decomposition example |
| `ghost-language-types-study.tex` | Higher-Level Data Types for Ghost Language | Apr 12 | Ghost type system study |
| `hse-reshuffling-vs-synchronous.tex` | Synchronous Pipeline Control | Apr 12 | CHP-to-RTL timing |
| `marked-graph-ir-study.tex` | Marked-Graph IR for CHP-to-RTL | Apr 13 | IR design for synthesis |
| `multi-level-design-study.tex` | Multi-Level Representation Study | Apr 12 | Abstraction levels |
| `agent-orchestration-report.tex` | Multi-Agent AI Orchestration | Apr 9 | Lessons from multi-agent development |
| `agent-prompting-lessons.tex` | Agent Prompting: Lessons Learned | Apr 29 | Observations from procedure compilation |
| `README.md` | Reference Library | — | Papers and books for transformation catalog |
| `glasser-summary.md` | Glasser & Dobberpuhl Clocking Summary | — | VLSI clocking book summary |
| `multiphase-references.md` | Multi-Phase Clocking References | Apr 10 | Reference list |

## TEST

Test infrastructure design and test plans (lasting).
Individual test result reports are EPHEMERAL.

| File | Title | Date | Summary |
|------|-------|------|---------|
| `regression-infrastructure-plan.tex` | Regression Testing Infrastructure | May 6 | Unified test orchestration design |
| `type-test-failure-taxonomy.tex` | Type Test Failure Taxonomy | May 1 | Analysis of 1139 test failures |

## EPHEMERAL

Status reports, investigation notes, debugging sessions,
one-off audits, progress updates. Useful at the time but
describe a moment, not a lasting decision.

### Status Reports

| File | Title | Date | Summary |
|------|-------|------|---------|
| `cast3-status-report.tex` | Project Status Report | Apr 8 | 4-agent parallel implementation |
| `cast3-status-20260410.tex` | Status Report | Apr 10 | Project status |
| `cast3-status-20260411.tex` | Status Report | Apr 11 | Project status |
| `cast3-status-20260413.tex` | Status Report | Apr 13 | Project status |
| `cast3-status-20260413-evening.tex` | Status — Evening Edition | Apr 13 | Evening update |
| `cast3c-status-20260417.tex` | Compiler Status | Apr 17 | Comprehensive compiler report |
| `sprint-report-20260414.tex` | Sprint Report Apr 11-14 | Apr 14 | 4-day sprint summary |
| `cast3c-final-report.tex` | cast3c Compiler Status Report | Apr 16 | Ground truth snapshot |
| `minimips-port-report.tex` | MiniMIPS Port Report | Apr 15 | E2E verification milestone |
| `executive-summary.md` | Executive Summary | Apr 8 | Status from validation reports |
| `implementation-plan-sprint2.tex` | Sprint 2 Language Changes | Apr 27 | Sprint 2 scope |
| `cast3-phase2-plan.md` | Phase 2 Project Plan | — | Phase 2 planning |

### Investigations and Audits

| File | Title | Date | Summary |
|------|-------|------|---------|
| `build-system-audit.tex` | Build System Audit | Apr 28 | Package-by-package comparison |
| `semantic-checking-audit.tex` | Semantic Error Checking Audit | Apr 12 | Semantic check audit |
| `code-quality-audit.tex` | Code Quality Audit: Scheme Codebase | May 5 | Code quality analysis |
| `sign-ext-bug-report.tex` | Sign Extension Failure | Apr 16 | Root cause analysis |
| `compiler-backend-opens-20260421.tex` | Compiler Back-End: Open Items | Apr 21 | Known gaps |
| `bits32-gmp-investigation.md` | bits[32] Uses GMP Investigation | Apr 26 | GMP vs native int |
| `phase5-lifting-removal.md` | Lifting Pass Removal | May 6 | Dead code investigation |
| `mode-isolation-audit.md` | Mode Isolation Audit | Apr 16 | cspc shared file audit |
| `semantic-errors-audit.md` | Semantic Errors Audit | Apr 26 | FATAL error enforcement |
| `investigate-generics-20260419.md` | Generic Instantiation Paths | Apr 19 | Three implementations |
| `interp-performance-report.tex` | Interpreter Performance | Apr 26 | Profiling results |
| `interpreter-debugger-proposal.tex` | Debugger Proposal | Apr 28 | Feature design |

### Test Results and Baselines

| File | Title | Date | Summary |
|------|-------|------|---------|
| `test-results-20260505.md` | E2E Test Results | May 5 | PASS/FAIL/COMPILE-ERROR |
| `full-test-report-20260505.md` | Full Type Test Report | May 5 | Type test results |
| `test-baseline-20260502.md` | Type System Test Baseline | May 5 | Baseline snapshot |
| `validation-report.md` | Validation Report | Apr 9 | Post-merge validation |
| `ground-truth-20260416b.md` | Ground Truth Re-run | Apr 16 | Baseline after merge |
| `test-coverage-20260414.md` | Test Coverage Report | Apr 14 | Coverage audit |
| `test-coverage-report-B.md` | Comprehensive Coverage | Apr 21 | Full breakdown |
| `test-curation-20260421.md` | Test Curation Report | Apr 21 | Category inventory |
| `test-sweep-20260418.md` | Test Sweep | Apr 18 | Metric counts |
| `compiler-stress-test-20260421.md` | Compiler Stress Test | Apr 21 | 987 files tested |
| `comprehensive-regression-20260413.md` | Comprehensive Regression | Apr 13 | Full regression |
| `interpreter-test-results-2026-04-10.md` | Interpreter Test Results | Apr 10 | run-interp-tests.sh |
| `negative-semantic-tests-20260419.md` | Negative Semantic Tests | Apr 19 | 14 violation tests |
| `fadd-test-results-20260413.md` | fadd Test Results | Apr 13 | FP test vectors |
| `e2e-batch-20260418.md` | E2E Batch Test | Apr 18 | Pipeline batch |

### Build and Compilation Reports

| File | Title | Date | Summary |
|------|-------|------|---------|
| `build-report-20260411.md` | Front-End Build Report | Apr 11 | Build verification |
| `build-report-2-20260411.md` | Front-End Build Report 2 | Apr 11 | Second build report |
| `build-status-20260418.md` | Build Status Report | Apr 18 | ARM64 Darwin build |
| `cleanup-report-20260411.md` | Cleanup Report | Apr 11 | Recovery audit |
| `recovery-cleanup-20260411.md` | Housekeeping Audit | Apr 11 | Post-recovery |
| `compile-path-audit-20260420.md` | Compiler Path Audit | Apr 20 | Pipeline audit |
| `compiler-review-20260415.md` | Compiler Phase A Review | Apr 15 | Adapter/driver review |
| `mips-compile-test-20260420.md` | MIPS Compilation Test | Apr 20 | 23/23 files pass |
| `mips-e2e-20260418.md` | MIPS End-to-End | Apr 18 | Full pipeline test |
| `mips-pipeline-test-report.md` | MIPS Pipeline Test | Apr 21 | Multi-process config |

### Parser and Grammar Snapshots

| File | Title | Date | Summary |
|------|-------|------|---------|
| `parse-audit-20260415.md` | Parse Audit | Apr 15 | cast3fe audit |
| `parser-baseline-20260418.md` | Parser Baseline | Apr 18 | Rebuild test |
| `review-grammar-20260419.md` | Grammar Ambiguities | Apr 19 | Edge cases |
| `review-grammar-fix-attempt-20260419.md` | Grammar Fix Attempt | Apr 19 | Manual compliance |
| `review-grammar-communication.md` | Grammar: Communication | Apr 17 | Consistency |
| `review-parseext-20260419.md` | Semantic Actions | Apr 19 | cast3ParseExt.e |
| `review2-grammar-expressions.md` | Grammar: Expressions | Apr 17 | Consistency |
| `review2-grammar-intf-mod.md` | Grammar: Interfaces/Modules | Apr 17 | Consistency |
| `review2-grammar-scalar-types.md` | Grammar: Scalar Types | Apr 17 | Consistency |
| `review2-grammar-special-functions.md` | Grammar: Special Functions | Apr 17 | Consistency |
| `review2-grammar-statements.md` | Grammar: Statements | Apr 17 | Consistency |
| `kyacc-shift-default-20260419.md` | kyacc Conflict Resolution | Apr 20 | Shift/reduce |
| `kyacc-shift-default-diff.md` | kyacc Proposed Diff | Apr 20 | -shift-default flag |
| `grammar-vs-manual-audit-2.md` | Grammar vs Manual Re-Audit | Apr 10 | Discrepancies |
| `bnf-contradictions.md` | BNF Contradictions | Apr 19 | BNF vs prose |
| `review-bnf-vs-grammar-20260419.md` | BNF vs Parser Grammar | Apr 19 | Consistency |

## REVIEW

Code reviews, manual reviews, and gap analyses.
Ephemeral (describe state at time of review) but kept
for reference and to track resolved findings.

| File | Title | Date | Summary |
|------|-------|------|---------|
| `cast3-manual-review.md` | Manual Review | Apr 11 | 21-chapter manual review |
| `manual-review-findings.md` | Manual Critical Review | Apr 26 | 4073-line manual review |
| `review-completeness-20260419.md` | Manual Completeness | Apr 19 | Manual vs grammar |
| `review-consistency-20260419.md` | Manual Consistency | Apr 19 | Internal consistency |
| `review-manual-vs-reference-20260419.md` | Manual vs REFERENCE | Apr 19 | vs golden examples |
| `review-adapter-20260419.md` | Adapter Review | Apr 19 | 1050-line adapter |
| `review-codegen-20260419.md` | Codegen Review | Apr 19 | visit.scm and codegen-m3.scm |
| `review-elab-modules-20260419.md` | Elaborator Modules | Apr 19 | elaborate.scm and env.scm |
| `review-elab-types-20260419.md` | Elaborator Types | Apr 19 | types.scm review |
| `review-mips-20260419.md` | MIPS Implementation | Apr 19 | REFERENCE_STRUCTURE |
| `review-lean-20260419.md` | Lean Proofs | Apr 19 | 99 .lean files |
| `review-test-coverage-20260419.md` | Test Coverage Gaps | Apr 19 | Gap analysis |
| `review-test-quality-20260419.md` | Test Quality | Apr 19 | 74 manual-walk files |
| `review-build-20260419.md` | Build System | Apr 19 | Dependencies |
| `review-interop-design-20260419.md` | FFI/FPI Design | Apr 19 | Foreign function interface |
| `review-cast-hierarchy-20260419.md` | Cast* Type Hierarchy | Apr 19 | 28 .i3 files |
| `review-cast-impl-20260419.md` | Cast* Implementations | Apr 19 | .m3 quality |

## OBSOLETE

Superseded by later documents.

| File | Superseded By | Reason |
|------|---------------|--------|
| `adapter-elimination-plan.tex` | `adapter-elimination-plan-v2.tex` | v2 is the current plan |
| `cast3-part1-language.tex` | `cast3-manual.tex` | Fragment absorbed into manual |
| `cast3-part2-vision.tex` | `cast-redesign.tex` | Fragment absorbed into redesign |
| `cast3-master.tex` | `cast3-manual.tex` | Old master doc |
| `ground-truth-20260416.md` | `ground-truth-20260416b.md` | Re-run supersedes |
| `grammar-vs-manual-audit.md` | `grammar-vs-manual-audit-2.md` | Round 2 supersedes |
| `rework-plan-20260409.tex` | `cast-implementation-plan.tex` | Absorbed into impl plan |
| `cast3-methodology-paper.tex` | `cast-redesign.tex` | Covered in redesign |
| `cast-implementation-plan.tex` | `implementation-plan-sprint2.tex` | Sprint 2 supersedes |
| `cast3c-implementation-plan.tex` | `cast3c-final-report.tex` | Status report is current |
| `cast3c-build-plan.tex` | `cast3c-final-report.tex` | Status report is current |
| `cast3-project-plan.tex` | `implementation-plan-sprint2.tex` | Sprint 2 supersedes |
| `pseudo-static-ports-design.tex` | (not implemented) | Feature not pursued |
| `rv32-proposal.tex` | (not implemented) | Proposal not pursued |
| `open-decisions.md` | (resolved in code) | Decisions implemented |
| `INDEX.md` | `CATALOG.md` (this file) | Catalog replaces index |
| `manual-proposed-history.tex` | `manual-proposed-history-standalone.tex` | Standalone supersedes |
