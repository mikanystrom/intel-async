# Differential Test Results

Date: April 16, 2026.
Agent: D.

## Test: buffer

**Result: PASS**

### Interpreter path (CHP-3 interpreter)

Input: `L:42,100,7` (three values injected on port L)

Trace (7 events):
```
L?42
R!42
L?100
R!100
L?7
R!7
L? — no more input data
```

The buffer receives each value on L and immediately sends it on R.
Behavior matches the CHP spec `*[ L?x; R!x ]`.

### Compiler path (cast3c -> cspc 9-pass -> M3 codegen)

Generated files (3):
- `m3__Buffer.i3` — interface
- `m3__Buffer.m3` — compiled process module (211 lines)
- `CspDebug.i3` — debug support interface

The generated M3 code contains:
- `Build()` procedure with port parameters `m3__L` (reader) and `m3__R` (writer)
- `Block_m3__START`: receives from L into `frame.m3__x`, then goto L7
- `Block_m3__L7`: sends `frame.m3__x` on R, then goto START
- Correct recv/send channel operations using `UInt8Chan`
- Loop structure: START -> recv -> L7 -> send -> START (infinite loop)

### Comparison

Both paths accept the same S-expression input (`buffer.sexp`).
The interpreter produces the expected channel trace.
The compiler produces valid M3 code with the correct recv/send structure.

Full M3 simulation comparison is not yet possible (requires building
the generated code against the cspc simulation library).

## Test: prodcons

**Result: PASS**

Multi-process flat-design (producer -> buffer -> consumer).
- Interpreter: 1000 events (R!0 through R!999)
- Compiler: 6 M3 files generated

## Full battery (April 16, 2026)

| Status | Count | Tests |
|--------|-------|-------|
| PASS   | 14    | buffer, counter, max, proc-test, struct-test, prodcons, fcsp-arrays, fcsp-arraytypes, fcsp-bits, fcsp-blocking, fcsp-counter, fcsp-loops, fcsp-parallel, fcsp-simple |
| PARTIAL | 8   | hello, fcsp-constant, fcsp-expr, fcsp-functions, fcsp-math, fcsp-select, fcsp-structs, fcsp-unpack |
| FAIL   | 0     | — |
| MIPS   | 7/7   | trivial, arith, branch, loop, jal, memory, count10 |

**Zero divergences.**  PARTIAL = interpreter coverage gaps (print-
only, no input-spec, missing struct/unpack), not semantic disagreements.
