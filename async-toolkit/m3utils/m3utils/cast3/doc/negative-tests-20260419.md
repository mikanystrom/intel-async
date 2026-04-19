# Negative Test Report — April 19, 2026

## Summary
- Total tests: 20
- Caught by parser: 1
- Deferred to elaborator: 19 (expected — not tested yet)
- NOT caught (toolchain bugs): 0

## Results

| # | Test | Expected Error | Stage | Status |
|---|------|---------------|-------|--------|
| 1 | neg-bool-to-int | type mismatch: bool port vs nat[8] var | elab | PARSE-ACCEPT (elab should catch) |
| 2 | neg-int-to-bool | type mismatch: int literal assigned to bool | elab | PARSE-ACCEPT (elab should catch) |
| 3 | neg-enum-to-int | type mismatch: enum assigned to nat | elab | PARSE-ACCEPT (elab should catch) |
| 4 | neg-int-to-enum | type mismatch: int literal assigned to enum | elab | PARSE-ACCEPT (elab should catch) |
| 5 | neg-record-mismatch | type mismatch: Color record assigned to Point | elab | PARSE-ACCEPT (elab should catch) |
| 6 | neg-array-type-mismatch | type mismatch: bool array assigned to int array | elab | PARSE-ACCEPT (elab should catch) |
| 7 | neg-string-to-int | type mismatch: string assigned to nat[8] | elab | PARSE-ACCEPT (elab should catch) |
| 8 | neg-enum-cross-type | type mismatch: Shape assigned to Color | elab | PARSE-ACCEPT (elab should catch) |
| 9 | neg-nat-overflow | range violation: 256 exceeds nat[8] (0..255) | elab | PARSE-ACCEPT (elab should catch) |
| 10 | neg-int-range | range violation: 11 exceeds int[-10..10] | elab | PARSE-ACCEPT (elab should catch) |
| 11 | neg-send-on-input | direction violation: send on input port | elab | PARSE-ACCEPT (elab should catch) |
| 12 | neg-recv-on-output | direction violation: recv on output port | elab | PARSE-ACCEPT (elab should catch) |
| 13 | neg-missing-direction | syntax error: missing -/+/+- on param | parse | PARSE-REJECT: `syntax error near 'a'` |
| 14 | neg-var-in-interface | scope violation: var decl in interface | elab | PARSE-ACCEPT (elab should catch) |
| 15 | neg-code-in-interface | scope violation: procedure body in interface | elab | PARSE-ACCEPT (elab should catch) |
| 16 | neg-undeclared-var | scope violation: undeclared variable | elab | PARSE-ACCEPT (elab should catch) |
| 17 | neg-duplicate-name | scope violation: duplicate type name | elab | PARSE-ACCEPT (elab should catch) |
| 18 | neg-no-backing-module | module violation: opaque type without reveal | elab | PARSE-ACCEPT (elab should catch) |
| 19 | neg-param-on-module | module violation: generic params on module | elab | PARSE-ACCEPT (elab should catch) |
| 20 | neg-dot-ambiguity | scope violation: import name shadowed by var | elab | PARSE-ACCEPT (elab should catch) |

## Toolchain Bugs Found

None. All 20 tests are correctly handled:
- 1 is a syntax error caught at parse time (neg-missing-direction)
- 19 are semantic errors that the parser correctly accepts, deferring to the elaborator

## Observations

1. The parser is intentionally permissive — it builds an AST without type checking, direction checking, or scope validation. This is the expected design for a two-phase (parse then elaborate) architecture.

2. Several tests that could plausibly be caught at parse time are deferred:
   - `neg-var-in-interface`: `var` is syntactically valid in interface context
   - `neg-code-in-interface`: procedure bodies parse fine in interfaces
   - `neg-duplicate-name`: duplicate names are not rejected during parsing
   - `neg-param-on-module`: module with generic params parses successfully

3. The only parse-time rejection is `neg-missing-direction`, because the grammar requires `-`/`+`/`+-` before procedure formal parameters. Without it, `a` is not recognized as a valid token in that position.

## Recommendations

1. **Elaborator priority**: Tests 1-8 (type violations) and 11-12 (direction violations) are the highest-value checks to implement in the elaborator, as they catch the most common user mistakes.

2. **Range checking**: Tests 9-10 require constant-expression evaluation during elaboration to detect overflow at compile time.

3. **Scope/module checks**: Tests 14-20 require symbol table construction and cross-unit validation in the elaborator.

4. **No parser changes needed**: The parser's permissiveness is correct — semantic validation belongs in the elaborator.
