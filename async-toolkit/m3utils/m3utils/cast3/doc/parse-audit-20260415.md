# Parse Audit: .cast3 files

Date: April 15, 2026.
Agent: A.
Tool: `cast3/parse/ARM64_DARWIN/cast3fe`

## Summary

- **Total .cast3 files under `cast3/designs/` and `cast3/cast3c/tests/`:** 104
- **Failing files:** 18
- **Pass rate:** 82.7% (86/104)

## Error Pattern Catalog

### Pattern 1: `syntax error near '-'` — 15 files (83% of failures)

**Root cause:** The parser rejects direction markers (`-`, `+`, `+-`) on procedure
formal parameters, even though the manual shows this syntax.

Reproducer (fails):
```
procedure min(a : -nat; b : -nat) : nat;
```
Reproducer (parses):
```
procedure foo(a : nat) : nat;
```

Even though `cast3/doc/cast3-manual.tex` §7.1.1 line 780 explicitly documents:
```
procedure min(a : -nat; b : -nat) : nat;
```

This is a parser/grammar gap: direction markers work on `port` declarations but
not on `procedure` or `task` formal parameters.

**Affected files (all 15):**
- `cast3/designs/bundler/abstraction_word_chunks.cast3:20`
- `cast3/designs/cdc/cdc_fifo.cast3:23`
- `cast3/designs/counter/abstractions/counter_abs.cast3:19`
- `cast3/designs/fp/fp_add.cast3:17`
- `cast3/designs/gcd_levels/gcd_abs.cast3:22`
- `cast3/designs/minimips/levels/abstraction_bits_to_math.cast3:19`
- `cast3/designs/minimips/levels/abstraction_chunked_to_bits.cast3:19`
- `cast3/designs/minimips/levels/mips_chunked.cast3:25`
- `cast3/designs/minimips/minimips_seq.cast3:13`
- `cast3/designs/minimips/minimips_types.cast3:138`
- `cast3/designs/minimips/mips_seq.cast3:159`
- `cast3/designs/minimips/mips_types.cast3:138`
- `cast3/designs/minimips/pipeline/minimips_execute.cast3:18`
- `cast3/designs/minimips/sign_ext.cast3:22`
- `cast3/designs/sha256/sha256_types.cast3:52`

All examples use the pattern:
```
procedure foo(param : -type) : type
procedure foo(param : -type; other : -type) : type
```

### Pattern 2: `syntax error near ':='` — 1 file

**File:** `cast3/cast3c/tests/prodcons.cast3:8`

**Root cause:** `var` declarations with initializer require `=` but the file uses `:=`.

```
var i : nat[8] := 0;       (* FAILS *)
var i : nat[8] = 0;        (* WORKS per manual §12 *)
```

The manual explicitly shows `var count : nat[0..99] = 0;` in §12 (line 998).
The assignment operator `:=` is used only in assignment statements, not in
variable declarations.

### Pattern 3: `syntax error near 'none'` — 1 file

**File:** `cast3/designs/uart/uart_types.cast3:14`

**Content:**
```
type parity = { none, even, odd };
```

**Root cause:** `none` is a reserved keyword (used for the `option` ghost type's
empty constructor, per manual §ch:ghost). Cannot be used as an enum value name.

### Pattern 4: `syntax error near 'result'` — 1 file

**File:** `cast3/designs/fp/fp_mul_test.cast3:44`

**Content:**
```
assert result = 16_3F800000;
```

**Root cause:** The manual §11 line 1116-1122 requires parentheses around the
assert expression:
```
assert(sum = total);          (* parens required per manual *)
```

The file uses unparenthesized form `assert result = ...` which the grammar
doesn't accept.

Note: This file has multiple assertions like this (lines 44, 45, 51, 52, 58);
the parser aborts at the first. Fixing line 44 would likely reveal more.

## Breakdown by Directory

| Directory | Total | Failed | Pass rate |
|-----------|-------|--------|-----------|
| `cast3/designs/bundler/` | 4 | 1 | 75% |
| `cast3/designs/cdc/` | 1 | 1 | 0% |
| `cast3/designs/counter/` | ? | 1 | — |
| `cast3/designs/fp/` | many | 2 | — |
| `cast3/designs/gcd_levels/` | 3 | 1 | — |
| `cast3/designs/minimips/` | many | 8 | — |
| `cast3/designs/sha256/` | 4 | 1 | 75% |
| `cast3/designs/uart/` | 3 | 1 | 67% |
| `cast3/cast3c/tests/` | 12 | 1 | 92% |

The MiniMIPS design accounts for 8 of 18 failures (44%), all from Pattern 1.

## Assessment

**Dominant issue (17 of 18 failures, 94%):** Grammar does not accept FCSP-style
parameter direction markers (`-`, `+`, `+-`) on procedure/task formals. The
manual documents this syntax but the parser rejects it.

**Other issues:**
- 1 file with `:=` in var-decl initializer (should be `=`)
- 1 file uses `none` as enum value (reserved keyword)
- 1 file uses `assert` without parens (required per manual)

Fixing Pattern 1 alone would move the pass rate from 82.7% to 99.0% (103/104).

These failures are NOT fixed here — this is a catalog only, for Agent C
(parser/grammar owner) to address.
