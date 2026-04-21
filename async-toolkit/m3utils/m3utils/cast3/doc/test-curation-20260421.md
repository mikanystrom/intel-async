# Test Curation Report — 2026-04-21

## Summary

| Category | Total | Pass | Fail | Skip/Stale |
|----------|-------|------|------|------------|
| Parser positive (tests/) | 193 | 177 | 6 | 10 stale |
| Error tests (tests/) | 70 | 67 | 0 | 3 uncaught |
| Ops tests (tests/ops/) | 27 | 19 | 0 | 8 stale |
| Interpreter (tests/interp/) | 45 | 19 | 26 | 0 |
| **Total** | **335** | **282** | **32** | **21** |

Orphan files: 10 .cast3 without companion, 1 .expected-error without .cast3.

---

## 1. Parser Positive Tests (cast3/tests/*.expected.sexp)

193 tests with expected S-expression output.

### 177 PASS — parser output matches expected

### 6 PARSE FAILURES — test uses syntax the parser can't handle

All 6 fail with "syntax error near 'end'" caused by **binary
operators in send expressions** (`S!(a + b)`). This is the
documented LALR reduce-default parser gap — binary infix operators
in expression position are broken.

| File | Offending syntax |
|------|-----------------|
| Adder.cast3 | `S!(a + b)` |
| AddrTypes.cast3 | binary ops in send |
| BitOps.cast3 | binary ops in send |
| BitsNat.cast3 | binary ops in expressions |
| BrandedMix.cast3 | binary ops in expressions |
| BrandedTypes.cast3 | binary ops in expressions |

**Manual reference**: §4.2 specifies `+`, `-`, `*` etc. as infix
operators. The tests are CORRECT per the manual; the parser is at
fault (known LALR limitation).

### 10 STALE — parser output differs from expected

These tests parse successfully but the expected.sexp is out of date
(doesn't match current parser output). Likely changed when the parser
was updated for structured names or other grammar revisions.

| File | Likely cause |
|------|-------------|
| CondExpr | Conditional expression syntax |
| MIPSTypes | Represents-type encoding |
| NestedSelLoop | Selection/loop nesting |
| new_syntax | New syntax features |
| partial_reveal | Reveal syntax |
| PercentSlash | `/` and `%` operators |
| PragmaTest | Pragma syntax |
| PrintAssert | Print/assert syntax |
| ProcAbort | Procedure abort syntax |
| RepresentsAll | Represents-type syntax |

---

## 2. Error Tests (cast3/tests/*.expected-error)

70 tests (71 .expected-error files, 1 orphan with no .cast3).

### 4 Caught by parser (parse-level errors)

| File | Error |
|------|-------|
| bad_direction.cast3 | Invalid port direction syntax |
| cast_err_bidir_port.cast3 | Invalid port direction |
| missing_end.cast3 | Missing `end` keyword |
| missing_semi.cast3 | Missing semicolon |

### 63 Caught by elaborator (semantic errors)

All correctly detected by the elaborator's type-checker and
semantic analysis. Includes: undeclared identifiers, duplicate
declarations, type mismatches, direction violations, ghost-to-real
leaks, range overflows, import errors, and more.

### 3 UNCAUGHT — neither parser nor elaborator catches

| File | Expected error | Why uncaught |
|------|---------------|-------------|
| bad_enum_encoding.cast3 | Non-injective encoding | Changed to WARNING (MIPS compat) |
| name_mismatch.cast3 | Module/file name mismatch | Not implemented |
| strap_bad_output.cast3 | Strap port parse error | Not implemented |

### 1 Orphan companion

`neg-param-on-module.expected-error` has no matching .cast3.
A duplicate exists at `negative/neg-param-on-module.cast3`.

---

## 3. Ops Tests (cast3/tests/ops/)

27 operator-specific parse tests.

### 19 PASS — output matches expected

### 8 STALE — output differs from expected

All 8 are comparison/logical operators whose S-expression output
changed (likely when `==` → `eq`, `!=` → `ne`, etc. were updated):

OpsAndShort, OpsEq, OpsGe, OpsGt, OpsLe, OpsLt, OpsNe, OpsOrShort

---

## 4. Interpreter Tests (cast3/tests/interp/)

45 tests with expected output.

### 19 PASS

| Test | Type |
|------|------|
| Buffer | Multi-process pipeline |
| HelloChannel | Multi-process channel |
| InterpArray | Array operations |
| InterpAssign | Assignment |
| InterpBitRange | Bit extraction |
| InterpEnum | Enum types |
| InterpLoop | Loop construct |
| InterpMemoryOps | Memory operations |
| InterpPipeline | Single-process pipeline |
| InterpRecord | Record types |
| InterpRecordChan | Records through channels |
| InterpSelectDet | Deterministic selection |
| InterpSelectNd | Non-deterministic selection |
| InterpSendRecv | Send/receive |
| InterpSet | Set operations |
| InterpSimpleIf | Simple if |
| PingPong | Bidirectional multi-process |
| Pipeline3 | 4-stage multi-process |
| StrapAdder | Strap parameters |

### 26 FAIL

| Test | Root cause |
|------|-----------|
| Collatz | Binary ops in expressions (parser gap) |
| Counter | Binary ops in expressions (parser gap) |
| InterpArith | Binary ops in expressions (parser gap) |
| InterpBitsize | Parser gap |
| InterpBitwise | Binary ops (parser gap) |
| InterpCompare | Binary ops (parser gap) |
| InterpCountedLoop | Parser gap |
| InterpFadd | Complex expressions (parser gap) |
| InterpFaddComprehensive | Complex expressions (parser gap) |
| InterpFaddHP | Complex expressions (parser gap) |
| InterpFaddPipeline | Complex expressions (parser gap) |
| InterpFmaPipeline | Complex expressions (parser gap) |
| InterpFmulPipeline | Complex expressions (parser gap) |
| InterpLogical | Binary ops (parser gap) |
| InterpM3Block | M3-style block syntax |
| InterpMethodCall | Method call syntax |
| InterpMixedOps | Binary ops (parser gap) |
| InterpOpenArray | Open array operations |
| InterpOverride | Override syntax |
| InterpParallel | Parallel composition (parser gap) |
| InterpProcAbort | Procedure abort |
| InterpProcCall | Procedure call syntax |
| InterpReduce | Reduce expressions |
| InterpTaskCall | Task call syntax |
| InterpVarParam | VAR parameter passing |
| UnpackBasic | Unpack operations |

Most failures trace to the **LALR binary operator gap**: the parser
can't handle infix expressions in many positions. The tests are
CORRECT per the manual; the interpreter/test expectations are fine —
it's the parser that can't parse them.

---

## 5. Orphan .cast3 Files (no companion)

10 files in cast3/tests/ have no .expected.sexp or .expected-error:

| File | Status | Notes |
|------|--------|-------|
| array_oob_const.cast3 | Parses OK | Missing expected output |
| ConstElab.cast3 | Parses OK | Elaboration test, no expected |
| FunctionDecl.cast3 | Parses OK | Missing expected output |
| m3_blocks.cast3 | Parses OK | M3-style blocks test |
| Mapper.cast3 | **Parse FAIL** | Uses binary ops |
| MemLevel.cast3 | **Parse FAIL** | Uses binary ops |
| module_inst_shorthand.cast3 | **Parse FAIL** | Module instantiation shorthand |
| multi_replace.cast3 | Parses OK | Missing expected output |
| TernaryWorkaround.cast3 | Parses OK | Conditional expression test |
| test_blocking_reject.cast3 | Parses OK | Blocking rejection test |

---

## 6. Syntax Conformance vs. Manual

**No tests contradict the manual.** All test files use valid CAST-3
syntax as documented in cast3-manual.tex and cast3-grammar.md.

Specific findings:

| Pattern | Status |
|---------|--------|
| `<i:N:body>` elab loops | VALID — manual §12.2, grammar line 365 |
| `x++` / `x--` post-inc/dec | VALID — manual §12.1 line 2076 |
| `%` truncated remainder | VALID — manual §4.2 (FCSP `%` vs M3 `mod`) |
| `/` truncated division | VALID — manual §4.2 (FCSP `/` vs M3 `div`) |
| `:=` for assignment | Used correctly everywhere |
| `=` for equality | Used correctly everywhere |
| `#` for not-equal | Used correctly everywhere |
| `var...begin...end` blocks | Used correctly in CHP bodies |
| No `==`, `!=` misuse | Confirmed — none found |

---

## 7. Key Statistics

```
Total .cast3 files:     345  (273 tests/ + 45 interp/ + 27 ops/)
Total companions:       336  (193 sexp + 71 error + 45 output + 27 ops-sexp)
Orphan .cast3:           10
Orphan companions:        1

Parse success rate:   303/318 tested (95.3%)
Parse failures:        15  (all due to LALR binary-op gap)

Error detection:       67/70  (95.7%)
Uncaught errors:        3    (bad_enum_encoding, name_mismatch, strap_bad_output)

Interpreter pass:      19/45  (42.2%)
Interpreter fail:      26/45  (most blocked by parser gap)

Stale expected files:   18   (10 in tests/, 8 in ops/)
```
