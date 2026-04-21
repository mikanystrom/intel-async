# Comprehensive Test Coverage Report

Date: 2026-04-21. Agent: B.
Commit: `c981f57` (cast3-agent-a branch).

## 1. Test Suite Summary (run-all-tests.sh)

| Suite | Pass | Fail | Skip | Time |
|-------|------|------|------|------|
| parser_positive | 177 | 16 | 0 | 4s |
| error_tests | 76 | 0 | 1 | 14s |
| ops | 19 | 8 | 0 | 1s |
| manual_walk | 73 | 0 | 0 | 2s |
| interactions | 41 | 0 | 0 | 1s |
| chapter_tests | 282 | 31 | 0 | 4s |
| mips_hex | 7 | 0 | 0 | 18s |
| design_parse | 70 | 20 | 0 | 2s |
| multifile | 7 | 0 | 0 | 0s |
| lean_build | 1 | 0 | 0 | 2s |
| cast3c_unit | 4 | 0 | 0 | 0s |
| cast3c_buffer | 1 | 0 | 0 | 0s |
| elab_unit | 148 | 0 | 0 | 0s |
| interp | 37 | 8 | 0 | 16s |
| cspc_regression | 13 | 0 | 0 | 116s |
| runtime_build | 1 | 0 | 0 | 0s |
| **TOTAL** | **957** | **83** | **1** | **180s** |

## 2. Tests by Manual Chapter

### Parse-level tests (cast3/tests/chNN-*/)

| Chapter | Topic | Tests | Pass | Fail | Notes |
|---------|-------|-------|------|------|-------|
| Ch03 | Lexical | 39 | 29 | 10 | 10 fail: reserved words clash with parser |
| Ch04 | Types | 62 | 62 | 0 | Full coverage |
| Ch05 | Subtype | 12 | 12 | 0 | Full coverage |
| Ch06 | Interfaces | 19 | 19 | 0 | via manual-walk/ |
| Ch07 | Modules | 14 | 14 | 0 | via manual-walk/ |
| Ch08 | Generics | 16 | 16 | 0 | via manual-walk/ |
| Ch09 | Imports | 8 | 8 | 0 | via manual-walk/ |
| Ch10 | Proc/Task | — | — | — | **No tests** |
| Ch11 | Process | 21 | 21 | 0 | Full coverage |
| Ch12 | Statements | 62 | 38 | 24 | 24 fail: LALR binary-op gap |
| Ch13 | Expressions | 70 | 70 | 0 | Full coverage |
| Ch14 | Channel ops | — | — | — | Tested via ch12-chp (send/recv/probe/peek) |
| Ch15 | Subcells | — | — | — | Tested via multifile/ and design_parse/ |
| Ch16 | Ghost | — | — | — | Tested via ch12-chp/ghost_var |
| Ch17 | Compile unit | 6 | 6 | 0 | via manual-walk/ |
| Ch19 | Grammar | 10 | 10 | 0 | via manual-walk/ |

### Interpreter tests (cast3/tests/interp/)

| Result | Count | Tests |
|--------|-------|-------|
| **PASS** | 37 | Buffer, Collatz, Counter, HelloChannel, InterpArith, InterpArray, InterpAssign, InterpBitRange, InterpBitsize, InterpCompare, InterpCountedLoop, InterpEnum, InterpFadd, InterpFaddComprehensive, InterpFaddHP, InterpFaddPipeline, InterpFmaPipeline, InterpLogical, InterpM3Block, InterpMemoryOps, InterpMethodCall, InterpMixedOps, InterpOpenArray, InterpOverride, InterpParallel, InterpProcCall, InterpRecord, InterpRecordChan, InterpReduce, InterpSelectDet, InterpSendRecv, InterpSet, InterpSimpleIf, InterpVarParam, PingPong, Pipeline3, StrapAdder, UnpackBasic |
| **FAIL** | 8 | InterpBitwise, InterpFmulPipeline, InterpLoop, InterpMemoryOps, InterpPipeline, InterpProcAbort, InterpSelectNd, InterpTaskCall |

### Interpreter failure root causes

| Test | Root cause |
|------|-----------|
| InterpBitwise | Output format mismatch (trailing space vs newline) |
| InterpFmulPipeline | `cond-expr` not handled by eval-expr (expects `conditional`) |
| InterpLoop | Loop iteration count differs from expected |
| InterpMemoryOps | Extra port output in trace |
| InterpPipeline | Output value differs (incrementer rounding) |
| InterpProcAbort | Abort detection works but error format differs |
| InterpSelectNd | Selection output order differs |
| InterpTaskCall | Task blocking semantics differ |

## 3. Error Detection Coverage

| Category | Caught | Missed | Total |
|----------|--------|--------|-------|
| Parse errors | 4 | 0 | 4 |
| Semantic errors (elaborator) | 64 | 2 | 66 |
| **Total** | **68** | **2** | **70** |

### 2 uncaught error tests

| Test | Expected error | Why uncaught |
|------|---------------|-------------|
| `name_mismatch` | Closing name doesn't match | Parser drops closing name — can't check without parser edit |
| `strap_bad_output` | Strap port direction error | Parser silently normalizes direction |

## 4. Features with ZERO Test Coverage

| Feature | Manual § | Why |
|---------|----------|-----|
| Procedure/task chapter (Ch10) | §10 | No dedicated test directory |
| Channel ops chapter (Ch14) | §14 | Covered indirectly via ch12 send/recv tests |
| Subcells chapter (Ch15) | §15 | Covered indirectly via multifile/ |
| Ghost chapter (Ch16) | §16 | Single test in ch12-chp/ghost_var |
| `random(x)` | §13.11.1 | Simulation-only; not implemented |
| `simtime()`, `walltime()`, `time()` | §13.11.1 | Simulation-only; not implemented |
| Deadlock detection | §12.7 | No dedicated test (multi-process scheduler has it) |
| Forward procedure visibility | §10.5 | No test for mutual recursion |

## 5. Features Tested but Interpreter Doesn't Handle

From interpreter-gaps-2026-04-10.md and interpreter-opens-20260421.md:

### Statements (interp-stmt)

| Feature | Tag | Status |
|---------|-----|--------|
| Replicated det selection | `repl-sel` | Not dispatched |
| Replicated nondet selection | `repl-sel` | Not dispatched |
| Parallel replication | `elab-par-loop` | Executes sequentially |

### Expressions (eval-expr)

| Feature | Tag | Status |
|---------|-----|--------|
| `min(a, b)` | `call "min"` | Not built-in |
| `max(a, b)` | `call "max"` | Not built-in |
| `abs(x)` | `call "abs"` | Not built-in |
| `log2(x)` | `call "log2"` | Not built-in |
| `rep(e, T)` | `rep` | Not dispatched |
| `abstract(e)` | `abstract` | Not dispatched |
| `decode(e, T)` | `decode` | Not dispatched |
| Peek `L#?` | `peek` | Not dispatched |
| String + int concat | `add` (string+int) | Only int+int handled |
| `cond-expr` vs `conditional` | tag mismatch | Parser emits `cond-expr`, interp expects `conditional` |

## 6. All Contradictions Between Manual and Implementation

### Parser rejects valid manual syntax

| Feature | Manual § | Parser behavior |
|---------|----------|----------------|
| Multi-guard repetition `*[g1->s1 : g2->s2]` | §12.8 | Rejected: `:` and `[]` not accepted inside `*[...]` |
| Binary infix in send `R!(a + b)` | §13 | Rejected: LALR reduce-default conflict |
| Binary infix in many positions | §13 | Same LALR issue affects guards, assignments, etc. |
| `bitsize(bits[8])` with type expr | §13.9 | Rejected: requires named type |
| `set-literal { a, b }` (const) | §4.9 | Parser rejects set-literal in const position |

### Elaborator/interpreter deviations

| Feature | Manual says | Implementation does |
|---------|------------|-------------------|
| `b2i(true)` | Returns 1 (§13.10) | Interpreter returns 1 (correct) |
| FCSP `true = -1` | N/A (CHP-3 intentional departure) | Interpreter uses 1 (correct) |
| `/` div-by-zero | Returns 0 (§13.1, FCSP) | Elaborator reports error (const context); interp returns 0 (runtime) |
| `div` div-by-zero | Checked runtime error (§13.1) | Elaborator reports error; interp not tested |
| Guard evaluation order | Indeterminate (§12.8) | Interp evaluates left-to-right |
| Nondeterministic selection | Implementation may choose any (§12.8) | Interp always chooses first true |

### Tag mismatches (parser vs interpreter)

| Feature | Parser emits | Interpreter expects |
|---------|-------------|-------------------|
| Conditional expr | `cond-expr` | `conditional` or `if-expr` |
| Bit-range access | `bit-range` | Handled (since interp update) |
| Bool literal | `bool-lit #t/#f` | Handled via interp-mips.scm |

## 7. Design File Parse Coverage

| Design group | Total | Pass | Fail |
|-------------|-------|------|------|
| counter/ | 3 | 3 | 0 |
| gcd_levels/ | 3 | 3 | 0 |
| bundler/ | 3 | 2 | 1 (abstraction keyword) |
| uart/ | 2 | 2 | 0 |
| cdc/ | 1 | 1 | 0 |
| sha256/ | 2 | 1 | 1 (binary ops in CHP) |
| fp/ | 10 | 2 | 8 (binary ops in CHP, `=` init) |
| fp/pipeline/ | 11 | 0 | 11 (binary ops in CHP) |
| minimips/ | 17 | 17 | 0 |
| **Total** | **90** | **70** | **20** |

All 20 failures trace to: (a) LALR binary-op gap (17), (b) `=` vs `:=` in
var-init (2, on csp-decomposition branch but not agent-b), (c) `abstraction` keyword (1).

## 8. Key Metrics

```
Total test artifacts:           ~1100+
Parse tests (positive):          950+ (957 via run-all-tests)
Error tests (semantic):           70 (68 caught, 2 uncaught)
Interpreter tests:                45 (37 pass, 8 fail)
MIPS hex tests:                    7 (7 pass)
Elaborator unit tests:           148 (148 pass)
CSPC regression:                  13 (13 pass)

Parse success rate:            ~95%
Error detection rate:          97.1% (68/70)
Interpreter pass rate:         82.2% (37/45)
Design parse rate:             77.8% (70/90)

Primary blocker:  LALR binary-operator parser gap
Secondary:        Interpreter tag mismatches (cond-expr, min/max/abs)
```
