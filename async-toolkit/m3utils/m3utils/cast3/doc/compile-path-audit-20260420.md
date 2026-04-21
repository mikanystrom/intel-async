# Cast3c Compiler Path Audit

Date: April 20, 2026. Agent: B.

## Pipeline: parse → elaborate → adapter → cspc

### Step 1: Parse (cast3fe)

| File | Parse |
|------|-------|
| cast3/tests/buffer.cast3 | **PASS** |
| cast3/designs/adder/BitSlice.cast3 | **PASS** |
| cast3/designs/buf_pipeline/BufPipeline.cast3 | **PASS** |
| cast3/designs/gcd/GCD.cast3 | **PASS** |

### Step 2: Elaborate

| File | Elaborate | Processes |
|------|-----------|-----------|
| buffer.cast3 | **PASS** | 1 |
| BitSlice.cast3 | **PASS** | 1 |
| BufPipeline.cast3 | **PASS** | 1 |
| GCD.cast3 | **PASS** | 1 |

### Step 3: Adapter (chp3-to-cspc)

| File | Adapter | Cells |
|------|---------|-------|
| buffer.cast3 | **PASS** | 1 (Buffer) |
| BitSlice.cast3 | **PASS** | 1 (BitSlice) |
| BufPipeline.cast3 | **PASS** | 1 (BufPipeline) |
| GCD.cast3 | **PASS** | 1 (GCD) |

Adapter output format: `("Name" do (#t (sequence ...)))`

### Step 4: cspc loaddata1! + compile!

| File | loaddata1! | compile! |
|------|-----------|----------|
| buffer.cast3 | **FAIL** | — |

**Failure**: `Attempt to cdr of a non-Pair:do` in `switch-proc!`.

cspc's `switch-proc!` expects the cell body in a specific
format: a list of blocks that it can iterate with `cdr`.
The adapter produces `("Buffer" do (#t (sequence ...)))` where
the second element is the atom `do`, not a list. cspc tries
to `(cdr do)` which fails.

The adapter output format does not match cspc's expected input
format. This is the bridge gap between the CHP-3 adapter and
the FCSP compiler pipeline.

## Summary

| Step | Status |
|------|--------|
| Parse | 4/4 PASS |
| Elaborate | 4/4 PASS |
| Adapter | 4/4 PASS |
| cspc compile | **0/4 FAIL** |

The pipeline works through parse → elaborate → adapter. The
blocker is the cell format mismatch between the cast3c adapter
output and cspc's loaddata1!/switch-proc! input format.

## What's needed

The adapter (cast3c-adapter.scm) produces cells in format:
```
("Name" do (#t (sequence (var1 ...) (recv ...) (send ...))))
```

cspc expects cells in format:
```
(Name PORTS CODE)
```
where PORTS is a list of `(port name dir width)` entries and
CODE is the process body as a list of blocks.

The bridge needs to:
1. Emit port declarations as a separate PORTS structure
2. Emit the process body without the `do` wrapper
3. Use symbols for cell names (not strings)

This is the cast3c-adapter's responsibility. The adapter
currently handles expression/statement conversion correctly
but does not produce the full cspc cell envelope.
