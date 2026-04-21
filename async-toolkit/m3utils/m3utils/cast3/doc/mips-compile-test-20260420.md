# MIPS Compilation Pipeline Test Report

Date: April 20, 2026

## 1. Parse Step: 23/23 PASS

All MIPS design files parse successfully with the current parser.

## 2. Elaboration Step: All PASS

All files elaborate successfully with `-I` search paths.

Key results:
- **MipsSeq**: 83KB, 1 process (full CHP body, all MIPS I instructions)
- **MiniMipsPipeline**: 218KB, 15 processes (full 7-stage pipeline topology)
- Individual pipeline stages: 3-41KB each, 1 process each

## 3. Cast3c Compilation Step

### Self-contained MIPS (mips-seq.sexp): PASS
- Full pipeline: parse → adapter → 9-pass cspc → M3 codegen
- Generates 4 M3 files (i3 + m3 + procs + debug)

### Multi-file MIPS: FAIL (2 blockers)

**Blocker 1: `field-access` type node**
- Parser emits `MipsTypes.word` as `(field-access (ident "MipsTypes") "word")`
- `cast3c-convert-type` doesn't handle `field-access` as a type
- Blocks ALL multi-file compilation

**Blocker 2: flat-design vs cast3-file format**
- `cast3c-extract-process` expects `(cast3-file (module ...))`
- Elaborator outputs `(flat-design (process ...))`
- No bridge between formats

### Working path:
```
single .cast3 → cast3fe → .sexp → cast3c → .m3  ✓
```

### Broken paths:
```
multi .cast3 → cast3fe → .sexp (field-access types) → cast3c  ✗
multi .cast3 → elaborate → flat-design → cast3c  ✗
```

## 4. Recommendations

1. Add `field-access` → `qualified-type` conversion in adapter
2. Add `flat-design` support to `cast3c-extract-process`
3. Build unified multi-file pipeline: parse all → elaborate → feed each process to cast3c
