# Elaborator Verification Status — 2026-04-08

**Tester**: Agent A
**Elaborator version**: post-Agent B type checking + extends/replace merge

## 1. Error Test Results (22 tests)

### Parse-time errors (3/3 correct)
| Test | Expected | Result |
|------|----------|--------|
| `bad_direction` | Parse error | **PARSE-ERROR ✓** |
| `missing_end` | Parse error | **PARSE-ERROR ✓** |
| `missing_semi` | Parse error | **PARSE-ERROR ✓** |

### Elaboration-time type errors detected (7/19 correct)
| Test | Expected | Result |
|------|----------|--------|
| `bits_nat_mismatch` | Type error: bits vs nat | **ELAB-ERROR ✓** |
| `branded_assign` | Type error: distinct branded types | **ELAB-ERROR ✓** |
| `branded_cross_assign` | Type error: distinct branded types | **ELAB-ERROR ✓** |
| `enum_mismatch` | Type error: distinct enums | **ELAB-ERROR ✓** |
| `overflow_nat` | Range error: value outside range | **ELAB-ERROR ✓** |
| `subrange_overflow` | Range error: value outside range | **ELAB-ERROR ✓** |
| `subtype_fail` | Type error: subrange not contained | **ELAB-ERROR ✓** |

### Errors not yet caught (12/19)
| Test | Expected | Status |
|------|----------|--------|
| `bad_enum_encoding` | Injective encoding check | Not implemented |
| `bad_generic_kind` | Generic param kind mismatch | Not implemented |
| `bad_replace` | Replacement port incompatibility | Not implemented |
| `bad_reveal` | Missing port in reveal | Not implemented |
| `dup_ident` | Duplicate identifier | Not implemented |
| `extends_bad_ports` | Replacement adds unknown port | Not implemented |
| `import_cycle` | Circular import | Not implemented |
| `missing_exports` | Reveal not in exported intf | Not implemented |
| `non_pure_const` | Impure function in const | Not implemented |
| `port_type_mismatch` | Port type mismatch (nat vs bits) | Not implemented |
| `type_mismatch` | Channel type mismatch | Not implemented |
| `undeclared` | Undeclared identifier | Not implemented |

**Summary**: 10/22 errors correctly detected (3 parse + 7 type).
12/22 semantic errors not yet caught by the elaborator.

## 2. cast3-check GCD

```
GCD verification status:

  CHP spec (gcd.cast3)                   → parsed       ✓  075625e13
  Types (gcd_types.cast3)                → parsed       ✓  075625e13
  Lean CHP model                         → missing      ✗  not yet extracted
  RTL (GCD.sv)                           → synthesized  ✓  075625e13
  Testbench (GCD_tb.sv)                  → present      ✓  075625e13
  GCDRefinement.lean                     → proved       ✓  T3, 0 sorry

  Trust chain: BROKEN — missing artifacts
  Stale: none

Running lake build (proof kernel check)...
  lake build: FAILED
  error: no default toolchain configured (elan not installed)
```

**Assessment**: The GCD design has all components present (spec, RTL,
proof) but the trust chain is marked BROKEN because the Lean CHP model
extraction is missing. The `lake build` fails because elan/Lean is not
installed on this machine.

## 3. FP Converter Elaboration

### Reference spec (fp_convert.cast3)
- **Parse**: PASS
- **Elaborate**: Produces empty `(flat-design)` — file contains only
  generic interface + generic module + interface-inst declarations.
  The generic module body is not expanded because no concrete
  instantiation triggers within the file.

### Implementation (fp_convert_impl.cast3)
- **Parse**: PASS
- **Elaborate**: Produces empty `(flat-design)` — same reason as spec.
  This file does NOT use `module X extends Y` (it's a standalone
  generic module). Cross-file import resolution is needed to link
  the impl to the spec for the refinement proof.

### extends.cast3 (Agent C's test)
- **Parse**: PASS
- **Elaborate**: PASS — produces 2 processes (Pipeline and FastPipeline).
  The extends/replace mechanism correctly instantiates the replacement.

### extends error tests
- `bad_replace`: NOT caught (replacement port signature check missing)
- `extends_bad_ports`: NOT caught (extra port detection missing)

## 4. What's Working

| Feature | Status |
|---------|--------|
| Basic type checking (bits vs nat, branded, enum, subrange) | **Working** (7/7) |
| Extends/replace (single file) | **Working** (extends.cast3) |
| Generic instantiation | **Working** (pipeline, counter, etc.) |
| Parse-time syntax errors | **Working** (3/3) |
| Range overflow detection | **Working** (2/2) |

## 5. What's Blocked

| Feature | Blocker |
|---------|---------|
| Generic module elaboration from interface-inst | Elaborator doesn't expand generic bodies when only interface-inst exists |
| Cross-file imports | Elaborator processes one file at a time |
| Replacement port compatibility check | Not yet implemented |
| 12 semantic error categories | See table above |
| Lean proof kernel check | elan/Lean not installed on build machine |
