# CAST-3 Document Catalog

340 documents indexed. Generated 2026-05-08.

## Key Documents — Read These First

| # | File | What It Is |
|---|------|------------|
| 1 | `cast3-manual.tex` | **Language reference manual** — the authority on CHP-3 syntax and semantics |
| 2 | `coding-practices.tex` | **Mandatory coding rules** — abstraction boundaries, fail-fast, style |
| 3 | `cast-redesign.tex` | **Architecture rationale** — why CAST-3/CHP-3/CDB-3 exist, design choices |
| 4 | `cast3-examples.tex` | **Examples booklet** — real patterns in the language |
| 5 | `cast3-tutorial.tex` | **Step-by-step tutorial** — for new developers |
| 6 | `cast3-grammar.md` | **Grammar specification** — every production rule |
| 7 | `cast3-build-system.tex` | **Build system** — CM3 integration, m3makefiles, cast3.tmpl |
| 8 | `chp-transformation-catalog.tex` | **Transformation handbook** — semantics-preserving rewrites |
| 9 | `cspc-internals.tex` | **Compiler internals** — cspc's 9-pass pipeline |
| 10 | `cast3c-final-report.tex` | **Compiler status** — ground truth on what works |
| 11 | `enum-set-implementation.tex` | **Type system** — enums, sets, representations |
| 12 | `parameter-passing-report.tex` | **Parameter modes** — -, +, +- semantics and codegen |
| 13 | `regression-infrastructure-plan.tex` | **Test infrastructure** — unified regression design |
| 14 | `adapter-elimination-plan-v2.tex` | **Current architecture plan** — elaborator emits cspc format |

---

## LANGUAGE

Language reference, grammar, syntax, and type system.

| File | Title | Date | Summary |
|------|-------|------|---------|
| `cast3-manual.tex` | The CAST-3 and CHP-3 Languages | Apr 27 | 21-chapter language reference manual (4000+ lines) |
| `cast3-grammar.md` | CAST-3 / CHP-3 Grammar Specification | — | Every production rule in the parser grammar |
| `cast3-examples.tex` | CAST-3 and CHP-3 by Example | Apr 12 | Worked examples of real design patterns |
| `cast3-tutorial.tex` | CAST-3 and CHP-3 Tutorial | Apr 12 | Step-by-step guide for new users |
| `cast3-user-guide.tex` | CAST-3 / CHP-3 User Guide | Apr 30 | How to write, build, and test designs |
| `coding-practices.tex` | Coding Practices for CAST-3 / CHP-3 / cspc | May 4 | Mandatory rules: abstraction, fail-fast, style |
| `chp-style-guide.tex` | CHP-3 Coding Style Guide | Apr 14 | Naming, formatting, idiom conventions |
| `enum-set-implementation.tex` | Integer Subranges, Enumerations, Representations, Sets | Apr 30 | Type system: enums, sets, represents, encoding |
| `parameter-passing-report.tex` | Parameter Passing Modes in CHP-3 | Apr 27 | -, +, +- semantics, M3 VAR mapping, codegen |
| `type-mapping.tex` | CHP-3 to cspc Type Mapping | May 1 | How CHP-3 types map to cspc internal types |
| `chp3-channel-types.tex` | Typed Channels for CHP-3 | May 7 | Channel type design report |
| `channel-types-proposal.tex` | Channel Data Type Support for CHP-3 | May 3 | Proposal for typed channels (issue #31) |

## DESIGN

Architecture decisions, plans, and proposals.

| File | Title | Date | Summary |
|------|-------|------|---------|
| `cast-redesign.tex` | CAST-3, CHP-3, and CDB-3 Co-Design | Apr 12 | Architecture rationale and language design choices |
| `cast-implementation-plan.tex` | CAST-3 / CHP-3 Implementation Plan | Apr 12 | Overall project implementation plan |
| `cast3-project-plan.tex` | Multi-Agent Project Plan | Apr 13 | 4-agent orchestration plan |
| `cast3-synthesis-plan.tex` | Synthesis-to-RTL Pipeline Plan | Apr 13 | RTL synthesis architecture |
| `cast3-synthesis.tex` | Synthesis to Synchronous RTL | Apr 2026 | Elastic channel synthesis strategy |
| `cast3-pipeline-decomposition.tex` | Decomposing MipsSeq into Multi-Process | Apr 25 | Multi-process CHP design decomposition |
| `cast3-build-system.tex` | The CAST-3 Build System | Apr 24 | CM3 integration, cast3.tmpl, m3makefiles |
| `cast3-lean-extraction.tex` | Lean Extraction: Design and Architecture | Apr 26 | CHP-3 to Lean 4 extraction strategy |
| `adapter-elimination-plan-v2.tex` | Adapter Elimination Plan (v2) | May 5 | Elaborator emits cspc-format directly |
| `adapter-elimination-plan.tex` | Adapter Elimination (v1) | May 1 | SUPERSEDED by v2 |
| `nested-procedures-plan.tex` | Nested Procedures with Captured Variables | May 2 | Static link / display design |
| `multi-file-elaboration-plan.tex` | Multi-File Elaboration Plan | Apr 12 | Import resolution and demand-loading |
| `multi-level-representation-plan.tex` | Multi-Level Representation and Refinement | Apr 10 | Abstraction level management |
| `cast3i-artifact-plan.tex` | The .cast3i Artifact Format | May 6 | Pre-compiled interface artifact format |
| `port-refinement-design.tex` | Port Refinement in CHP-3 | Apr 17 | First-class port type design |
| `pseudo-static-ports-design.tex` | Pseudo-Static Ports | Apr 12 | Static port optimization |
| `implementation-plan-sprint2.tex` | Sprint 2 Language Changes | Apr 27 | Sprint 2 scope and plan |
| `rv32-proposal.tex` | MiniRV: RISC-V Sequential Model | Apr 19 | RISC-V port proposal |
| `channel-refinement-issue.tex` | Channel-Structure Refinement | Apr 10 | When channels change during refinement |
| `regression-infrastructure-plan.tex` | Regression Testing Infrastructure | May 6 | Unified test orchestration design |
| `interpreter-debugger-proposal.tex` | CHP-3 Interpreter Debugger Proposal | Apr 28 | Debugger feature design |
| `cast3-phase2-plan.md` | Phase 2 Project Plan | — | Phase 2 planning |
| `mipsseq-redesign.md` | MipsSeq Redesign | — | Process body redesign spec |
| `channel-implementation-plan.md` | Channel Implementation Plan | — | Typed channel generic steps |

## IMPLEMENTATION

Compiler internals, code changes, codegen details.

| File | Title | Date | Summary |
|------|-------|------|---------|
| `cspc-internals.tex` | cspc Compiler: Internals and Architecture | Apr 14 | 9-pass pipeline architecture |
| `cast3-compiler-architecture.tex` | CHP-3 Compiler Architecture | Apr 14 | Porting cspc for CHP-3 |
| `cast3c-final-report.tex` | cast3c Compiler Status Report | Apr 16 | Ground truth: what compiles, what doesn't |
| `cast3c-build-plan.tex` | cast3c Build Plan | Apr 15 | Standalone CHP-3 compiler build plan |
| `cast3c-implementation-plan.tex` | Cast3c Implementation Plan | Apr 14 | Task-level schedule |
| `cspc-feature-inventory.tex` | cspc Feature Inventory | Apr 14 | Module-by-module analysis |
| `chp3-compiler-reuse.tex` | CHP-3 Compiler: Reuse Analysis | Apr 14 | What to reuse from cspc |
| `sign-ext-bug-report.tex` | Sign Extension Compilation Failure | Apr 16 | Root cause analysis of sign-ext bug |
| `stack-allocated-mpz.tex` | Stack-Allocated Mpz for CHP-3 Codegen | May 5 | MpzStack for scratch variables |
| `mpz-scratch-investigation.tex` | Caller-Managed Mpz Scratch Variables | May 3 | Issue #43: scratch variable management |
| `compiler-backend-opens-20260421.tex` | Compiler Back-End: Open Items | Apr 21 | Known codegen gaps |
| `debugger-manual.tex` | CHP-3 Interpreter Debugger Manual | Apr 28 | Debugger user manual |
| `code-quality-audit.tex` | Code Quality Audit: Scheme Codebase | May 5 | Scheme code quality analysis |
| `recursive-procedure-investigation.md` | Recursive Procedure Naming (#69) | May 6 | Return-value VAR shadows PROCEDURE name |
| `issue-56-study.md` | Nested Codegen Failures (#56) | May 6 | 291 test failures, 6 root causes |
| `interpreter-integration.md` | Interpreter Build Integration (#29) | May 6 | cast3interp build status and blockers |
| `phase5-lifting-removal.md` | Lifting Pass Removal | May 6 | Dead code removal investigation |
| `multi-version-procedures.md` | Multi-Version Procedure Compilation | — | Issue #47 Mpz elimination |
| `bits32-gmp-investigation.md` | bits[32] Uses GMP Investigation | Apr 26 | Why bits[32] uses GMP not native int |

## INVESTIGATION

Studies, audits, and root-cause analyses.

| File | Title | Date | Summary |
|------|-------|------|---------|
| `build-system-audit.tex` | Build System Audit | Apr 28 | Package-by-package comparison |
| `semantic-checking-audit.tex` | Semantic Error Checking Audit | Apr 12 | Comprehensive semantic check audit |
| `type-test-failure-taxonomy.tex` | Type Test Failure Taxonomy | May 1 | Analysis of 1139 test failures |
| `comparative-study.tex` | CHP-3 vs ACT, FCAST | Apr 10 | Comparative study with related languages |
| `cast3-comparison.tex` | CHP-3 vs Direct-RTL Verification | Apr 12 | Verification approach comparison |
| `fp-unit-feasibility.tex` | IEEE 754 FP Unit Feasibility | Apr 12 | FP parameterization study |
| `ghost-language-types-study.tex` | Higher-Level Data Types for Ghost Language | Apr 12 | Ghost type system study |
| `hse-reshuffling-vs-synchronous.tex` | Synchronous Pipeline Control | Apr 12 | CHP-to-RTL synthesis timing |
| `marked-graph-ir-study.tex` | Marked-Graph IR for CHP-to-RTL | Apr 13 | IR design for synthesis |
| `multi-level-design-study.tex` | Multi-Level Representation Study | Apr 12 | Design study for abstraction levels |
| `fcsp-chp3-sync-comparison.tex` | FCSP vs CHP-3 Synchronization | Apr 14 | Detailed primitive comparison |
| `fp-comparative-study.tex` | Synthesized FP vs Open-Source | Apr 14 | Area/performance comparison |
| `fadd-decomposition-example.tex` | FP Adder Pipeline Decomposition | Apr 15 | Worked decomposition example |
| `interp-performance-report.tex` | Interpreter Performance Analysis | Apr 26 | Performance profiling results |
| `mode-isolation-audit.md` | Mode Isolation Audit | Apr 16 | cspc shared file modification audit |
| `semantic-errors-audit.md` | Semantic Errors Audit | Apr 26 | FATAL error enforcement audit |
| `investigate-generics-20260419.md` | Generic Instantiation Paths | Apr 19 | Three independent implementations |
| `replicated-guards-study.md` | Replicated Guard Handling | — | Issue #62 status |
| `warnings-study.md` | Compiler Warnings Study | May 6 | Issue #51 analysis |

## REVIEW

Code reviews, manual reviews, cross-reviews, gap analyses.

| File | Title | Date | Summary |
|------|-------|------|---------|
| `cast3-manual-review.md` | Manual Review | Apr 11 | Agent A review of 21-chapter manual |
| `manual-review-findings.md` | Manual — Critical Review Findings | Apr 26 | Review of 4073-line manual |
| `review-completeness-20260419.md` | Manual Completeness Review | Apr 19 | 3689-line manual vs grammar |
| `review-consistency-20260419.md` | Manual Internal Consistency | Apr 19 | Internal consistency check |
| `review-manual-vs-reference-20260419.md` | Manual vs REFERENCE Files | Apr 19 | Manual vs golden examples |
| `review-adapter-20260419.md` | cast3c Adapter Review | Apr 19 | 1050-line adapter review |
| `review-codegen-20260419.md` | cspc Codegen Review | Apr 19 | visit.scm and codegen-m3.scm review |
| `review-elab-modules-20260419.md` | Elaborator Module System | Apr 19 | elaborate.scm and env.scm review |
| `review-elab-types-20260419.md` | Elaborator Type System | Apr 19 | types.scm review |
| `review-grammar-20260419.md` | Grammar Ambiguities | Apr 19 | Parser grammar edge cases |
| `review-parseext-20260419.md` | Semantic Actions Correctness | Apr 19 | cast3ParseExt.e review |
| `review-mips-20260419.md` | MIPS Implementation Review | Apr 19 | REFERENCE_STRUCTURE review |
| `review-lean-20260419.md` | Lean Proofs Review | Apr 19 | 99 .lean files review |
| `review-test-coverage-20260419.md` | Test Coverage Gaps | Apr 19 | Coverage gap analysis |
| `review-test-quality-20260419.md` | Test Quality | Apr 19 | 74 manual-walk files review |
| `review-build-20260419.md` | Build System Review | Apr 19 | Dependencies analysis |
| `review-interop-design-20260419.md` | FFI/FPI Design Review | Apr 19 | Foreign function interface review |
| `compiler-review-20260415.md` | Compiler Phase A Review | Apr 15 | Adapter and driver review |
| `grammar-vs-manual-audit.md` | Grammar vs Manual Audit | Apr 10 | 18 discrepancies found |
| `grammar-vs-manual-audit-2.md` | Grammar vs Manual Re-Audit | Apr 10 | Follow-up audit |

## STATUS

Progress reports, milestones, sprint reports.

| File | Title | Date | Summary |
|------|-------|------|---------|
| `cast3-status-report.tex` | Project Status Report | Apr 8 | 4-agent parallel implementation status |
| `cast3-status-20260410.tex` | Status Report | Apr 10 | Project status |
| `cast3-status-20260411.tex` | Status Report | Apr 11 | Project status |
| `cast3-status-20260413.tex` | Status Report | Apr 13 | Project status |
| `cast3-status-20260413-evening.tex` | Status — Evening Edition | Apr 13 | Evening update |
| `cast3c-status-20260417.tex` | Compiler Status | Apr 17 | Comprehensive compiler report |
| `sprint-report-20260414.tex` | Sprint Report Apr 11-14 | Apr 14 | 4-day sprint summary |
| `minimips-port-report.tex` | MiniMIPS Port Report | Apr 15 | End-to-end verification milestone |
| `executive-summary.md` | Executive Summary | Apr 8 | Project status from validation reports |
| `validation-report.md` | Validation Report | Apr 9 | Post-merge validation |
| `ground-truth-20260416.md` | Ground Truth Survey | Apr 16 | Baseline after merge |
| `test-results-20260505.md` | End-to-End Test Results | May 5 | PASS/FAIL/COMPILE-ERROR breakdown |
| `full-test-report-20260505.md` | Full Type Test Report | May 5 | Comprehensive type test results |
| `test-baseline-20260502.md` | Type System Test Baseline | May 5 | Baseline on csp-decomposition |

## REFERENCE

External references, surveys, and bibliographies.

| File | Title | Date | Summary |
|------|-------|------|---------|
| `README.md` | Reference Library | — | Papers and books for transformation catalog |
| `transformation-literature-review.tex` | CHP Transformation Methods: Literature Survey | Apr 12 | Foundational work survey |
| `chp-transformation-catalog.tex` | CHP Transformation Handbook | Apr 19 | Semantics-preserving transformations |
| `chp-transformation-proofs.tex` | Proof Methods for CHP Transformations | Apr 12 | Proof techniques |
| `chp-transformation-soundness.tex` | Soundness Conditions | Apr 10 | Transformation correctness conditions |
| `chp-transformations-unified.tex` | Unified Catalog | Apr 12 | Combined transformation reference |
| `cdc-deep-dive.tex` | Clock Domain Crossing | Apr 14 | Metastability, MTBF, axioms |
| `multiphase-clocking-research.tex` | Multi-Phase Clocked Latch Design | Apr 12 | Synthesis target research |
| `unified-pipeline-transformations.tex` | DDD, Retiming, Marked Graph | Apr 13 | Pipeline transformation unification |
| `study-fp-proofs.tex` | IEEE 754 FP Correctness in Lean 4 | Apr 22 | FP proof literature survey |
| `fp-verification-report.tex` | FP Verification in CHP-3 | Apr 23 | From design bugs to proofs |
| `cast3-formal-report.tex` | Formal Verification in CAST-3 | Apr 12 | Machine-checked proofs overview |
| `agent-orchestration-report.tex` | Multi-Agent AI Orchestration | Apr 9 | Lessons from multi-agent development |
| `agent-prompting-lessons.tex` | Agent Prompting: Lessons Learned | Apr 29 | Observations from procedure compilation |
| `glasser-summary.md` | Glasser & Dobberpuhl Clocking Summary | — | VLSI clocking book summary |
| `multiphase-references.md` | Multi-Phase Clocking References | Apr 10 | Reference list |

## TEST

Test plans, baselines, and result reports.

| File | Title | Date | Summary |
|------|-------|------|---------|
| `regression-infrastructure-plan.tex` | Regression Testing Infrastructure | May 6 | Unified test orchestration design |
| `test-coverage-20260414.md` | Test Coverage Report | Apr 14 | Coverage audit |
| `test-coverage-report-B.md` | Comprehensive Coverage Report | Apr 21 | Full breakdown by category |
| `test-curation-20260421.md` | Test Curation Report | Apr 21 | Category and status inventory |
| `test-sweep-20260418.md` | Test Sweep | Apr 18 | Metric counts |
| `compiler-stress-test-20260421.md` | Compiler Stress Test | Apr 21 | 987 files tested |
| `comprehensive-regression-20260413.md` | Comprehensive Regression | Apr 13 | Full regression validation |
| `interpreter-test-results-2026-04-10.md` | Interpreter Test Results | Apr 10 | run-interp-tests.sh results |
| `negative-semantic-tests-20260419.md` | Negative Semantic Tests | Apr 19 | 14 semantic violation tests |
| `fadd-test-results-20260413.md` | IEEE 754 fadd Test Results | Apr 13 | FP adder test vectors |
| `e2e-batch-20260418.md` | E2E Batch Test Report | Apr 18 | Pipeline batch testing |

## MANUAL DELTAS

Changes to the language reference manual.

| File | Title | Date | Summary |
|------|-------|------|---------|
| `delta-enum-scoped-values.md` | Enum Values Scoped to Type | May 1 | Scoped enumeration values |
| `delta-return-value-consumed.md` | Return Values Must Be Consumed | Apr 30 | Issue #6 |
| `delta-type-covariance.md` | Array/Record Assignment Covariance | May 1 | Covariance rules |
| `manual-delta-procedures-blocks.md` | Procedures and Blocks | Apr 17 | Procedure semantics |
| `manual-delta-interfaces-modules.md` | Interfaces, Modules, Generics | Apr 17 | Module system |
| `manual-delta-shared-variables.md` | Shared Variables | Apr 17 | Replacing straps |
| `manual-delta-strings.md` | Strings | Apr 17 | String type |
| `manual-delta-subtype.md` | Subtype Relationship | Apr 17 | Subtype rules |
| `manual-delta-chapter-reorg.md` | Chapter Reorganization | Apr 18 | CHP chapter reorg |
| `manual-delta-external-process.md` | External Processes | Apr 18 | External process FFI |
| `manual-delta-m3-interop.md` | M3 Interoperability | Apr 18 | Appendix on M3 interop |
| `manual-delta-cast-runtime.md` | Cast* Runtime Interfaces | Apr 18 | Runtime interface docs |
| `manual-delta-derived-interface.md` | Derived Interfaces | Apr 19 | Generic instantiation |
| `manual-delta-new-syntax.md` | `new` as a Function | Apr 22 | new() syntax |
| `manual-delta-paren-replication.md` | Parenthesized Replication | Apr 20 | Replication syntax |
| `manual-delta-type-inference.md` | Type Inference | Apr 20 | Type inference from init |
| `manual-delta-bnf-missing.md` | BNF Missing Productions | Apr 19 | BNF completeness |
| `manual-delta-terminology-forms-bnf.md` | Terminology and BNF Gaps | Apr 19 | Terminology updates |
| `manual-blocking-delta.md` | Blocking Operations | Apr 28 | Procedure restrictions |
| `lrm-delta-channel-struct-packing.md` | Channel Struct Packing | — | Packing rules |
| `lrm-delta-channel-type-rules.md` | Channel Port Type Rules | — | Type rules |
| `lrm-delta-structural-identity.md` | Structural Type Identity | — | Type equivalence |
| `lrm-mixed-replicated-guards.md` | Mixed Replicated Guards | — | Issue #71 |
| `manual-proposed-constructors.md` | Record/Array Constructors | — | Proposed addition |
| `manual-proposed-edits-compilation-unit.md` | Compilation Unit Convention | — | Proposed edits |
| `manual-proposed-history.tex` | Heritage Section | — | Historical context |
| `manual-proposed-history-standalone.tex` | Heritage (Standalone) | Apr 27 | Heritage section draft |

## OBSOLETE

Superseded by later documents.

| File | Superseded By | Reason |
|------|---------------|--------|
| `adapter-elimination-plan.tex` | `adapter-elimination-plan-v2.tex` | v2 is the current plan |
| `cast3-part1-language.tex` | `cast3-manual.tex` | Fragment absorbed into manual |
| `cast3-part2-vision.tex` | `cast-redesign.tex` | Fragment absorbed into redesign |
| `cast3-master.tex` | `cast3-manual.tex` | Old master doc |
| `ground-truth-20260416.md` | `ground-truth-20260416b.md` | Re-run supersedes original |
| `grammar-vs-manual-audit.md` | `grammar-vs-manual-audit-2.md` | Round 2 supersedes round 1 |
| `rework-plan-20260409.tex` | `cast-implementation-plan.tex` | Absorbed into impl plan |
| `cast3-methodology-paper.tex` | `cast-redesign.tex` | Methodology covered in redesign |
| `open-decisions.md` | (resolved in code) | Most decisions now implemented |
| `INDEX.md` | `CATALOG.md` (this file) | This catalog replaces INDEX |
