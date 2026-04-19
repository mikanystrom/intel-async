# Critical Review: Test Coverage Gaps

Date: April 19, 2026
Reviewer: Agent C
Sources: test directories, doc reports, manual chapter structure

---

## 1. Tests Per Manual Chapter

| Ch | Title | Test Dir | Tests | Status |
|----|-------|----------|-------|--------|
| 1 | Introduction | — | — | N/A (conceptual) |
| 2 | Elaboration and Execution | — | 0 | **NO TESTS** |
| 3 | Lexical Structure | ch03-lexical | 39 | OK |
| 4 | Types | ch04-types | 57 | OK (but 56 orphans) |
| 5 | Subtype Relationship | ch05-subtype | 12 | OK |
| 6 | Interfaces | — | 0 | **NO DEDICATED DIR** |
| 7 | Modules | — | 0 | **NO DEDICATED DIR** |
| 8 | Generics and Parameters | — | 0 | **NO DEDICATED DIR** |
| 9 | Imports | — | 0 | **NO DEDICATED DIR** |
| 10 | Procedures and Tasks | ch10-procs | 28 | OK |
| 11 | Process Bodies | ch11-process | 21 | OK |
| 12 | CHP Statements | ch12-chp | 55 | OK (but 55 orphans) |
| 13 | Expressions | ch13-expr | 61 | OK (but 61 orphans) |
| 14 | Ghost State and Contracts | ch14-ghost | 12 | OK |
| 15 | Channel Operations | — | 0 | **NO DEDICATED DIR** |
| 16 | Pragmas | ch16-pragmas | 8 | Minimal |
| 17 | Subcells: Structural Wiring | — | 0 | **NO DEDICATED DIR** |
| 18 | Ghost State (continued) | — | — | See Ch14 |
| 19 | M3 Interoperability | — | 0 | **NO DEDICATED DIR** |

**5 chapters have no dedicated test directory:** Interfaces (Ch6),
Modules (Ch7), Generics (Ch8), Channel Operations (Ch15), and
Subcells (Ch17). Some coverage exists in top-level tests and
multifile tests, but it's scattered and incomplete.

---

## 2. Features With NO Test Coverage

### Completely untested features:

| Feature | Manual Section | Test Count |
|---------|---------------|------------|
| `nil` type in variable declarations | §4.10 | 0 (only as port type) |
| `open-array-type` (`array of T`) | §4.9 | 0 |
| `int-sugar-type` (`int[W]`) | §4.2 | 0 in adapter tests |
| `decode(bits, T)` | §4.8 | 0 |
| `rep(e, T)` | §4.8 | 0 in compile tests |
| `abstract(r)` | §4.8 | 0 in compile tests |
| `anon-array` (anonymous array literals) | — | 0 |
| `reduce-mul`, `reduce-or`, `reduce-xor` | — | 0 |
| `method-call` on process instances | §7.3 | 0 |
| `reveal-proc-method`, `reveal-task-method` | §7.3 | 0 |
| Module `begin...end` initialization code | §7.1 | 0 |
| Floored `div`/`mod` in interpreter | §4.1 | 0 in interp tests |
| `string(x, base)` conversion function | §4.5 | 0 |
| `from I import X as Y` (renaming) | §9.3 | 0 in run tests |
| Conditional expression `<? ... >` | §1.3 | Minimal (parse only) |
| `recv-discard` (`Chan?` without target) | FCSP | 0 in interp tests |
| Port arrays (`array [0..M-1] of port T`) | §4.11.1 | 2 parse, 0 compile |
| Shared variable `+-` direction | §10.3 | 0 in compile tests |

### Partially tested (parse-only, no compile or run):

| Feature | Parse Tests | Compile | Run | Gap |
|---------|:-----------:|:-------:|:---:|-----|
| `set of T` | 15 | 0 | 0 | No compile/run |
| `represents ... as { ... }` | 14 | 0 | 0 | No compile/run |
| `ghost var` | 12 | 1 | 0 | No run |
| `task` declarations | 13 | 0 | 0 | No compile/run |
| `prs { }` blocks | 7 | 0 | 0 | No compile/run |
| `env { }` blocks | 8 | 0 | 0 | No compile/run |
| `shared` variables | 14 | 0 | 0 | No compile/run |
| `external procedure` | 7 | 1 | 0 | No run |
| `string` type | 6 | 0 | 0 | No compile/run |
| `extends`/`replace` | 20 | 0 | 0 | No compile/run |

---

## 3. Negative Test Adequacy

**Total negative tests: 110** (`.expected-error` files)
- 102 in top-level `cast3/tests/`
- 4 in `ch03-lexical/`
- 1 in `extends_cross_file/`
- 1 in `manual-walk/`
- 2 in `multifile/`

### Well-covered error categories:

| Category | Count | Examples |
|----------|-------|---------|
| Type errors | ~15 | mismatch, overflow, bad encoding |
| Import errors | ~8 | circular, nonexistent, private |
| Generic errors | ~6 | wrong count, kind mismatch |
| Declaration errors | ~8 | duplicate, bad reveal, bad replace |
| Direction errors | ~4 | bidir port, send on input |
| Subtype errors | ~3 | bad subrange |

### Missing negative test categories:

| Error Scenario | Expected Behavior | Tests |
|---------------|-------------------|-------|
| Negative literal assigned to `nat` | Runtime/static error | 1 (only in elaborator) |
| `bitsize(string)` | Error | 0 |
| Zero-width `bits[0]` | Error or warning | 1 parser, 0 elaborator |
| Procedure with send/recv | Error (must use task) | 0 (elab tests only) |
| Ghost variable read in real code | Error | 0 |
| `set of bits[8]` (set of non-enum) | Depends on spec | 0 |
| Duplicate enum value names | Error | 0 |
| Non-injective represents encoding | Error | 0 |
| Recursive task | Error | 0 |
| Uninitialized variable use | May not be checked | 0 |
| Module missing required revelation | Warning | 0 |
| Multiple senders on channel | Error | 1 |
| `unpack` with wrong record type | Error | 0 |
| `pack` of incomplete record | Error | 0 |
| Overflow in constant expression | Error or check | 1 |

---

## 4. Manual-Walk Test Accuracy

The manual-walk tests exist in TWO places:
1. `cast3/tests/manual-walk/` — **0 files** (directory exists but empty)
2. `cast3/cast3c/tests/manual-walk/` — **65 .sexp files**

The cast3c manual-walk tests are **compile-level only** (sexp → M3).
They do NOT have corresponding `.cast3` source files — they are
pre-parsed S-expressions. This means:

**Finding MW1:** The manual-walk tests **skip the parser entirely**.
They test the adapter and cspc pipeline but NOT whether the cast3
syntax actually parses. There are no parse-level manual-walk tests.

**Finding MW2:** The naming convention (b01-send through t20-ghost-option)
accurately reflects what they test. I verified:
- `b01-send`: tests send statement → correctly produces cspc `send`
- `t01-natW`: tests nat[W] type → correctly produces `integer` type
- `e02-compare`: tests comparison expressions → correctly produces
  `==`, `!=`, `<`, `>`, `<=`, `>=`
- `s05-env-block`: tests env block → correctly produces No-Code (expected)

The test NAMES are accurate, but the test LEVEL is misleading — they're
called "manual-walk" suggesting manual-level verification, but they're
sexp-level compiler tests.

---

## 5. E2E Test Adequacy

### Current E2E test counts:

| Level | Count | Description |
|-------|-------|-------------|
| Parse only (`.cast3` → `.sexp`) | 338 | Positive parse tests |
| Error tests (`.expected-error`) | 110 | Negative parse/elab tests |
| Compile (`.sexp` → `.m3`) | 108 | Through cast3c |
| Compile (no M3 output) | 27 | Structural tests |
| Interpreter (`.expected-output`) | 32 | Through mscheme interp |
| Build M3 (`cm3` on generated code) | 0 | **NONE** |
| Run M3 (execute compiled code) | 0 | **NONE** |
| Orphans (no verification) | 356 | No expected file |

**Finding E1:** There are **zero build-and-run tests**. The pipeline
stops at M3 code generation. Nobody has ever verified that the
generated M3 code compiles under cm3 or produces correct output.

**Finding E2:** The compile tests (108 PASS) verify that cast3c
doesn't crash, but they don't verify that the generated M3 is
correct. A test could generate syntactically valid but semantically
wrong M3 code and still PASS.

**Finding E3:** The interpreter tests (32 with expected output) are
the only true end-to-end behavioral tests. They verify actual
computation results. But they cover only a small subset of features
and run through the mscheme interpreter, not the compiled M3 path.

---

## 6. Test Level Ratio

```
Parse-only:    338  (39.6%)  ██████████████████████████████████████
Error tests:   110  (12.9%)  █████████████
Compile:       135  (15.8%)  ████████████████
Interpreter:    32   (3.7%)  ████
Build M3:        0   (0.0%)
Run M3:          0   (0.0%)
Orphans:       356  (28.0%)  ████████████████████████████
                ───
Total:         971  files
```

**Finding R1:** 28% of test files (356) have no verification at all.
These are `.cast3` files with no `.expected.sexp`, `.expected-error`,
or `.expected-output`. They exist but aren't tested.

**Finding R2:** Only 3.7% of tests verify behavioral correctness
(interpreter). The vast majority (39.6%) only verify parse output.

**Finding R3:** The most critical gap is the **zero tests** between
M3 generation and execution. The cast3c → cm3 → run path has never
been tested.

---

## 7. Potential False Positives

### Confirmed false positive:

**FP1: `ch06-name-mismatch-err.cast3` has `.expected.sexp`**
A file named `*-err` should have `.expected-error`, not
`.expected.sexp`. This test parses successfully but the name
implies it should fail. Either the name is wrong (not actually
an error case) or the test type is wrong (should be `.expected-error`).

### Suspect tests (may be false positives):

**FP2: Orphan tests in ch04-types (56), ch12-chp (55), ch13-expr (61)**
These directories have many `.cast3` files with no expected output.
If any of them contain invalid syntax or semantics, they would never
be caught because nobody checks them. A file that the parser rejects
looks identical to a file nobody has tested.

**FP3: Compile-only tests (108) that produce M3 but never build**
These tests PASS if cast3c exits 0 and writes a `.m3` file. But
the M3 might have:
- Type errors (wrong IMPORT, wrong type annotation)
- Runtime errors (wrong channel width, missing initialization)
- Logic errors (wrong guard compilation, wrong operator mapping)

None of these would be caught because cm3 is never run on the output.

---

## Summary

### Coverage by feature area:

| Area | Parse | Compile | Run | Build M3 |
|------|:-----:|:-------:|:---:|:--------:|
| Scalar types | Good | Good | Minimal | None |
| Record types | Good | Good | Minimal | None |
| Enum/represents | Good | None | None | None |
| Set types | Good | None | None | None |
| Array types | Good | Good | Minimal | None |
| Ghost types | Good | Minimal | None | None |
| Channel ops | Good | Good | Minimal | None |
| Selection/loops | Good | Good | Minimal | None |
| Procedures | Good | Good | Minimal | None |
| Tasks | Good | None | None | None |
| Shared vars | Good | None | None | None |
| Generics | Good | Good | None | None |
| Multi-file | Good | None | None | None |
| Extends/replace | Good | None | None | None |
| External procs | Minimal | Minimal | None | None |
| String type | Minimal | None | None | None |

### Top 10 priority gaps:

1. **Build-and-run tests (0)** — validate generated M3 compiles and
   produces correct output for at least Buffer, Counter, and MIPS
2. **356 orphan tests** — add `.expected.sexp` or `.expected-error`
   to all `.cast3` files, or delete the orphans
3. **Enum/represents compile tests (0)** — the adapter doesn't even
   handle `enum-type` (per adapter review)
4. **Task compile tests (0)** — tasks are inlined by cast3c-tasks.scm
   but never tested end-to-end
5. **Shared variable compile tests (0)** — 14 parse tests but no
   compile path
6. **Multi-file compile tests (0)** — elaborator handles multi-file
   but cast3c doesn't test it
7. **Interpreter tests for ghost types (0)** — ghost state operations
   (append, insert, lookup) never verified
8. **Negative tests for semantic errors** — missing categories listed
   in §3 above
9. **Parser-level manual-walk tests (0)** — the "manual-walk" tests
   skip the parser entirely
10. **Floored div/mod run tests (0)** — `div`/`mod` operators never
    tested through the interpreter
