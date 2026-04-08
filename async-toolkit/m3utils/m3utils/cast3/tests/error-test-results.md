# Error Test Results

Parser: `cast3fe` (Agent A's CAST-3 parser)
Date: 2026-04-08

## Summary

The parser (`cast3fe`) is a pure syntax-directed parser.  It produces
S-expression ASTs from syntactically valid input and rejects
syntactically invalid input with a line-numbered error message.
It does **not** perform semantic analysis: duplicate identifiers,
type mismatches, undeclared names, import cycles, and other semantic
errors pass through the parser and must be caught by the elaborator.

Of the 15 error tests, 3 are rejected at parse time (correctly) and
12 parse successfully, deferring their semantic errors to the
elaborator.

## Results

| # | Test | Expected error | Parser behavior | Status |
|---|------|---------------|-----------------|--------|
| 1 | `missing_end` | Missing `end Name.` | `line 6: syntax error`, exit 1 | **Rejected** (correct) |
| 2 | `missing_semi` | Missing `;` after type decl | `line 4: syntax error`, exit 1 | **Rejected** (correct) |
| 3 | `bad_direction` | Invalid direction `*` | `line 3: syntax error`, exit 1 | **Rejected** (correct) |
| 4 | `dup_ident` | Duplicate `type T` in one scope | Parses OK, emits both type-defs | Deferred to elaborator |
| 5 | `type_mismatch` | bits[8] channel to bits[16] port | Parses OK, emits S-expression | Deferred to elaborator |
| 6 | `branded_assign` | raw_addr sent where virt_addr expected | Parses OK, emits S-expression | Deferred to elaborator |
| 7 | `overflow_nat` | nat[0..99] initialized to 100 | Parses OK, emits var-decl-init | Deferred to elaborator |
| 8 | `bad_generic_kind` | int literal where `: interface` expected | Parses OK, emits interface-inst | Deferred to elaborator |
| 9 | `import_cycle` | Circular import CycleA <-> CycleB | Parses OK, emits both interfaces | Deferred to elaborator |
| 10 | `undeclared` | Reference to nonexistent `y` | Parses OK, emits `(ident "y")` | Deferred to elaborator |
| 11 | `bad_replace` | Replace with incompatible port sig | Parses OK, emits module-extends | Deferred to elaborator |
| 12 | `non_pure_const` | const calls impure function | Parses OK, emits const-def with call | Deferred to elaborator |
| 13 | `bad_reveal` | Reveal missing declared port `B` | Parses OK, emits reveal | Deferred to elaborator |
| 14 | `bad_enum_encoding` | Non-injective encoding (red=1, green=1) | Parses OK, emits encoding-explicit | Deferred to elaborator |
| 15 | `missing_exports` | Reveal of type not in exported interface | Parses OK, emits reveal | Deferred to elaborator |

## Notes

### Parse-time rejections

The parser produces terse but useful error messages: a line number
and "syntax error."  The three tests that trigger parse errors
exercise malformed syntax that cannot produce a valid AST.

### Deferred semantic errors

Twelve tests parse successfully because they are syntactically
valid CAST-3.  The errors in these tests are semantic: type
mismatches, scope violations, range overflows, and contract
violations.  These must be caught by the elaborator (Agent B),
which resolves types, checks scopes, evaluates constants, and
verifies port compatibility.

### Test file fixes

Two tests (`type_mismatch` and `bad_replace`) originally used
`Stage.T()` with empty actuals, which is a grammar violation (the
grammar requires at least one actual in `actual_list`).  These were
rewritten to use generic types with valid actuals so that the tests
exercise their intended semantic errors rather than an incidental
parse error.
