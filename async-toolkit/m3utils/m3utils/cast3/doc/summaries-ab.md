# Document Summaries (batch ab)

| File | Summary |
|------|---------|
| doc/cspc-internals.tex | Comprehensive technical documentation of the cspc compiler's architecture, compilation pipeline, runtime library, and CHP-3 reuse strategy, detailing 21,393 lines of code across 9 compilation passes. |
| doc/cspc-port-study.md | Feasibility analysis and concrete porting guide for adapting the cspc compiler from FCSP to CHP-3, estimating 4-6 weeks of effort with detailed S-expression node mapping and prioritized task list. |
| doc/cspc-regression-20260416.md | Report documenting a boolean literal handling regression in cspc's interval analysis and codegen, caused by overly restrictive mode isolation gating, fixed by restoring separate true value mapping for FCSP (-1) versus CHP-3 (1). |
| doc/cspc-regression-20260418.md | Verification report confirming all 13 cspc regression tests pass, mode isolation is clean with zero violations, and 9/9 .sys parse tests plus 8/8 error tests succeed. |
| doc/debugger-manual.tex | User manual for the CHP-3 interpreter debugger covering trace modes, variable watches, breakpoints, call stack inspection, and interactive debugging with command reference and practical cookbook examples. |
| doc/delta-enum-scoped-values.md | Language rule change specifying that enumeration values must be qualified by type name (e.g., state.idle not bare idle), with sweep results showing all design files already comply. |
| doc/delta-return-value-consumed.md | Semantic rule requiring that function procedure return values be explicitly consumed via assignment or discarded with `_ :=`, with manual update guidance. |
| doc/delta-type-covariance.md | Type system rule defining covariant copy assignment for arrays and records but invariant VAR parameters, with examples showing how element-wise truncation and range-checking work. |
| doc/design-lint-final-20260414.md | Final design-lint results on 98 files showing 1,094 violations with 39 clean files, highlighting that pack/unpack rewrites of FP add pipeline reduced violations by 144. |
| doc/design-lint-results-20260414.md | Design-lint tool report on 26 files identifying 336 violations dominated by numeric literals in FP pipeline stages (raw bit indices), with recommendations for named constants. |
| doc/design-lint-results-after-cleanup.md | Post-cleanup lint report showing 176 violations eliminated from 1,110 before cleanup, with 15 improved files (all MIPS pipeline stages) and zero regressions. |
| doc/design-pipeline-audit-20260420.md | Audit of non-MIPS design files through parse-elaborate-adapter-cspc pipeline, identifying 7 parse failures due to `=` vs `:=` CHP var-decl syntax and 3 abstraction keyword failures. |
| doc/design-pipeline-test-20260420.md | Pipeline testing report showing 39/60 files parse successfully but 21 fail due to expression-after-operator parser bug, with 15/39 parsed files elaborating successfully. |
| doc/e2e-batch-20260418.md | End-to-end batch test report with 108 of 108 single-process tests passing (zero failures), covering core tests, FCSP features, 22 coverage tests, and 50+ manual-walk tests. |
| doc/e2e-promote-20260419.md | E2E promotion report confirming all 439 tests that parse also elaborate successfully with 100% elaboration pass rate, covering types, module system, procedures, tasks, CHP statements, and expressions. |
| doc/elaborator-crash-bugs.md | Documentation of three distinct elaborator crash bugs: module cache type mismatch, private import name handling, and generic partial application with missing bounds checking. |
| doc/enum-set-implementation.tex | Comprehensive design document for CHP-3 enum/represents/set type implementation across adapter, codegen, and pipeline, with 6 implementation phases and test plan. |
| doc/executive-summary.md | High-level status summary indicating 82/86 tests parse, 2 trust chains complete at T3, Lean formalization compiles cleanly, but multi-file import and 12 elaborator error checks remain unimplemented. |
| doc/factored-mips-test-results.md | Factored MIPS testing report showing 1/7 hex tests pass after refactoring, with 4/7 build cascade failures and identification of missing MipsArith instantiation. |
| doc/factored-mips-verification.md | Verification report confirming only 1/7 MIPS hex tests pass due to build infrastructure issues, while cspc regression remains at 13/13 PASS. |
| doc/fadd-decomposition-example.tex | Detailed worked example of straight-pipeline decomposition of a 290-line sequential IEEE 754 adder into 6 stages with cut-point identification, inter-stage types, and proof structure template. |
| doc/fadd-pipeline-synthesis-20260414.md | Synthesis report for sequential FP adder showing 43 places/19 transitions marked-graph with retiming achieving 1 cycle at T=20ns, while pipelined version is blocked by record-type limitations. |
| doc/fadd-pipeline-validation-20260414.md | Comprehensive validation report confirming an 8-stage pipelined IEEE 754 FP adder produces functionally equivalent results through 8 test vectors, with 2 bugs identified and 1 fixed. |
| doc/fadd-test-results-20260413.md | Test results for IEEE 754 floating-point addition showing 4 passing test cases after fixing a nondeterministic guard evaluation bug in special-case handling. |
| doc/fcast-port-syntax-reference.md | Detailed comparison of FCSP, FCAST, and CHP-3 port declaration syntax conventions, concluding that CAST-3's proposed syntax is a sensible hybrid. |
| doc/fcsp-chp3-gap-stmts.md | Gap analysis identifying 20 identical, 8 syntactically different, and 5 semantically different statement/expression constructs between FCSP and CHP-3. |
| doc/fcsp-chp3-gap-types.md | Type system comparison between FCSP and CHP-3 showing syntactic differences in integer types and CHP-3-only extensions (enumerations, represents types, ghost types). |
| doc/fcsp-chp3-sync-comparison.tex | Comparison of FCSP and CHP-3 synchronization primitives, concluding CHP-3 is a faithful superset with beneficial task/abort/ghost state extensions. |
| doc/fcsp-equivalence-tests-batch2.md | Report on 10 additional FCSP test cases ported to CHP-3 and compiled through the full pipeline, all passing with documented gaps in array-of-ports support. |
| doc/fcsp-equivalence-tests.md | Analysis of 5 FCSP test cases compiled through cast3c, showing the adapter correctly converts FCSP syntax to cspc format with equivalent statement structures. |
| doc/final-audit-20260414.md | Audit confirming sprint report accuracy with Lean build successful (82 targets, 5s), 24 sorry markers in proof files, and 156 commits with 42,397 lines inserted. |
| doc/fmul-pipeline-synthesis-20260414.md | Status report on FP multiply pipeline showing 6 files parse successfully but elaboration is blocked by record-type handling limitations. |
| doc/fp-comparative-study.tex | Comparative study positioning the CAST-3 FP adder against Berkeley HardFloat and FPnew, showing advantages in formal verification but maturity disadvantages. |
| doc/fp-compile-report.md | Compilation report showing 42 FP design files parse, 28 elaborate without warnings, but 1 cspc pipeline test crashes due to unresolved generic parameters. |
| doc/fp-nondet-verification.md | Verification testing showing nondeterministic guard shuffling doesn't affect IEEE 754 FP tests, identifying one potential Inf+(-Inf) overlap bug in FPAddGeneric. |
| doc/fp-package-structure.md | Investigation of FP design package structure showing fplib handles type-only exports correctly and cross-package imports work via cast3_search_path. |
| doc/fp-unit-feasibility.tex | Feasibility study for a parameterizable IEEE 754 FPU in CAST-3, proposing a 12-15 month phased plan with Phase 1 as a publishable proved-correct single-precision adder. |
| doc/fp-verification-report.tex | Report documenting universal proofs in Lean 4 for IEEE 754 FP addition and multiplication, where proof attempts revealed 2 real hardware bugs. |
| doc/fpadd-nondet-findings.md | Analysis of nondeterministic guard evaluation in FPAddGeneric revealing mutual-exclusivity violations for NaN+NaN and Inf+(-Inf) combinations. |
| doc/fpu-validation-20260413.md | Validation of FPU skeleton files showing all 4 FP design files parse and elaborate correctly with multi-file import resolution working. |
| doc/full-test-report-20260505.md | Comprehensive test report showing 214 of 1412 test cases completed with 59 passing (28% pass rate), identifying 124 build-error failures as the main blockers. |
| doc/ghost-language-types-study.tex | Design study proposing higher-level ghost variable types (sequences, sets, maps, option types) for formal verification with a phased implementation plan. |
| doc/glasser-summary.md | Summary of Chapter 5 from Glasser & Dobberpuhl's 1985 VLSI design text covering two-phase non-overlapping clocks, race-through prevention, and clock distribution. |
| doc/grammar-vs-manual-audit-2.md | Second round grammar audit resolving 13 of 13 previous discrepancies and identifying 9 new ones (like undocumented `&&`/`||` operators), with prioritized fixes. |
| doc/grammar-vs-manual-audit.md | Comprehensive audit of 18 discrepancies between the CAST-3 grammar and manual, including 8 dead-code productions, 6 missing manual features, and 4 undocumented grammar features. |
| doc/ground-truth-20260416.md | Baseline test results showing 657/668 parse pass, 50/69 compile pass, and significant gaps in multi-file import resolution and generic instantiation. |
| doc/ground-truth-20260416b.md | Re-run baseline after syntax migration with 657/657 non-negative files parsing, 50/69 compiling, and 20/22 coverage tests passing with improvements in procedure parameters. |
| doc/hse-reshuffling-vs-synchronous.tex | Technical analysis of synchronous pipeline control using valid/ready handshakes, skid buffers, and enable trees for CHP-to-RTL synthesis with detailed timing diagrams. |
| doc/implementation-plan-sprint2.tex | Multi-phase implementation plan covering 13 phases from parameter passing correctness through manual-only changes, with estimated scope of 65 test cases. |
| doc/index-sweep-concepts.md | Index of 87 core CHP-3 language terms with their primary definitions and cross-references in the manual, organized by category. |
| doc/index-sweep-syntax.md | Comprehensive syntax reference extracted from the manual including reserved words, operators, punctuation, special forms, type constructors, and built-in functions. |
| doc/INDEX.md | Catalog of 39 documentation files organized by category including core language docs, design studies, transformations, floating-point analysis, and status reports. |
| doc/interp-perf-after-hashtable.md | Report on hash-table environment rewrite that passes 118/120 tests but breaks interp-mips.scm compatibility with three specific issues. |
| doc/interp-performance-report.tex | Detailed performance analysis showing interpreter spends 47% of time in alist scanning, proposing remedies for 5-10x speedup through hash-table replacement. |
| doc/interpreter-compiler-delta.md | Inventory of 71 expression and 31 statement type differences between interpreter and compiler, identifying 4 critical deltas and 6 acceptable differences. |
| doc/interpreter-debugger-proposal.tex | Design proposal for a Scheme-based debugger integrated into the interpreter providing trace, watch, breakpoints, and call-stack features in ~480 lines. |
| doc/interpreter-gaps-2026-04-10.md | Gap analysis of 82 language features showing 41 implemented, 13 partial, 23 missing, and 5 N/A, with enum types and reduce expressions as top priorities. |
| doc/interpreter-gaps-20260421.md | Updated gap analysis listing 8 open items including 3 simulation builtins, 3 multi-process features, 1 FFI issue, and 1 intra-process parallelism limitation. |
| doc/interpreter-integration.md | Investigation of interpreter build status, multi-process design execution, four critical blockers, and integration path requirements. |
| doc/interpreter-opens-20260421.md | Categorized open items in CHP-3 interpreter covering statement gaps (task definitions, replicated selection), expression gaps (conditionals), and compiler path gaps. |
| doc/interpreter-opens-20260421.tex | LaTeX document cataloging 19 known open issues in the interpreter organized by CHP statements, expressions, scheduling/channels, FFI, elaborator, and compiler path. |
| doc/interpreter-performance.md | Performance profiling showing 170 expression evaluations per MIPS instruction with environment alist lookup as 47% bottleneck, proposing 7 tiered fixes with 1.5-20x speedups. |
| doc/interpreter-test-results-2026-04-10.md | Test results showing 16/16 interpreter tests passing with comprehensive coverage of operators, control flow, process structure, and data types. |
| doc/investigate-generics-20260419.md | Investigation revealing three independent generic instantiation implementations (generics.scm, elaborate.scm, cast3c-generics.scm) with divergence risks in constant folding. |
| doc/ips-benchmark-20260505.md | Benchmark results showing steady-state IPS of 132.5 KIPS with linear regression fit and analysis of 88x improvement from type narrowing fix. |
| doc/issue-56-study.md | Root cause analysis of 291 type test failures categorized into 6 problems: record field access (91), while-loop guards (61), output mismatches (39), parse failures (35), timeouts (11), and enum codegen (13). |
| doc/issue-tracker-audit-20260412.md | Comprehensive audit of open issues across the CAST-3 codebase showing 8 open issues, 12 completed, and 1 deferred across P0/P1/P2 and synthesis/proof categories. |
| doc/kyacc-shift-default-20260419.md | Technical analysis of kyacc's default behavior for resolving shift/reduce conflicts showing it defaults to REDUCE (opposite of standard yacc) and proposes a -shift-default flag fix. |
| doc/kyacc-shift-default-diff.md | Detailed diff specification for adding a -shift-default flag to kyacc across 4 source files to make shift the default for unresolved conflicts. |
| doc/lean-build-report-20260411.md | Build report showing 78 of 82 Lean modules successfully built with 4 failures due to missing Repr instance and anonymous struct notation issues. |
| doc/lean-extraction-audit.md | Coverage audit finding 94.6% extraction coverage across 129 CAST-3 constructs with 7 identified gaps (mostly low-impact). |
| doc/lean-extraction-report.md | Extraction status report stating that re-extraction of factored MIPS is blocked on multi-file elaboration support, but existing Lean proofs remain valid. |
| doc/lean-proof-status-2026-04-10.md | Status report confirming all 30 proof targets build cleanly with zero real sorry markers after language rework. |
| doc/lean-reextraction-final.md | Final report on MIPS re-extraction showing zero sorry in all MIPS files and demonstrating that procedure factoring enables trivial refinement proofs via simp. |
| doc/lean-status-20260416.md | Rebuild status after refactors showing Lean proofs survived intact with 8 total sorry markers (5 in FP proofs, 3 in excluded files). |
| doc/lean-status-20260418.md | Status update on multi-file MIPS elaboration showing 3 of 4 files parse/elaborate successfully, Lean extraction passes after 7 fixes, and all 20 proofs build. |
| doc/lrm-delta-channel-struct-packing.md | Documents the LRM gap where cspc implicitly packs/unpacks structs on channel send/receive operations without raising width mismatch errors. |
| doc/lrm-delta-channel-type-rules.md | Proposes clarifying LRM language to change "compatible" to "identical" for connected port types and formally specify send/receive type checking rules. |
| doc/lrm-delta-structural-identity.md | Detailed specification of structural type equivalence rules for CHP-3 matching Modula-3 semantics, clarifying exact type matching for VAR parameters and channels. |
| doc/lrm-mixed-replicated-guards.md | Documents grammar support for mixing ordinary and replicated guards in selection statements with rules for determinism and expansion semantics. |
| doc/manual-annotations-20260426.md | Handwritten corrections and annotations on the April 25 manual draft covering 30 issues including formatting, operator table updates, and critical BNF errors. |
| doc/manual-blocking-delta.md | Proposes documentation of blocking operations, wait statements, and procedure restrictions preventing blocking operations. |
| doc/manual-delta-bnf-missing.md | Specification of missing BNF productions for process blocks, subcells, PRS, external bindings, and compound assignments needed to match the manual prose. |
| doc/manual-delta-cast-runtime.md | Guidance for updating the M3 interop appendix to document the Cast* type hierarchy and runtime interfaces using SRC-RR-113 documentation style. |
| doc/manual-delta-chapter-reorg.md | Proposes reorganizing manual chapters to separate shared statements from CHP-only channel operations and structural subcells constructs. |
| doc/manual-delta-derived-interface.md | Specification of derived interfaces (parameterized instantiation with optional extension) requiring long form end Name. and updating REFERENCE file examples. |
