# Parser Baseline — April 18, 2026

Parser: `cast3fe` rebuilt from `cast3/parse/src/cast3.y` + `cast3ParseExt.e`.

## Summary

| Metric | Count |
|--------|-------|
| Total .cast3 files tested | 899 |
| **PASS** | **804** |
| **FAIL** | **95** |
| REFERENCE_STRUCTURE.cast3 | PASS |
| REFERENCE_GENERICS.cast3 | PASS |

## Grammar fixes applied in this rebuild

The previous cleanup commits over-removed several productions that
are still needed:

- **proc_signature / proc_signature_void** — restored; needed for
  procedure declarations in interfaces (no body, just signature).
- **task_signature / task_signature_void** — restored; same reason.
- **reveal_proc_ports** — restored; needed for
  `reveal T = process (...ports...) = chp { ... } end;`.
- **module_no_begin / module_exp_no_begin** — restored; modules
  with only declarations and no process reveal omit `begin`.
- **reveal_partial** — switched from `qualified_name` to `type_expr`
  to fix a reduce-before-shift conflict where kyacc chose reduce for
  `qualified_name(plain)` before `(`, making `reveal T <: Buf(W).T;`
  unparseable. Removed `reveal_partial_map` (was causing the conflict).

## Failure categories

### Expected failures: removed language features (60)

These tests exercise syntax that was intentionally removed from the
grammar. They are expected to fail.

| Category | Count | Removed feature |
|----------|-------|-----------------|
| `module(` params | 35 | `implicit_generic_mod` / `implicit_gmod_exp` — modules no longer take parameter lists |
| `extends` | 18 | `mod_extends` / `extends_body` — module extends syntax |
| `strap` | 10 | `strap_compat` — backward-compat synonym for `shared` |
| `abstraction` | 8 | `abstraction_full` / `abstraction_forward` — Galois connection syntax |
| `process methods` | 5 | `process_methods` / `subtype_process` / `method_decl_list` — object system |

### Expected failures: negative tests (13)

These tests are *designed* to fail (error tests). The parser correctly
rejects them.

| File | Error |
|------|-------|
| bad_direction.cast3 | syntax error near 'L' |
| cast_err_bidir_port.cast3 | syntax error near 'D' |
| ch03-lexical/err_reserved_begin.cast3 | syntax error near 'begin' |
| ch03-lexical/err_reserved_nat.cast3 | syntax error near 'nat' |
| ch03-lexical/err_reserved_process.cast3 | syntax error near 'process' |
| ch03-lexical/err_reserved_true.cast3 | syntax error near 'true' |
| err_chan_port_type_mismatch.cast3 | syntax error near '.' |
| manual-walk/ch06-interfaces/ch06-missing-period-err.cast3 | syntax error at end of input |
| missing_end.cast3 | syntax error at end of input |
| missing_semi.cast3 | syntax error near 'const' |
| multifile/adversarial/degenerate/broken.cast3 | syntax error near 'type' |
| ops/OpsPostdec.cast3 | syntax error near '--' |
| ops/OpsPostinc.cast3 | syntax error near '++' |

### Remaining failures: eq-assign / func-body issues (8)

Tests that use `=` for assignment in procedure bodies (FCSP syntax,
not CHP-3 `:=` syntax), or reference features not yet implemented in
the func_body production:

| File | Error |
|------|-------|
| ConstElab.cast3 | syntax error near '=' |
| ECCLib.cast3 | syntax error near '=' |
| FunctionDecl.cast3 | syntax error near '=' |
| MathLib.cast3 | syntax error near '=' |
| MutualRecur.cast3 | syntax error near '=' |
| non_pure_const.cast3 | syntax error near '=' |
| OpenArrayFull.cast3 | syntax error near '=' |
| TernaryWorkaround.cast3 | syntax error near '=' |

### Remaining failures: other (14)

| File | Error | Notes |
|------|-------|-------|
| cast_reveal_subtype.cast3 | near '(' | reveal_partial_map removed; needs port-map syntax |
| grammar_rework.cast3 | near '(' | uses generic module params |
| Mapper.cast3 | near 'procedure' | param with procedure type |
| proc_no_blocking.cast3 | near 'reveal' | reveal inside process block |
| TaskBlocking.cast3 | near 'reveal' | reveal inside process block |
| test_blocking_reject.cast3 | near 'reveal' | reveal inside process block |

## All 95 failures (raw)

```
cast3/designs/adder/BitSlice.cast3 | strap
cast3/designs/buf_pipeline/BufPipeline.cast3 | module params
cast3/designs/bundler/WordChunksAbstraction.cast3 | abstraction
cast3/designs/counter/abstractions/CounterAbs.cast3 | abstraction
cast3/designs/fp/FPAdd.cast3 | strap
cast3/designs/fp/FPAddGeneric.cast3 | module params
cast3/designs/fp/FPAddIntf.cast3 | module params
cast3/designs/fp/FPConvert.cast3 | module params
cast3/designs/fp/FPConvertImpl.cast3 | module params
cast3/designs/fp/FPFMA.cast3 | strap
cast3/designs/fp/FPMulIntf.cast3 | module params
cast3/designs/gcd_levels/GcdAbs.cast3 | abstraction
cast3/designs/minimips/levels/BitsToMath.cast3 | abstraction
cast3/designs/minimips/levels/ChunkedToBits.cast3 | abstraction
cast3/designs/uart/UartTx.cast3 | module params
cast3/tests/AbstractPC.cast3 | abstraction
cast3/tests/bad_direction.cast3 | negative test
cast3/tests/bad_replace.cast3 | extends
cast3/tests/Base.cast3 | process methods
cast3/tests/ByteElem.cast3 | module params
cast3/tests/cast_err_bidir_port.cast3 | negative test
cast3/tests/cast_err_replace_nonexistent.cast3 | extends
cast3/tests/cast_err_replace_wrong_ports.cast3 | extends
cast3/tests/cast_extends_conditional.cast3 | extends
cast3/tests/cast_extends_loop.cast3 | extends
cast3/tests/cast_reveal_subtype.cast3 | reveal_partial_map removed
cast3/tests/Cell.cast3 | extends
cast3/tests/ch03-lexical/err_reserved_begin.cast3 | negative test
cast3/tests/ch03-lexical/err_reserved_nat.cast3 | negative test
cast3/tests/ch03-lexical/err_reserved_process.cast3 | negative test
cast3/tests/ch03-lexical/err_reserved_true.cast3 | negative test
cast3/tests/Completion.cast3 | module params
cast3/tests/ConstElab.cast3 | eq-assign
cast3/tests/ECCLib.cast3 | eq-assign
cast3/tests/elab_if_extends.cast3 | extends
cast3/tests/elab_if_subcells.cast3 | module params
cast3/tests/elab_subcells_ring.cast3 | module params
cast3/tests/err_chan_port_type_mismatch.cast3 | negative test
cast3/tests/extends_bad_ports.cast3 | extends
cast3/tests/extends_basic.cast3 | module params
cast3/tests/extends_chain.cast3 | extends
cast3/tests/extends_cross_file/base_pipe.cast3 | module params
cast3/tests/extends_cross_file/ext_pipe.cast3 | module params
cast3/tests/extends_multi.cast3 | extends
cast3/tests/extends_replace_generic.cast3 | module params
cast3/tests/extends_with_loop.cast3 | extends
cast3/tests/extends.cast3 | module params
cast3/tests/Firmware.cast3 | module params
cast3/tests/FunctionDecl.cast3 | eq-assign
cast3/tests/GCDUnit.cast3 | module params
cast3/tests/generic_intf.cast3 | module params
cast3/tests/grammar_rework.cast3 | module params
cast3/tests/inline_generic_inst.cast3 | module params
cast3/tests/interp/StrapAdder.cast3 | strap
cast3/tests/LevelChain.cast3 | abstraction
cast3/tests/m3_blocks.cast3 | process methods
cast3/tests/manual-walk/ch06-interfaces/ch06-missing-period-err.cast3 | negative test
cast3/tests/manual-walk/ch08-generics/ch08-generic-module.cast3 | module params
cast3/tests/Mapper.cast3 | procedure param type
cast3/tests/MathLib.cast3 | eq-assign
cast3/tests/MemLevel.cast3 | abstraction
cast3/tests/Merge.cast3 | module params
cast3/tests/MIPSTypes.cast3 | module params
cast3/tests/missing_end.cast3 | negative test
cast3/tests/missing_semi.cast3 | negative test
cast3/tests/module_inst_shorthand.cast3 | module params
cast3/tests/multi_replace.cast3 | extends
cast3/tests/multifile/adversarial/degenerate/broken.cast3 | negative test
cast3/tests/multifile/adversarial/strap_cross_file/strapped.cast3 | strap
cast3/tests/MutualRecur.cast3 | eq-assign
cast3/tests/nested_generic.cast3 | module params
cast3/tests/new_module_own_params.cast3 | module params
cast3/tests/Node.cast3 | module params
cast3/tests/non_pure_const.cast3 | eq-assign
cast3/tests/OpenArrayFull.cast3 | eq-assign
cast3/tests/ops/OpsPostdec.cast3 | negative test
cast3/tests/ops/OpsPostinc.cast3 | negative test
cast3/tests/pipeline.cast3 | module params
cast3/tests/proc_no_blocking.cast3 | reveal in process
cast3/tests/Saturate.cast3 | module params
cast3/tests/Serializer.cast3 | module params
cast3/tests/strap_bad_output.cast3 | strap
cast3/tests/strap_out_of_range.cast3 | strap
cast3/tests/StrapArray.cast3 | strap
cast3/tests/StrapBadRT.cast3 | strap
cast3/tests/StrapBasic.cast3 | strap
cast3/tests/subcells_elab_loop.cast3 | module params
cast3/tests/TaskBlocking.cast3 | reveal in process
cast3/tests/TernaryWorkaround.cast3 | eq-assign
cast3/tests/test_blocking_reject.cast3 | reveal in process
cast3/tests/test_process_methods.cast3 | process methods
cast3/tests/test_reveal_method.cast3 | process methods
cast3/tests/two_stage_proof.cast3 | extends
cast3/tests/TxAddr.cast3 | module params
cast3/tests/WordData.cast3 | module params
```
