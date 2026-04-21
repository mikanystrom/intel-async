# MIPS Pipeline Multi-Process Interpreter Test Report

**Date**: 2026-04-21

## Test Configuration

- **Design**: `cast3/designs/minimips/pipeline/MiniMipsPipeline.cast3`
- **Processes**: 7 (Fetch, Decode, Execute, MemStage, Writeback, RegFile, DataMem)
- **Channels**: ~40 internal, 3 external (LoadAddr+, LoadData-, Result+)
- **Test input**: trivial.hex (5 MIPS instructions: print 42, exit)
- **Interpreter**: `run-design-multi-process` via `interp-design`

## Results

### Elaboration: PASS (with warnings)

The pipeline elaborates to a flat-design with 15 process entries
(8 module definitions + 7 instantiated copies). 21 type-check
warnings (unresolved qualified types, int→bits truncation) — none
fatal.

### Interpretation: FAIL — crashes at instruction unpack

The multi-process scheduler starts and completes 3 rendez-vous:

```
[fetch] fd_instr![list:5] ── [dec] fd_instr?[list:5]
[fetch] fd_pc!0            ── [dec] fd_pc?0
[fetch] fd_delay!0         ── [dec] fd_delay?0
```

Then crashes:
```
ERROR: arithmetic-shift: not exact integers
```

in `unpack-bits` — the Decode stage tries to unpack the instruction
word, but the value is a LIST of 5 integers instead of a single
integer.

### Root Cause: `run-multi-scheduler` input queue wrapping bug

**File**: `cast3/elaborate/src/interp.scm`, line 2886

```scheme
(let ((input-queues (map (lambda (inp) (cons (car inp) (list (cdr inp))))
                         channel-inputs)))
```

The `(list (cdr inp))` wraps the value list in an EXTRA layer:
- Input: `("LoadData" 603979777 604438570 12 604438538 12)`
- After wrapping: `("LoadData" (603979777 604438570 12 604438538 12))`
- First pop: `(cadr queue-entry)` = `(603979777 604438570 ...)` — the WHOLE list

It should be:
```scheme
(let ((input-queues (map (lambda (inp) (cons (car inp) (cdr inp)))
                         channel-inputs)))
```

So each pop returns ONE value: `603979777`, then `604438570`, etc.

The single-process version (`run-single-process`, line 3120) uses
`(input-queue (cdr inp))` which works correctly because the
exec-loop's recv handler does `(car queue)` / `(cdr queue)` on
the inner list.

**Fix**: Change `(list (cdr inp))` to `(cdr inp)` at line 2886.
This is a one-character fix (`list` → nothing).

### What Would Happen After the Fix

With the queue fix, the pipeline would:

1. **Fetch** sends `LoadAddr!0` (auto-accepted), receives
   `LoadData?603979777` (first instruction from queue).
2. **Fetch** sends instruction, PC, delay-slot flag to **Decode**
   via 3 internal channels (fd_instr, fd_pc, fd_delay).
3. **Decode** unpacks the instruction, reads register file
   (rf_rd_idx, rf_rd_val), sends decoded fields to **Execute**
   via 12 channels.
4. **Execute** computes result, sends to **MemStage** via 12 channels.
5. **MemStage** passes through (no memory op for ADDIU), sends
   to **Writeback** via 9 channels.
6. **Writeback** writes back to register file (rf_wr_idx, rf_wr_val,
   rf_wr_en) and sends branch feedback to **Fetch** (wb_taken,
   wb_target, wb_halt).
7. Loop repeats for the next instruction.

After 5 instructions, the SYSCALL handler in Writeback sends
the halt signal, and Fetch exits its loop.

### Additional Concerns

1. **SYSCALL handling**: The pipeline's Writeback stage handles
   SYSCALL by sending on the Result port. The multi-process
   scheduler auto-accepts sends on parent output ports. But the
   Result value (42) may be sent as a raw integer without the
   `print()` formatting that the sequential model uses.

2. **Register file initialization**: The RegFile process starts
   with all-zero registers. The first ADDIU writes $v0 = 1, but
   the register file write happens through the Writeback → RegFile
   channel path. The timing must be correct (write before next
   read).

3. **Performance**: With 7 processes and ~40 channels, each
   instruction requires ~60 rendez-vous operations. The scheduler
   is O(n²) per rendez-vous (scans all blocked processes). For 5
   instructions × 60 operations = 300 scheduler steps, this
   should complete in seconds.

4. **Delay slot**: The pipeline implements MIPS delay slots. The
   trivial.hex has no branches, so delay-slot handling is not
   exercised.

## Recommendation

1. Fix the one-line queue wrapping bug in `run-multi-scheduler`.
2. Re-run the pipeline test.
3. If SYSCALL output handling differs from sequential model,
   add `print()` support in the pipeline's Writeback stage or
   handle Result port sends specially in the test harness.
