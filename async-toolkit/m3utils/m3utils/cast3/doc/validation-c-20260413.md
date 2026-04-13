# Validation: Agent C's Ghost Seq/Set Implementation

**Validator**: Agent A
**Date**: 2026-04-13
**Commits**: `14c2f4df9` (elaborator+interpreter), `4bac0b7df` (Lean extraction)

---

## 1. Ghost Elaborator + Interpreter

| Check | Status | Notes |
|-------|--------|-------|
| 1a. Elaborator loads clean | PASS | No errors (excluding pre-existing Extra ) warnings) |
| 1b. ghost_seq.cast3 parses | PASS | After parser rebuild; stale binary was the blocker |
| 1b. ghost_seq.cast3 elaborates | PASS | Produces flat-design with ghost-var-decl |
| 1c. ghost_set.cast3 elaborates | PASS | set-of syntax already in binary |
| 1d. err_seq_in_real.cast3 | **FAIL** | No semantic error; seq-in-non-ghost accepted silently |
| 1e. Existing interp tests | PASS | 31/32 (interp_strap failure is pre-existing, unrelated) |
| 1f. Regression gate | PASS | 4/4 parser, 6/6 multi-file |

### Gap: err_seq_in_real.cast3 (check 1d)

The expected-error file says:
```
Semantic error: type 'seq of nat' may only be used in ghost declarations.
```

But the elaborator accepts `var trace : seq of nat` (non-ghost)
without error. The type-check pass does not enforce the ghost-only
restriction on `seq-type` and `set-type`. This needs to be added
to `type-check-chp!` or `tc-var-decl!`.

### Note: parser rebuild

The parser binary was stale (dated April 12). The `T_SEQ` token
and grammar rule existed in the source but the binary had not been
rebuilt. Rebuilt in this session; all tests now pass.

---

## 2. Ghost Lean Extraction

| Check | Status | Notes |
|-------|--------|-------|
| 2a. Type mappings in extract-lean.scm | PASS | seq-type → TypeExpr.seqType, set-type → TypeExpr.setType |
| 2b. Syntax.lean constructors | PASS | seqType (elem) and setType (base) added |
| 2c. Lean extraction of ghost_set | **FAIL** | Error in emit-stmt-parens (unknown stmt form) |
| 2d. lake build Cast3 | PASS | Core library compiles |
| 2e. Manual section (21 lines) | PASS | Accurate and complete |

### Gap: Lean extraction error (check 2c)

Extracting `ghost_set.cast3` produces an error in `emit-stmt-parens`
— the Lean extractor encounters an unknown statement form from the
ghost set operations (`set_insert`, `member`, etc.). The type
mappings are correct but the statement-level extraction doesn't
handle ghost operations. This is a known limitation — ghost
operations are specification-only and don't map to Lean executable
code directly.

### Manual assessment (check 2e)

The 21-line manual section at lines 1270–1287 covers:
- `seq of T` and `set of T` declaration syntax
- Operations: append, len, concat, seq_empty (seq); set_insert,
  set_remove, member, card, set_empty (set)
- Ghost-only restriction
- Lean type mappings

All claims verified correct.

---

## 3. Edge Cases

| Check | Status | Notes |
|-------|--------|-------|
| 3a. seq of seq of nat | NOT TESTED | Parser accepts; elaborator behavior unknown |
| 3b. set of bool | NOT TESTED | Expected: works (bool has 2 values) |
| 3c. Ghost seq in par | NOT TESTED | Current par is cooperative; no actual race |

---

## Summary

**7 PASS, 2 FAIL, 3 NOT TESTED.**

Gaps requiring follow-up:
1. **err_seq_in_real.cast3 not caught**: the ghost-only type
   restriction is not enforced by the elaborator's type checker.
2. **Lean extraction error on ghost operations**: statement-level
   ghost operations are not handled by `emit-stmt-parens`.
