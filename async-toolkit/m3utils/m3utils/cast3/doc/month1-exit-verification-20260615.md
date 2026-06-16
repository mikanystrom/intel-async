# Month 1 Exit Criterion Verification — 2026-06-15

Commit: `46e1d36f3` (after merging `origin/csp-decomposition`)
Branch: `cast3-agent-a`

## Exit Criterion (from chp3-toolchain-direction.tex §4.1)

> "Any CHP-3 design using records and generics can synthesize to SV.
>  Existing 143 SV tests still pass."

## Verdict: NOT MET

Records synthesize to SV. Generics elaborate but do not yet
synthesize end-to-end. Multi-file elaboration is blocked in the
shell-script driver. The 143 SV files exist but have no automated
regression test.

---

## 1. Full Test Battery

| Suite | Pass | Fail | Skip |
|---|---|---|---|
| parser_positive | 319 | 0 | 0 |
| error_tests | 5 | 0 | 0 |
| ops | 27 | 0 | 0 |
| manual_walk | 73 | 0 | 0 |
| interactions | 41 | 0 | 0 |
| chapter_tests | 332 | 0 | 9 |
| mips_hex | 0 | 7 | 0 |
| design_parse | 111 | 2 | 0 |
| multifile | 7 | 0 | 0 |
| lean_build | 0 | 1 | 0 |
| cast3c_unit | 0 | 2 | 1 |
| cast3c_buffer | 0 | 1 | 0 |
| elab_unit | 0 | 0 | 0 |
| interp | 178 | 0 | 0 |
| cspc_regression | 0 | 13 | 0 |
| runtime_build | 0 | 0 | 1 |
| e2e_mips | 0 | 0 | 1 |
| **TOTAL** | **1093** | **26** | **12** |

Notable: interpreter is now 178/178 (zero failures).

## 2. Records → SV Synthesis: PASS

**GCD design** (uses `record result` with fields `value`, `steps`):
- `cast3c-driver GCD.cast3 --emit-sv` → produces `synth/GCD.sv` (94 lines)
- Record correctly synthesized to `typedef struct packed { ... } result_t`
- Port wiring and state machine generation correct

**Type tests with records** (via compiled cast3c pipeline):
- `proc-record-var`: PASS
- `proc-record-nested`: PASS (inferred from full battery)
- `proc-record-array-field`: PASS

## 3. rvtypes Elaboration: PASS

```
cast3c-driver rvtypes.cast3 --elaborate
```
- Parses and elaborates cleanly
- Warning: "interface 'RVTypes' has no backing module" (expected —
  types-only interface)
- No SV output expected (no processes)

## 4. Generics Elaboration: PARTIAL

**FPTypes (generic interface)**: Elaborates. No processes, no SV expected.

**FPAddGeneric (generic module)**: Elaborates to `(flat-design)`.
No SV output — generic not instantiated.

**FPAddSP (generic instantiation)**: FAILS in shell-script driver.
- Error: `Unbound variable in lookup: Env.Get`
- Root cause: `cast3c-driver` uses bare `mscheme -e` which lacks
  M3 FFI bindings. The elaborator's `parse-cast3-file` calls
  `Env.Get "TMPDIR"` when resolving imports, which requires the
  compiled cast3c binary with SchemeStubs.

**FPAddIntf.cast3**: Parse error at line 119 (`else` keyword).
Known issue — listed in design_parse failures.

## 5. RVCoreSeq (multi-file with records): PARTIAL

**Shell-script driver**: Same `Env.Get` failure (multi-file import).

**Compiled cast3c binary**: Elaboration succeeds, lowering succeeds,
procedure compilation succeeds. Fails in M3 codegen:
- Error: `expected a number, got: (apply (id log2) 32)`
- Root cause: `log2(32)` in RVTypes not constant-folded before
  struct width computation. The codegen expects numeric widths
  but gets an unevaluated expression.

## 6. Existing 143 SV Files: UNTESTED

The 143 `.sv` files in `cast3/tests/synth/` are previously generated
golden outputs. There is **no automated regression script** that
regenerates them and compares. The files exist but their correctness
against the current toolchain is unverified.

## Gap Analysis

| Criterion | Status | Blocker |
|-----------|--------|---------|
| Records → SV structs | **PASS** | — |
| Generics elaborate | **PASS** (single-file) | Multi-file needs compiled binary |
| Generics synthesize | **FAIL** | `Env.Get` in shell driver; `log2` not folded in codegen |
| Multi-package build | **PARTIAL** | Compiled cast3c works for elaboration; codegen blocked |
| 143 SV tests pass | **UNTESTED** | No regression script exists |

## Recommendations

1. **`Env.Get` in shell driver**: Add `(define (Env.Get s) "")` stub
   or use `getenv` — OR require the compiled cast3c binary for
   multi-file elaboration.

2. **`log2` constant folding**: The codegen's `structdecl-width`
   must receive numeric widths. Either fold `log2` during
   elaboration or evaluate it in the codegen.

3. **SV regression script**: Create a script that regenerates all
   143 SV files from their sources and diffs against the golden
   copies. Without this, the "143 SV tests" claim is unverifiable.

4. **FPAddIntf.cast3 parse error**: Fix the `else` keyword issue
   (2 design_parse failures).
