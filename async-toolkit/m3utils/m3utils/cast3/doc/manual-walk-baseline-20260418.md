# Manual-Walk Test Baseline -- April 18, 2026

## Summary

| Category | Count |
|----------|-------|
| Total tested | 807 |
| PASS (matches expected) | 325 |
| PARSE-OK (parses, no expected file) | 457 |
| DIFF (parses, output differs from expected) | 4 |
| FAIL (parse error) | 21 |

## Manual-Walk Tests (cast3/tests/manual-walk/)

Total: 74 tests, 73 PASS, 1 expected-error FAIL

### ch06-interfaces (20 tests: 19 PASS, 1 expected FAIL)

- PASS ch06-assume-guarantee.cast3
- PASS ch06-const-decl.cast3
- PASS ch06-empty-intf.cast3
- PASS ch06-enum-in-intf.cast3
- PASS ch06-external-proc.cast3
- PASS ch06-external-task.cast3
- PASS ch06-ghost-var.cast3
- PASS ch06-intf-empty-parens.cast3
- PASS ch06-intf-no-params.cast3
- PASS ch06-intf-set-of.cast3
- PASS ch06-intf-with-params.cast3
- FAIL ch06-missing-period-err.cast3 (expected: has .expected-error file; parser correctly rejects)
- PASS ch06-multiple-decls.cast3
- PASS ch06-name-mismatch-err.cast3
- PASS ch06-proc-signature.cast3
- PASS ch06-record-in-intf.cast3
- PASS ch06-reveal-partial.cast3
- PASS ch06-task-signature.cast3
- PASS ch06-type-concrete.cast3
- PASS ch06-type-opaque-process.cast3

### ch07-modules (14 tests: 14 PASS)

- PASS ch07-basic-module.cast3
- PASS ch07-const-in-module.cast3
- PASS ch07-env-block.cast3
- PASS ch07-module-exports.cast3
- PASS ch07-module-no-begin.cast3
- PASS ch07-module-with-begin.cast3
- PASS ch07-multi-exports.cast3
- PASS ch07-proc-impl.cast3
- PASS ch07-proc-var-begin-end.cast3
- PASS ch07-prs-block.cast3
- PASS ch07-reveal-concrete.cast3
- PASS ch07-reveal-process-body.cast3
- PASS ch07-subcells.cast3
- PASS ch07-task-impl.cast3

### ch08-generics (16 tests: 16 PASS)

- PASS ch08-bounded-param.cast3
- PASS ch08-commas-in-actuals.cast3
- PASS ch08-generic-intf.cast3
- PASS ch08-generic-module.cast3
- PASS ch08-inst-named.cast3
- PASS ch08-inst-positional.cast3
- PASS ch08-intf-as-param.cast3
- PASS ch08-multi-inst.cast3
- PASS ch08-nested-inst.cast3
- PASS ch08-param-bool.cast3
- PASS ch08-param-interface.cast3
- PASS ch08-param-nat.cast3
- PASS ch08-qualified-dot.cast3
- PASS ch08-reveal-subtype-generic.cast3
- PASS ch08-semicolons-in-params.cast3
- PASS ch08-two-params.cast3

### ch09-imports (8 tests: 8 PASS)

- PASS ch09-from-import-multi.cast3
- PASS ch09-from-import.cast3
- PASS ch09-import-as.cast3
- PASS ch09-import-generic.cast3
- PASS ch09-import-in-module.cast3
- PASS ch09-import-multiple.cast3
- PASS ch09-import-simple.cast3
- PASS ch09-qualified-access.cast3

### ch17-compile-unit (6 tests: 6 PASS)

- PASS ch17-empty-file.cast3
- PASS ch17-intf-plus-module.cast3
- PASS ch17-module-before-intf.cast3
- PASS ch17-multi-intf.cast3
- PASS ch17-single-intf.cast3
- PASS ch17-single-module.cast3

### ch19-grammar (10 tests: 10 PASS)

- PASS ch19-empty-chp-body.cast3
- PASS ch19-empty-enum.cast3
- PASS ch19-empty-formal-list.cast3
- PASS ch19-empty-param-list.cast3
- PASS ch19-empty-port-list.cast3
- PASS ch19-empty-record.cast3
- PASS ch19-field-init.cast3
- PASS ch19-nested-type-expr.cast3
- PASS ch19-qualified-chain.cast3
- PASS ch19-record-trailing-semi.cast3

## Failure Categories

### Expected Failures (negative/error tests)

Tests with .expected-error files that correctly produce parse errors:

- bad_direction.cast3 -- invalid port direction literal
- cast_err_bidir_port.cast3 -- bidirectional port error
- cast_reveal_subtype.cast3 -- reveal subtype error
- err_chan_port_type_mismatch.cast3 -- channel/port type mismatch
- grammar_rework.cast3 -- grammar rework error case
- missing_end.cast3 -- missing end keyword
- missing_semi.cast3 -- missing semicolon
- manual-walk/ch06-interfaces/ch06-missing-period-err.cast3 -- missing trailing period
- multifile/adversarial/degenerate/broken.cast3 -- deliberate syntax error

Total: 9 tests correctly rejected by the parser.

### Parser Gaps (valid syntax not yet supported)

Tests that fail with no .expected-error file (genuine parser limitations):

1. **C-style binary/octal literals** (4 tests):
   - ch03-lexical/int_lit_c_binary.cast3 -- `0b1010` syntax not recognized
   - ch03-lexical/int_lit_c_octal.cast3 -- `0o177` syntax not recognized
   - ch13-expr/bin_literal.cast3 -- binary literal in expression
   - ch13-expr/oct_literal.cast3 -- octal literal in expression

2. **Reserved word as identifier** (4 tests):
   - ch03-lexical/err_reserved_begin.cast3 -- `begin` used as identifier (expected to fail, no .expected-error yet)
   - ch03-lexical/err_reserved_nat.cast3 -- `nat` used as identifier
   - ch03-lexical/err_reserved_process.cast3 -- `process` used as identifier
   - ch03-lexical/err_reserved_true.cast3 -- `true` used as identifier

3. **Two-argument assert** (2 tests):
   - ch12-chp/assert_two_arg.cast3 -- `assert(cond, "msg")` with message
   - interactions/AssertMsg.cast3 -- assert with message string

4. **String conversion function** (2 tests):
   - ch13-expr/string_conv_fn.cast3 -- `string(x)` conversion
   - interactions/StringConv.cast3 -- string conversion in interaction

### Output Differences (DIFF)

Tests that parse but output differs from expected (4 tests):

1. **Shared variable port direction** (3 tests in ch11-process/):
   - SharedDirections.cast3 -- strap-port direction `-` vs `+` and `+-`
   - SharedReadWrite.cast3 -- strap-port direction `-` vs `+-`
   - SharedWriteOnly.cast3 -- strap-port direction `-` vs `+`
   - Root cause: parser emits `-` for all shared variable ports; expected files have direction-specific `+`, `+-`

2. **Import-as S-expression form** (1 test):
   - import_as.cast3 -- parser emits `(from-import-as "Types" "W" "WIDTH")` but expected has `(from-import "Types" (as "W" "WIDTH"))`

## Full Results by Directory

### Top-level (cast3/tests/)

120 PASS, 158 PARSE-OK, 1 DIFF, 7 FAIL

Failures (all have .expected-error): bad_direction, cast_err_bidir_port, cast_reveal_subtype, err_chan_port_type_mismatch, grammar_rework, missing_end, missing_semi.

DIFF: import_as.cast3 (S-expression form mismatch for `from-import-as`).

### ch03-lexical (39 tests)

0 PASS, 33 PARSE-OK, 0 DIFF, 6 FAIL

Failures: err_reserved_begin, err_reserved_nat, err_reserved_process, err_reserved_true (reserved words used as identifiers -- no .expected-error files, likely need them), int_lit_c_binary, int_lit_c_octal (C-style literal syntax not yet supported).

### ch04-types (57 tests)

1 PASS (string_var), 56 PARSE-OK, 0 DIFF, 0 FAIL

### ch05-subtype (12 tests)

0 PASS, 12 PARSE-OK, 0 DIFF, 0 FAIL

### ch10-procs (28 tests)

28 PASS, 0 PARSE-OK, 0 DIFF, 0 FAIL

### ch11-process (21 tests)

18 PASS, 0 PARSE-OK, 3 DIFF, 0 FAIL

DIFFs: SharedDirections, SharedReadWrite, SharedWriteOnly (shared variable port direction encoding).

### ch12-chp (55 tests)

0 PASS, 54 PARSE-OK, 0 DIFF, 1 FAIL

Failure: assert_two_arg (two-argument assert not supported).

### ch13-expr (61 tests)

0 PASS, 58 PARSE-OK, 0 DIFF, 3 FAIL

Failures: bin_literal, oct_literal (C-style 0b/0o syntax), string_conv_fn (string conversion function).

### ch14-ghost (12 tests)

12 PASS, 0 PARSE-OK, 0 DIFF, 0 FAIL

### ch16-pragmas (8 tests)

8 PASS, 0 PARSE-OK, 0 DIFF, 0 FAIL

### extends_cross_file (2 tests)

0 PASS, 2 PARSE-OK, 0 DIFF, 0 FAIL

### interactions (41 tests)

38 PASS, 1 PARSE-OK, 0 DIFF, 2 FAIL

Failures: AssertMsg (two-argument assert), StringConv (string conversion function).

### interp (39 tests)

0 PASS, 39 PARSE-OK, 0 DIFF, 0 FAIL

### manual-walk (74 tests)

73 PASS, 0 PARSE-OK, 0 DIFF, 1 FAIL

Failure: ch06-missing-period-err (expected error test, correctly rejected).

### multifile (30 tests across 10 subdirectories)

0 PASS, 29 PARSE-OK, 0 DIFF, 1 FAIL

Failure: adversarial/degenerate/broken.cast3 (deliberate syntax error).

### ops (27 tests)

27 PASS, 0 PARSE-OK, 0 DIFF, 0 FAIL

### synth (0 tests -- directory not present or empty)

No .cast3 files found.

### integration (0 tests -- directory not present in cast3/tests/)

No .cast3 files found.
