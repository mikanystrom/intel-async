# Coding Style Audit

Audit of cast3 elaborator and cast3c compiler code against the
project guidelines in `coding-practices.tex` and `CLAUDE.md`.

## Summary

| Rule | Violations | Severity | Notes |
|------|-----------|----------|-------|
| No hardcoded paths | 1 | Low | One path in run-elab.scm |
| Abstraction boundaries (bare car/cdr) | ~3955 | Medium | Down from ~4221 (6% reduction) |
| Short procedures (<=50 lines) | 10 | Medium | Largest: 233 lines |
| Meaningful variable names | ~441 | Low | `sexp` used broadly |
| No TODO/HACK/FIXME | 2 | Low | Both in codegen output |
| Booleans not integers | 45 | OK | All legitimate b2i/i2b usage |
| No magic numbers | ~8 | Low | Mostly in comments |

## Rule 1: No Hardcoded Paths

**1 violation found.**

```
cast3/elaborate/src/run-elab.scm:14:
  "/Users/cast3dev/repo/async-toolkit/m3utils/m3utils/cast3/elaborate/src/"
```

This is a fallback default in the standalone elaboration runner.
Should use `$M3UTILS` or a relative path.

ARM64_DARWIN appears 3 times in `setup.scm` — all in the platform
detection logic (legitimate, not hardcoded paths).

No `/tmp/` paths in source files.

## Rule 2: Abstraction Boundaries (Bare car/cdr)

**~3955 bare car/cdr calls** across elaborator + cast3c.

Down from ~4221 at the start of the migration effort (6% reduction).
The node-*.scm accessor migration (batches 2 and 6) plus the new
node files (qualified, ghost-var-decl, elab-loop, range) contributed
to the reduction.

Top files by bare car/cdr count:

| File | Count | Notes |
|------|-------|-------|
| interp.scm | ~870 | Expression/statement dispatch |
| elab-typecheck.scm | ~370 | Type checking dispatch |
| extract-lean.scm | ~328 | Lean codegen output |
| cast3c-lower.scm | ~295 | CHP lowering pass |
| synth-rtl.scm | ~255 | SV synthesis codegen |
| cast3c-driver.scm | ~190 | Compiler driver |
| elab-resolve.scm | ~160 | Name resolution |

## Rule 3: Short Procedures (<=50 lines)

**10 procedures exceed 50 lines.** Worst offenders:

| Lines | File | Procedure |
|-------|------|-----------|
| 233 | elab-typecheck.scm | `check-expr-names!` |
| 211 | cast3c-driver.scm | `cast3c-compile-all-procedures` |
| 169 | elab-typecheck.scm | `tc-assign!` |
| 151 | elab-typecheck.scm | `resolve-type-inner` |
| 135 | elab-typecheck.scm | `type-check-chp!` |
| 132 | elab-typecheck.scm | `tc-call-site!` |
| 97 | interp.scm | `ghost-builtin` |
| 96 | interp.scm | `type-default` |
| 93 | elab-typecheck.scm | `type-check-process!` |
| 82 | elab-typecheck.scm | `tc-recv!` |

`elab-typecheck.scm` is the worst offender with 6 of the 10 long
procedures.  `check-expr-names!` (233 lines) is a single `cond`
dispatch over all expression node types — difficult to factor but
could be split by expression category.

## Rule 4: Meaningful Variable Names

**~441 uses of `sexp` as a binding name** across the codebase.

The `sexp` name is acceptable in generic dispatchers (predicates,
accessors, pretty-printers) but is overused in code that knows
the specific type.  Common patterns:

- `(define (foo sexp) ...)` where `sexp` is always an `assign` node
  → should be `stmt` or `assign-node`
- `(let ((sexp (car items))) ...)` where the item is a declaration
  → should be `decl`

This is a style issue, not a correctness issue.

## Rule 5: No TODO/HACK/FIXME

**2 TODO markers found** — both in codegen output strings (not code):

```
extract-lean.scm:1260: "sorry /- TODO: non-trivial CHP body -/"
synth-rtl.scm:2123:    "  -- TODO: fill in per-state forward simulation"
```

These are placeholder comments in GENERATED output (Lean/SV),
not in the compiler code itself.  No HACK, FIXME, or workaround
markers found.

## Rule 6: Booleans Are Not Integers

**45 references to b2i/i2b** — all are legitimate:

- `elab-const.scm`: 6 references (delegation to eval-expr)
- `interp.scm`: 12 references (interpreter eval dispatch)
- `cast3c-lower.scm`: 8 references (lowerer handling)
- `codegen-m3.scm`: 4 references (M3 code generation)
- `elab-typecheck.scm`: 8 references (type checking)
- Other files: 7 references (tests, accessors)

All b2i/i2b usage is explicit conversion code — no implicit
bool/int coercion found anywhere.

## Rule 7: No Magic Numbers

**~8 bare numeric constants** found in non-comment code.
All are in comments or documentation (line references, dates,
example values like `127` for BIAS in symtab documentation).

No bare magic numbers in actual computation code — type widths,
range bounds, and similar constants are derived from type
expressions or named constants.

## Recommendations

### High priority
1. **Factor `check-expr-names!`** (233 lines) into sub-functions
   by expression category (binary ops, unary ops, calls, etc.)
2. **Fix the hardcoded path** in `run-elab.scm:14`

### Medium priority
3. **Continue bare car/cdr migration** — batches 1, 3, 4, 5, 7, 8
   from the node migration audit remain
4. **Factor `cast3c-compile-all-procedures`** (211 lines) into
   per-phase helpers

### Low priority
5. **Rename `sexp` variables** where the type is known — this is
   a large but low-risk refactor
6. **Replace generated TODO markers** with actual implementation
   when the respective features are ready
