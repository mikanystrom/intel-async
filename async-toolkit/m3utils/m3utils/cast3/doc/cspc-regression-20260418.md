# cspc Regression + Mode Isolation Verification — April 18, 2026

## 1. cspc Build

**PASS.** `csp/src && cm3 -override` builds without error.
Binary at `csp/ARM64_DARWIN/cspc`.

## 2. Regression Tests (13/13 PASS)

All 13 baseline tests produce byte-identical M3 output:

```
PASS  arrays_46_xref
PASS  collatz_46_COLLATZ_40_20_44_44_41_
PASS  equal_46_A
PASS  equal_46_ASS
PASS  equal_46_B
PASS  equal_46_C
PASS  equal_46_D
PASS  equal_46_STRING
PASS  first_46_SYSTEM
PASS  loops_46_U
PASS  loops_46_W
PASS  select_46_SELECT
PASS  simple_46_HELLOWORLD
```

**total: 13  pass: 13  diff: 0  fail: 0  new: 0  gone: 0**

The FCSP path is completely unchanged by all CHP-3 additions.

## 3. Mode Isolation

**CLEAN.  No violations found.**

### Files with CHP-3 references

| File | `(chp3-mode?)` calls | Pattern |
|------|---------------------|---------|
| `codegen-m3.scm` | 15 | All conditional: `(if (chp3-mode?) <chp3> <fcsp>)` |
| `visit.scm` | 2 | Guard with error on FCSP path |
| `interval.scm` | 2 | Boolean literal mapping: 1 (CHP-3) vs -1 (FCSP) |
| `cspc.scm` | 1 (definition) | `(define (chp3-mode?) (eq? *language-mode* 'chp3))` |
| `expr.scm` | 0 (structural) | Adds `floored-div`/`floored-mod` to `*int-ops*`, `string-conv` to `*string-ops*` — nodes never appear in FCSP S-expressions |
| `bigint.scm` | 0 (structural) | `FlooredQuotient`/`FlooredRemainder` procedures — only called from mode-gated code |
| `setup.scm` | 0 (documentation) | Comments describing mode isolation contract |

### Gating patterns verified

1. **`codegen-m3.scm`**: Every CHP-3 behavioral difference uses
   `(if (chp3-mode?) <chp3-behavior> <fcsp-behavior>)`.  Changes
   include: boolean type mapping (UInt1 vs CspBoolean), true literal
   (1 vs -1), print format (decimal vs hex), string concat function,
   guard test codegen, force-mask for unary not.

2. **`visit.scm`**: `floored-div`/`floored-mod` and `string-conv` case
   handlers raise an explicit error if reached in FCSP mode.  The nodes
   never appear in FCSP S-expressions so the error is a safety net.

3. **`interval.scm`**: Boolean range analysis selects true=1 (CHP-3)
   vs true=-1 (FCSP).

4. **`expr.scm`**: Operator classification lists include CHP-3 operators.
   These are structural: the FCSP parser never produces these nodes, so
   the FCSP path never encounters them.  Safe.

5. **`bigint.scm`**: Floored division functions are general-purpose
   arithmetic.  They are only called from mode-gated code in
   `codegen-m3.scm`.  The FCSP path uses CSP-style division (x/0=0,
   x%0=x) exclusively.

### Default mode

`*language-mode*` defaults to `'fcsp` (line 289 of cspc.scm).
`cast3c` sets it to `'chp3` in `cast3c/src/setup.scm`.
cspc leaves it at the default.

## 4. .sys Test Suite

### Parse tests: 9/9 PASS

```
PASS  parse_minimal
PASS  parse_external
PASS  parse_channels
PASS  parse_slack
PASS  parse_line_comments
PASS  parse_block_comments
PASS  parse_multi_instance
PASS  parse_multi_process
PASS  parse_multi_binding
```

### Error tests: 8/8 PASS

```
PASS  err_unknown_proc          (got: "unknown process")
PASS  err_unknown_chan           (got: "unknown channel")
PASS  err_unknown_port          (got: "unknown port")
PASS  err_width_mismatch        (got: "width mismatch")
PASS  err_unbound_port          (got: "unbound")
PASS  err_missing_semi          (got: "expected")
PASS  err_unterminated_comment  (got: "unterminated")
PASS  err_unterminated_string   (got: "unterminated")
```

### Build tests: 0/9 (infrastructure issue)

All 9 build tests fail with the same error:

```
missing export: DynamicInt.FlooredRemainder imported by DynamicIntSchemeStubs.m3
```

**Root cause**: The system-installed cspsimlib library (at
`/Users/mika/cm3/install/pkg/cspsimlib/`) is stale — it predates
the CHP-3 additions to `DynamicInt.i3` (`FlooredQuotient`,
`FlooredRemainder`).  The auto-generated `DynamicIntSchemeStubs.m3`
references all exported procedures, including the new ones, but
the `.a` library file doesn't contain them.

**This is NOT a regression.** The regression test (step 2) verifies
the generated M3 source code is byte-identical.  The build test
failure is a pre-existing infrastructure issue: the system pool
is read-only (`/Users/mika/` ownership) and cannot be updated from
the `cast3dev` account.

**Fix**: The system administrator should rebuild and ship cspsimlib:
```
cd csp/cspsimlib/src && cm3 -clean && cm3 && cm3 -ship
```

## Summary

| Check | Result |
|-------|--------|
| cspc build | **PASS** |
| 13/13 regression baseline | **PASS** |
| Mode isolation | **CLEAN** (0 violations) |
| .sys parse tests | **9/9 PASS** |
| .sys error tests | **8/8 PASS** |
| .sys build tests | 0/9 (stale system pool — not a regression) |
