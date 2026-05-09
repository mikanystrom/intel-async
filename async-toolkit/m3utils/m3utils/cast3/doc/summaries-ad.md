# Document Summaries (cast3/doc/)

| File | Summary |
|------|---------|
| review-consistency-20260419.md | Manual review identifying 7 contradictions, 3 stale references, and 3 undefined terms in the Cast3 manual. |
| review-delta-status-20260419.md | Status check of all delta application files against the current Cast3 manual showing which changes have been applied. |
| review-elab-modules-20260419.md | Review of the elaborator module system covering self-export enforcement and related implementation details. |
| review-elab-types-20260419.md | Critical analysis of the elaborator's type system implementation in types.scm and elaborate.scm. |
| review-elaborate-agent-d.md | Agent D's formal verification review of Agent B's elaboration libraries and synthesis backend. |
| review-expressions-vs-fcsp.md | Comparison of CHP-3 and FCSP manual expression specifications to identify inconsistencies. |
| review-ffi-20260419.md | Quality review of FFI/FPI demonstration files in the interop test directory. |
| review-grammar-20260419.md | Identification of 16 grammar/semantic-action mismatches and 5 LALR conflicts blocking parser build. |
| review-grammar-fix-attempt-20260419.md | Documentation of attempted fixes to align grammar with manual on module extends and channel keywords. |
| review-interop-design-20260419.md | Critical analysis of Foreign Function/Process Interface design including CastPort blocking API realism. |
| review-lean-20260419.md | Summary of Lean proof status showing 7 files with sorry markers and 3 axioms across 99 total files. |
| review-lean-agent-a.md | Agent A's review of Agent D's Lean formalization covering Basic.lean and other core modules. |
| review-manual-vs-reference-20260419.md | Verification that manual syntactic conventions match the golden REFERENCE files for structure and generics. |
| review-mips-20260419.md | Review of MIPS implementation files including ArithOps, MipsTypes, MipsExecute, and MipsSeq specifications. |
| review-modules-vs-m3.md | Verification of CHP-3 module system features against Modula-3 language definition (SRC-RR-52). |
| review-parseext-20260419.md | Line-by-line correctness check of semantic actions in cast3ParseExt.e against cast3.y grammar productions. |
| review-parser-agent-c.md | Agent C's review confirming the parser is solid with 35 passing positive tests and rejection of 3 of 15 negative tests. |
| review-statements-vs-fcsp.md | Comparison of CHP-3 and FCSP manual statement specifications identifying syntax and semantic differences. |
| review-test-coverage-20260419.md | Analysis of test coverage gaps organized by manual chapter structure. |
| review-test-quality-20260419.md | Comprehensive quality assessment of 74 test files in cast3/tests/manual-walk with metrics on expected outputs. |
| review-triage-findings.md | Consolidated triage decisions from four cross-manual reviews (types, expressions, statements, modules vs standards). |
| review-types-vs-fcsp.md | Detailed comparison of CHP-3 and FCSP type systems identifying gaps like integer type naming mismatches. |
| review2-arith-bitwise.md | Narrow review of arithmetic and bitwise operator specifications comparing CHP-3 vs FCSP manuals. |
| review2-communication.md | Comparison of communication statement syntax (send, receive, rendezvous) across CHP-3 and FCSP standards. |
| review2-composite-types.md | Review of composite and special types (records, arrays, enums, sets, strings) declaration and operations in CHP-3 vs FCSP. |
| review2-control-flow.md | Analysis of control flow features (selection, repetition, loops, guards, deadlock) comparing CHP-3 and FCSP specifications. |
| review2-grammar-communication.md | Grammar consistency check of communication syntax across manual prose, BNF, and parser grammar. |
| review2-grammar-composite-types.md | Grammar consistency verification of composite type syntax across manual prose, BNF, and parser grammar. |
| review2-grammar-expressions.md | Reviews parser grammar expression productions against the CHP-3 manual for consistency. |
| review2-grammar-intf-mod.md | Compares structural productions in the parser grammar to the CHP-3 manual for interfaces and modules. |
| review2-grammar-scalar-types.md | Audits scalar type syntax consistency between the CHP-3 manual and parser grammar. |
| review2-grammar-special-functions.md | Examines built-in functions and keywords in the manual versus grammar and lexer. |
| review2-grammar-statements.md | Validates CHP-3 statement syntax against the cast3.y parser grammar. |
| review2-imports-generics.md | Compares CHP-3 imports and generics features against the Modula-3 specification (SRC-RR-52). |
| review2-intf-mod-exports.md | Analyzes CHP-3 interface/module/exports constructs against Modula-3 specifications. |
| review2-scalar-types.md | Reviews native scalar types (nat, int, bits, sbits, bool) consistency between CHP-3 and FCSP. |
| review2-special-functions.md | Compares CHP-3 special functions and built-ins against the FCSP manual. |
| review2-triage.md | Documents decisions from review round 2 triage walk-throughs with the user. |
| rework-plan-20260409.tex | Plan for reworking the CAST-3 compiler and language infrastructure dated April 9, 2026. |
| riscv-study.md | Feasibility study for porting an existing MIPS R3000 specification to RISC-V RV32I. |
| rtl-simulation-validation-20260414.md | Reports RTL simulation validation results using Verilator 5.028. |
| rv32-proposal.tex | Proposal for RISC-V 32-bit ISA support in the CAST-3 framework. |
| scm-paren-scan.md | Documents a parenthesis syntax check across recently modified Scheme files. |
| semantic-checking-audit.tex | Audit of semantic checking coverage in the CAST-3 compiler pipeline. |
| semantic-error-audit-20260420.md | Audits 61 test files to verify the elaborator catches expected semantic errors. |
| semantic-errors-audit.md | Comprehensive audit documenting semantic error handling principles and categorization. |
| semantic-test-stress-results-20260411.md | Reports results from semantic error stress testing on commit ce44f1f82. |
| sha256-universal-proof-assessment.md | Evaluates feasibility of universal Lean 4 proofs for RTL-spec equivalence of SHA-256. |
| side-effect-funcs-study.md | Analyzes CHP-3's split of functions into pure procedures versus side-effecting tasks. |
| sign-ext-bug-report.tex | Bug report on incorrect sign extension behavior in the MIPS model. |
| source-code-review-20260414.md | Style review of MIPS and floating-point designs across 9 source files. |
| sprint-report-20260414.tex | End-of-sprint status report covering April 11--14, 2026. |
| sprint2-perf-results.md | MIPS performance benchmark results on the ARM64\_DARWIN platform. |
| stack-allocated-mpz.tex | Study of stack-allocated GMP integers to reduce Mpz.New() allocation overhead. |
| study-ffi-20260421.md | Architecture study of FFI integration in the CHP-3 interpreter using sstubgen. |
| study-ffi-20260421.tex | LaTeX version of the FFI architecture study for foreign function interface support. |
| study-fp-proofs.tex | Study of floating-point proof strategies for CAST-3 designs. |
| study-intra-par-20260421.md | Study of intra-process parallelism behavior of the CHP parallel composition operator in the interpreter. |
| style-review-mips-fp-20260414.md | Code style review of MIPS and floating-point design files dated April 14, 2026. |
| svfe-gaps.md | Notes on gaps and issues in the CAST-3 synthesis pipeline with the svfe binary tool. |
| synthesis-validation-20260414.md | Validation report showing all 6 test designs successfully synthesize through the complete marked-graph pipeline. |
| task-interp-hashtable-env.md | Task to replace the interpreter's association-list environment with hash tables for performance. |
| task-manual-revision.md | Task outlining manual revision work for CAST-3/CHP-3 documentation with handwritten annotations as reference. |
| technical-opens.md | Prioritized list of unresolved technical gaps blocking real-design work as of April 2026. |
| test-baseline-20260502.md | Type system test baseline showing 150/422 pass (36%) with top compile-error patterns identified. |
| test-coverage-20260414.md | Coverage report matrix for CHP constructs with test counts across parser, interpreter, designs, and Lean. |
| test-coverage-report-B.md | Comprehensive test coverage report from April 21, 2026 showing test suite results. |
| test-curation-20260421.md | Test curation summary with pass/fail/skip statistics across parser, error, ops, and interpreter test categories. |
| test-curation-report.md | Inventory of .cast3 test files organized by directory. |
| test-results-20260505.md | End-to-end test results from May 5, 2026 showing 46% pass rate (111/241 tests). |
| test-sweep-20260418.md | Test sweep summary from April 18, 2026 covering 907 .cast3 files with PASS/XFAIL/XPASS classifications. |
| todo-doc-agent.md | TODO list for documentation changes with 8 items remaining as of April 18, 2026. |
| todo-manual-parser.md | Combined TODO for manual and parser fixes from user decisions and review reports dated April 17, 2026. |
| transformation-literature-review.tex | Survey of CHP transformation methods for the CAST-3 multi-level verification framework. |
| type-mapping.tex | Documents the mapping between CAST-3 types and their Modula-3 runtime representations. |
| type-test-failure-taxonomy.tex | Categorization and analysis of type test failures by root cause. |
| unified-pipeline-transformations.tex | Design document for unified pipeline transformations in the CAST-3 compiler. |
| validation-a-20260413.md | Validation report by Agent B on April 13 covering subcells refactor, SVA, and documentation. |
| validation-b-20260413.md | Validation report by Agent D on April 13 for Agent B's Lean extraction work. |
| validation-c-20260413.md | Validation report by Agent A on April 13 for Agent C's ghost Seq/Set implementation. |
| validation-d-20260413.md | Validation report by Agent C on April 13 for Agent D's marked-graph IR study and documentation. |
| validation-report.md | Comprehensive validation report from April 9 on the csp-decomposition branch covering parser, elaborator, and Lean results. |
| verification-status-2026-04-08.md | Elaborator verification status report from April 8 covering error test results. |
| warnings-study.md | Study of compiler warnings finding 6,187 unique warnings in a clean MiniMIPS build. |
