# Interpreter CHP Capability Audit

Audit of the cast3 interpreter's coverage of CHP-3 constructs,
test infrastructure, and gaps relative to the compiled test suite.

## Part 1: Interpreter Test Inventory

**Location:** `cast3/tests/interp/`

- 165 `.cast3` test files
- 157 `.expected-output` files (8 `param_*` tests are WIP, no expected output)
- 4 `.run` custom runner scripts (debugger tests + MIPS)
- 3 `.inputs` files (pre-seeded channel values)
- 17 hex programs in `hex/` subdirectory (MIPS pipeline simulation)

### Test runner

- `cast3/scripts/run-interp.sh` — single-test runner (parse -> elaborate -> interp)
- `cast3/scripts/run-interp-tests.sh` — batch harness (PASS/FAIL/SKIP)

### Tests by category

| Category | Count | Examples |
|----------|-------|---------|
| Pure computation | ~30 | InterpArith, InterpBitwise, InterpBitRange, InterpCompare, InterpBuiltins |
| Records/constructors | ~15 | InterpRecord, ConstructorPositionalRecord, RecordConstructorNamed |
| Procedures/tasks | ~20 | InterpProcCall, ParamIn/Out/InOut, param_scalar_*, param_array_* |
| Channel operations | ~20 | InterpSendRecv, HelloChannel, Buffer, PingPong, Pipeline3 |
| Selections | ~15 | InterpSelectDet, InterpSelectNd, ReplDetSel*, SelDetElse |
| Loops | ~10 | InterpLoop, InterpCountedLoop, Collatz, Counter |
| Parallel composition | ~5 | InterpParallel, InterpParChanDeadlock, InterpParNested |
| Scope/blocks | ~8 | InterpScopeNested, InterpScopeShadow, InterpM3Block |
| Pack/unpack/repr | ~20 | PackUnpack*, rep-basic, abstract-basic, decode-basic |
| Enum operations | ~5 | InterpEnum, OrdValRound |
| Set operations | ~3 | InterpSet |
| Conditional expr | ~5 | InterpCondExpr, CondExprTrue/False/Nested |
| Reduce expressions | ~2 | InterpReduce |
| Default init | ~4 | default_init_bool/nat/enum/nat_range |
| Var inference | ~7 | VarInfer* |
| Simulation builtins | ~5 | simtime-basic, walltime-positive, InterpSimBuiltins |
| Debug/trace | ~4 | debug_break_test, debug_trace_buffer, debug_watch_counter |
| FFI | ~2 | InterpFFIScheme |
| Open array | ~3 | InterpOpenArray, param_open_array* |
| MIPS simulation | 1+17hex | mips-trivial + hex programs |

## Part 2: Feature Coverage Matrix

| Feature | Interp support | Test? | Notes |
|---------|---------------|-------|-------|
| assign | Full | Yes | id, array-access, member-access lvalues |
| ghost-assign | Full | Yes | ghost-* tests in types/ suite |
| send/recv | Full (rendezvous) | Yes | True blocking rendezvous + deadlock detection |
| recv-discard | Full | Yes | recv-discard-basic/loop/multi/sync |
| probe (#ch) | Full | Yes | InterpProbeMulti, multi-probe |
| selection (det) | Full | Yes | InterpSelectDet, SelDetElse, SelDetOneTrue |
| selection (ndet) | Full | Yes | InterpSelectNd, NdetRandomGuard |
| simple-if | Full | Yes | InterpSimpleIf |
| do-loop (guarded) | Full | Yes | InterpLoop, Collatz |
| infinite loop | Full | Yes | LoopDesugar |
| counted loop | Full | Yes | InterpCountedLoop, Counter |
| replicated det sel | Full | Yes | ReplDetSel* (6 variants) |
| replicated ndet sel | Full | Yes | ReplNondetSelBasic, ReplSelChannel |
| parallel composition | Full | Yes | InterpParallel, InterpParNested |
| par w/ channels | Full | Yes | InterpParChanDeadlock (rendezvous) |
| skip | Full | Yes | (trivial) |
| abort | Full | Yes | InterpProcAbort |
| print | Full | Yes | Supports `\n`, `\t` escapes |
| assert | Full | Yes | fatal on false |
| blocks (var/begin/end) | Full | Yes | InterpM3Block, InterpScopeNested |
| procedure call | Full | Yes | InterpProcCall, param_* (20+ tests) |
| task call | Full | Yes | InterpTaskCall |
| parameter modes (-/+/+-) | Full | Yes | ParamIn/Out/InOut, param_scalar_* |
| record field access | Full | Yes | InterpRecord |
| array access | Full | Yes | InterpArray |
| bit-range | Full | Yes | InterpBitRange |
| pack/unpack | Full | Yes | PackUnpack* (9 variants) |
| rep/abstract/decode | Full | Yes | rep-basic/gray/onehot, abstract-basic, decode-basic |
| ghost var/assign | Full | Yes (types/) | 11 ghost-* tests in compiled suite |
| set operations | Full | Yes | InterpSet (union, intersect, member, etc.) |
| reduce expressions | Full | Yes | InterpReduce |
| conditional expr | Full | Yes | CondExpr* (4 variants) |
| open array params | Full | Yes | InterpOpenArray, param_open_array* |
| b2i/i2b/ord/val | Full | Yes | OrdValRound, InterpEnum |
| first/last/number | Full | Yes | InterpEnum, InterpOpenArray |
| succ/pred | Full | Yes | InterpEnum |
| nondet expression | Full | Yes | NdetRandomGuard |
| random()/simtime() | Full | Yes | InterpSimBuiltins, simtime-* |
| external procedure (FFI) | Full | Yes | InterpFFIScheme |
| debug break/trace/watch | Full | Yes | debug_break_test, debug_trace_buffer, debug_watch_counter |
| multi-process scheduling | Full | Yes | HelloChannel, Buffer, Pipeline3, PingPong |
| deadlock detection | Full | Yes | InterpParChanDeadlock |
| pragma | **NOT supported** | No | Falls to unknown-statement error |
| elab-if (structural) | **NOT supported** | No | Not handled as statement tag |
| recv-expr (in expr) | **NOT supported** | No | Hard error — must hoist to stmt |
| peek-expr (in expr) | **NOT supported** | No | Hard error |
| complex lvalues | **NOT supported** | No | Beyond id/array/field — error |

## Part 3: Known Limitations

### Hard errors (explicit "not supported")

| Location | Error | Impact |
|----------|-------|--------|
| interp.scm:1442 | `recv-expr not supported in expression context` | Cannot write `x := ch?` inline; must use `ch?x; ...` |
| interp.scm:1444 | `peek is a channel primitive without a direct interp model` | Peek not usable in expressions |
| interp.scm:2551 | `Complex lvalue not yet supported` | Cannot assign to nested array-of-record or similar |
| interp.scm:2136 | `bitsize: unsupported type` | Fallback for unrecognized types |
| interp.scm:3085 | `Unknown statement` | Any unrecognized tag (including `pragma`) |

### Parser-induced degradations

`tests/interp/CONTRADICTIONS.md` documents 13 tests that were
"degraded" due to parser binary-op handling changes. These tests
exist but may produce different output than originally designed.

### Missing features

- **`pragma`** — not handled; would need a case in interp-stmt
- **`elab-if`** — structural if-then-else not evaluated at interp time
- **`recv-expr` / `peek-expr`** — no support for channel ops in expression position

### Channel semantics

The interpreter implements **true blocking rendezvous**:
- Single-process mode: channels pre-loaded from `.inputs` files
- Multi-process mode: round-robin scheduler with `try-rendezvous!`
  matching pending sends with pending recvs
- `*interp-sim-time*` increments on each rendezvous
- Deadlock detection: reports which processes are blocked on which channels

### Merge conflict in interp-debug.scm

Lines 230-242 of `interp-debug.scm` contain an unresolved git merge
conflict between `call`/`sequence` tags and `apply`/`seq` tags in
the `pp-stmt` pretty-printer.

## Part 4: Interpreter vs Compiler Test Gap

### Compiled suite (cast3/tests/types/): 597 tests

| Category | Compiled tests | Interp tests | Gap |
|----------|---------------|--------------|-----|
| Records | 102 | ~15 | Compiled has far more edge cases |
| Replicated sel/loop | 60+ | ~12 | Compiled has extensive replication coverage |
| Type errors | 65+ | 0 | **No interp error tests** |
| Procedures | 39 | ~20 | Reasonable coverage both sides |
| While/do-loops | 33 | ~10 | Compiled has more variants |
| Selections | 32 | ~15 | Comparable |
| Set operations | 31 | ~3 | **Major gap** — compiled has 28 more |
| Enum operations | 29 | ~5 | Compiled has much more |
| Scoping | 28 | ~8 | Compiled has more depth |
| Ghost state | 11 | 0 | **No interp ghost tests** |
| Init/default | 20 | ~4 | Compiled has more variants |
| Nondet channels | 15 | ~5 | Compiled has more |
| Repr/encoding | 6 | ~5 | Comparable |
| Pack/unpack | ~10 | ~10 | Good coverage both sides |
| Type bounds/const | 30+ | 0 | **No interp const-expr tests** |
| Open array | 3 | ~3 | Comparable |

### Features tested compiled but NOT interpreted

1. **Type error rejection** — 65+ `typerr-*` tests verify compile-time
   errors.  The interpreter doesn't have equivalent error-expectation tests.
2. **Ghost state** — 11 compiled ghost tests, 0 interpreter ghost tests.
3. **Set operations depth** — compiled has 28 set tests vs 3 interpreted.
4. **Enum edge cases** — compiled has 24 more enum tests.
5. **Const expression evaluation** — 30+ `type-bound-*` tests have no
   interpreter equivalent.

### Features tested interpreted but NOT compiled

1. **Debug infrastructure** — break/trace/watch only testable in interp.
2. **FFI/external procedures** — only in interp tests.
3. **Simulation builtins** (simtime, walltime, random) — only in interp.
4. **MIPS pipeline** — only via interp + hex programs.
5. **Conditional expressions** — interp has 5 tests, compiled has 0.

## Part 5: Priority Ranking

### High priority (gaps that affect correctness assurance)

1. **Fix merge conflict in interp-debug.scm** — lines 230-242.
   Active bug in a loaded file.

2. **Add `pragma` handling** — even if just `skip`, it shouldn't
   crash.  One-line fix in interp-stmt dispatch.

3. **Add `elab-if` handling** — needed for structural conditionals
   in multi-file elaboration.

### Medium priority (test coverage gaps)

4. **Add ghost state interp tests** — 0 tests currently; ghost
   operations ARE implemented in the interpreter, just untested.

5. **Add set operation interp tests** — only 3 tests for a fully
   implemented feature.  Port patterns from compiled suite.

6. **Add type error interp tests** — verify the interpreter rejects
   programs the compiler rejects.

7. **Add enum edge case tests** — port from compiled suite.

### Low priority (nice to have)

8. **Complete the 8 WIP param_* tests** — add expected output.

9. **Add const-expression evaluation tests** — verify elaboration-time
   evaluation matches compiled behavior.

10. **Document CONTRADICTIONS.md resolution** — decide whether the
    13 degraded tests should be updated or restored.
