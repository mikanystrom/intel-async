# Document Summaries (batch aa)

| File | Summary |
|------|---------|
| adapter-elimination-plan-v2.tex | Plan to eliminate the cast3c-adapter by having the elaborator emit cspc-format AST directly, with tag mappings and phased implementation. |
| adapter-elimination-plan.tex | Earlier plan to remove the 1647-line adapter by making cast3fe emit cspc-format AST directly; superseded by v2. |
| agent-orchestration-report.tex | Documents practical orchestration of four concurrent AI agents on hardware language design, covering infrastructure, prompting patterns, and supervision models. |
| agent-prompting-lessons.tex | Records observations about Claude Code agent behavior on procedure compilation tasks, identifying patterns to improve future prompts and avoid failure modes. |
| ansi-c-environment.md | Specifies a minimal ANSI C environment (stdio.h, stdlib.h) for MipsSeq, enabling standard C programs to run on the hardware simulator. |
| audit-2026-04-10.md | Documents two audits: parsing 274 test files (270 pass) and reviewing short-circuit evaluation tests for correct ghost counter verification. |
| bits32-gmp-investigation.md | Investigates why nat (unbounded natural) compiles to GMP bignum operations instead of native integers, tracing the issue through elaboration and codegen. |
| bitwise-lemma-spec.md | Lists exact Lean 4 lemma statements needed for FP Add correctness proofs, including available Init lemmas and estimated effort for bitwise reasoning. |
| bnf-contradictions.md | Identifies three contradictions between the BNF grammar and manual prose regarding channel declarations, instance syntax, and variable block items. |
| build-report-2-20260411.md | Second front-end build report showing parser passes 109 tests, elaborator loads cleanly, and all regression gates pass with improvements. |
| build-report-20260411.md | Verifies toolchain consistency after port-keyword integration: parser builds, 107 positive tests pass, representative designs elaborate without error. |
| build-status-20260418.md | Package build results showing cast3fe, cast3runtime, cspc, and cast3c all pass with zero fatal errors; identifies a grammar/extension mismatch. |
| build-system-audit.tex | Compares each design package's build configuration against the minimips reference, identifying deviations and suggesting standardization. |
| cast-implementation-plan-review.md | Reviews cast-implementation-plan.tex against current design state, noting correct elements and missing features (extends/replace, branded types, opaque types). |
| cast-implementation-plan.tex | Comprehensive multi-phase implementation plan for the CAST-3/CHP-3 parser and elaborator covering context, phases, risks, and timeline. |
| cast-language-fixes.md | Proposes language improvements including qualified attribute inheritance, sizeof operator, and grammar modifications to support these features. |
| cast-redesign-review.md | Deliberate stress-test review of the CAST-3/CHP-3/CDB-3 proposal identifying gaps, complexities, and unresolved issues with resolution status notes. |
| cast-redesign.tex | Foundational co-design document for CAST-3 (structural), CHP-3 (behavioral), and CDB-3 (contract database) covering syntax, semantics, and verification. |
| cast3-build-system.tex | Describes CAST-3 build system integration with CM3, covering the five-stage compilation pipeline and Modula-3 code generation. |
| cast3-comparison.tex | Compares Direct-RTL (SystemVerilog to Lean) versus CHP-3 path (CAST-3 to Lean) verification approaches, examining tradeoffs in trustworthiness and effort. |
| cast3-compiler-architecture.tex | Documents cspc compiler architecture and designs cast3c to compile CHP-3 processes to Modula-3, classifying what to reuse, adapt, or build new. |
| cast3-examples.tex | Concrete syntax examples of CAST-3/CHP-3 programs from hello world through interfaces, modules, process types, and complex design patterns. |
| cast3-formal-report.tex | Describes machine-checked Lean 4 proofs verifying compilation pipeline steps including buffer refinement, elastic protocol correctness, and slack-elasticity. |
| cast3-grammar.md | Formal BNF grammar specification for CAST-3/CHP-3 covering compilation units, interfaces, modules, types, and behavioral constructs. |
| cast3-lean-extraction.tex | Design and architecture for extracting CHP-3 specifications to Lean definitions and state-machine models for formal verification. |
| cast3-manual-fixes-applied-20260411.md | Lists 8 bugs fixed in the reference manual including reserved-word gaps, operator documentation, and guard syntax issues. |
| cast3-manual-review.md | Detailed review of the 21-chapter language reference manual identifying 10 consistency issues including missing keywords and syntax gaps. |
| cast3-manual.tex | The 43-page, 21-chapter language reference manual defining CAST-3 structural syntax and CHP-3 behavioral semantics. |
| cast3-master.tex | Master document combining CAST-3, CHP-3, and CDB-3 working notes with architecture and verification methodology; superseded by cast3-manual.tex. |
| cast3-methodology-paper.tex | Presents the methodology for generating verified synchronous RTL from high-level CHP specifications using formal proof and synthesis. |
| cast3-part1-language.tex | Fragment describing the premise for using CHP's formal properties as the basis for hardware design targeting synchronous RTL; absorbed into other docs. |
| cast3-part2-vision.tex | Articulates the vision of recovering Carver Mead's "tall thin designer" concept for the AI era with human architects directing AI agents. |
| cast3-phase2-plan.md | Phase 2 goals including fixing Phase 1 gaps (Lean build failures, type checking, elaboration) and implementing strategic design demonstrations. |
| cast3-pipeline-decomposition.tex | Describes decomposing the sequential MiniMIPS processor into a multi-process pipelined CHP design with multiple communication stages. |
| cast3-project-plan.tex | Multi-agent project plan for CAST-3/CHP-3/CDB-3 co-design with milestones and responsibilities distributed across four agents. |
| cast3-status-20260410-review.md | Agent C's fact-check of the April 10 status report identifying discrepancies in test counts and proof module inventories. |
| cast3-status-20260410.tex | Status as of April 10 documenting port/strap keywords, multi-level abstraction, and interpreter pipeline with test counts. |
| cast3-status-20260411.tex | Status as of April 11 reporting all weekly milestones completed: 82 Lean modules, 43-page manual, 244 parser tests passing. |
| cast3-status-20260413-evening.tex | Evening status update on IEEE 754 FP implementation, Lean proof refactoring, and marked-graph IR completion through phase 3. |
| cast3-status-20260413.tex | Status as of April 13 announcing multi-file elaboration completion, synthesis Phase A, and ghost language implementation. |
| cast3-status-report.tex | Compiled final state report from all four agents describing the complete working toolchain: parser, elaborator, interpreter, synthesis, Lean verification. |
| cast3-sv-to-lean.md | Outlines the SystemVerilog-to-Lean extraction pipeline for generating Lean models of RTL and proving RTL refines CHP specifications. |
| cast3-synthesis-plan.tex | Plan for generating synchronous RTL modules with elastic handshake protocols from verified CHP processes. |
| cast3-synthesis.tex | Technical documentation of the synthesis pipeline converting CHP-3 to SystemVerilog using elastic channels and valid/ready handshakes. |
| cast3-tutorial.tex | Step-by-step guide teaching users CAST-3 hardware design through process structures, modules, generics, and hierarchical composition. |
| cast3-user-guide.tex | Practical workflow guide for writing CAST-3/CHP-3 designs, building simulators with CM3, running, and debugging them. |
| cast3c-adapter-cspc-comparison.md | Compares S-expression format from the CHP-3 adapter with cspc test files to verify structural compatibility. |
| cast3c-adapter-report.md | Documents the node tag mapping for converting CHP-3 elaborated S-expressions into cspc's internal format across statements, expressions, types, and guards. |
| cast3c-build-plan.tex | Architecture for building cast3c as a standalone compiler by splitting cspc into a shared library and adding cast3c-specific executables. |
| cast3c-compat-audit.md | Audits compatibility between cast3c adapter output and cspc's shared compilation passes (visit, analyze, blocking, simplify, etc.). |
| cast3c-final-report.tex | Comprehensive ground-truth status report on cast3c compiler functionality including test results, architecture, and performance metrics. |
| cast3c-implementation-plan.tex | Task-level schedule with dependencies for implementing cast3c through eight phases (A-H) of compiler development. |
| cast3c-native-integer-audit.md | Verifies cast3c produces type widths enabling cspc's codegen to classify expressions as native (fast) rather than dynamic or wide (slow). |
| cast3c-phase-a-report.md | Reports Phase A2 (driver) and A3 (buffer test) showing cast3c successfully processes CHP-3 S-expressions through cspc's 9-pass pipeline. |
| cast3c-status-20260417.tex | Comprehensive status covering parse results, test performance, architecture, and language status for the CAST-3/CHP-3 toolchain. |
| cast3i-artifact-plan.tex | Proposes the .cast3i pre-compiled interface artifact format so CAST-3 packages can ship without requiring source access. |
| CATALOG.md | Indexed catalog of 340 CAST-3 documents organized by category with file names, dates, and summaries. |
| cdc-deep-dive.tex | Theoretical and practical deep dive into clock domain crossing: metastability physics, synchronization techniques, and formal verification axioms. |
| channel-implementation-plan.md | Architecture for implementing typed channels by extending the Channel generic with element modules providing Copy and Init procedures. |
| channel-refinement-issue.tex | Addresses channel-structure refinement when the concrete level has multiple physical channels corresponding to one abstract channel. |
| channel-refinement-review.md | Critical review examining two framings for channel-structure refinement: extending abstraction declarations versus auxiliary bundler processes. |
| channel-types-proposal.tex | Proposes supporting all data types on CHP-3 channels by enhancing existing Channel and RefChannel generic implementations. |
| chp-style-guide.tex | Mandatory coding conventions for CHP-3 source files covering naming, formatting, and idiom patterns. |
| chp-transformation-catalog.tex | Handbook of eleven semantics-preserving CHP transformations for deriving concurrent hardware from sequential specifications with examples and references. |
| chp-transformation-proofs.tex | Catalogs proof techniques (forward/backward simulation, prophecy variables) for certifying CHP transformations in Lean. |
| chp-transformation-soundness.tex | Derives necessary and sufficient conditions for five CHP transformations to preserve observable behavior using CSP trace-failures refinement. |
| chp-transformations-unified.tex | Consolidates four documents into a unified catalog of five CHP transformations with soundness conditions and proof methods. |
| chp3-channel-types.tex | Proposes typed channels preserving rich type information at boundaries instead of mapping all types to integers, with bounded and unbounded implementations. |
| chp3-compiler-reuse.tex | Analyzes which cspc subsystems can be reused directly, adapted, or built new for CHP-3, classifying 53 modules across the 7-stage pipeline. |
| CLAUDE.md | Defines rules for the documentation agent: authoritative sources, LaTeX conventions, syntax requirements, and what not to do when editing docs. |
| cleanup-report-20260411.md | Reports four fixes: operator parser tags, interpreter test banner parsing, an extra parenthesis in elaborate.scm, and a performance cache for env lookups. |
| code-quality-audit.tex | Audits 38 Scheme files (34,828 lines) identifying oversized procedures, abstraction boundary violations, and undocumented global state as top issues. |
| coding-practices.tex | Mandatory coding standards: no hardcoded paths, use accessor functions, fail-fast error handling, short procedures, use library functions. |
| comparative-study.tex | Compares CAST-3/CHP-3 with ACT, FCAST, Bluespec, TLA+, and Filament across process models, type systems, refinement, modules, and verification. |
| compile-path-audit-20260420.md | Traces the CHP-3 pipeline from parse through elaborate and adapter, identifying a cell format mismatch between adapter output and cspc input. |
| compiler-backend-opens-20260421.tex | Enumerates open items requiring cspc back-end changes: call-by-reference parameters, replicated selection, guarded repetition, and abort. |
| compiler-review-20260415.md | Reviews Phase A compiler work on adapter and driver, finding architecture sound but noting issues with selection guard handling and variable declarations. |
| compiler-stress-test-20260421.md | Stress tests 987 CHP-3 files: 950 parse (96.2%), 586 elaborate successfully, with 37 parse failures from test syntax errors and 5 elaborator bugs. |
| comprehensive-regression-20260413.md | Validates FP addition (8/8 vectors pass), SHA256 multi-file elaboration, regression gates, and Lean builds with 25 sorry markers and no regressions. |
| consolidation-20260415.md | Summarizes regression testing, Lean builds, MIPS bits[32] audit (118 violations), and issue tracking (64 total: 11 open, 50 done, 3 deferred). |
| count10k-performance-report.md | Reports 5500x performance speedup (count10k: 83 min to 0.91s) via type narrowing and compiled procedures, achieving 80x faster than FCSP for MiniMIPS. |
| cp1-study.md | Three-tier plan for MIPS coprocessor 1 (FPU) integration leveraging the existing CHP-3 floating-point framework for register/instruction mapping. |
| cross-review-manual.md | Cross-reviews CHP-3 manual against open design decisions, finding most covered (bits/nat, named params) with gaps in explicit scoping rules. |
| cross-review-round2.md | Reviews three agents' grammar rework and elaborator updates, assessing parser changes as good and manual changes as good with coverage notes. |
| cspc-feature-inventory.tex | Inventories all 53 cspc modules (20,000 lines) across the 7-stage pipeline, classifying reusability for CHP-3 as direct, adapt, or new. |
| cspc-globals-classification.md | Classifies every mutable global variable in cspc (60+) as either per-unit (reset between compilations) or persistent (shared across units). |
