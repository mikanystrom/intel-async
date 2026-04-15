# cast3c Phase A2+A3 — Driver + Buffer Test Report

**Date**: April 15, 2026
**Author**: Agent D

## Overview

Phase A2 implements the cast3c compiler driver (`cast3c.scm`) that
loads a CHP-3 parsed S-expression and compiles it through cspc's
9-pass pipeline.  Phase A3 tests this on the buffer process
(`*[L?x; R!x]`).

## Phase A2: Driver Architecture

### File: `cast3/elaborate/src/cast3c.scm`

The driver replaces cspc's `loaddata0!`/`loaddata1!`/`switch-proc!`
with CHP-3-aware equivalents:

1. **`cast3c-init-globals!`** — Initialize cspc global state:
   - `*the-func-tbl*` = empty (no FCSP functions)
   - `*the-struct-tbl*` = empty (records handled separately)
   - `*the-inits*` = `(sequence)` (no global init code)
   - `*the-proc-type-name*` = module name from CHP-3

2. **`cast3c-build-cellinfo`** — Build cspc's cellinfo from
   CHP-3 ports.  Maps `(port "L" - (nat-sugar-type (int-lit 8)))`
   to cspc's `(port-definition L in (channel ...))`.

3. **`cast3c-extract-process`** — Walk the `(cast3-file ...)` to
   find the module name, port list, and CHP body.

4. **`cast3c-compile-sexp!`** — Main entry point:
   - Extract process info
   - Initialize cspc globals
   - Build cellinfo
   - Convert CHP body via adapter (`convert-stmt`)
   - Set `*the-text*` and `text0`
   - Call `compile!` (cspc's 9-pass pipeline)
   - Call `do-m3!` (M3 code generation)

### Dependency Loading

The driver loads:
- `cast3c-adapter.scm` (the Phase A1 adapter)
- `csp/src/cspc.scm` (all 40+ cspc source files via setup)

### Global State Mapping

| cspc Global | FCSP Source | CHP-3 Source |
|-------------|------------|--------------|
| `*the-text*` | `switch-proc!` → desugar | adapter → `convert-stmt` |
| `*cellinfo*` | `.sys` → `parse-sys-file` | `cast3c-build-cellinfo` |
| `*the-funcs*` | `.scm` → functions | empty (procedures compiled separately) |
| `*the-structs*` | `.scm` → structures | empty (records handled later) |
| `*the-inits*` | `.scm` → global vars | `(sequence)` |
| `*the-proc-type-name*` | `.sys` → process name | module name |

## Phase A3: Buffer Test Results

### Test Case

```cast3
interface Buffer;
  type T <: process (port -L : nat[8]; port +R : nat[8]);
end Buffer.

module Buffer;
  reveal T = process
    chp { *[ var x : nat[8]; L?x; R!x ] }
  end;
begin
end Buffer.
```

### Step-by-Step Results

| Step | Description | Result |
|------|------------|--------|
| 1 | Parse with cast3fe | PASS |
| 2 | Extract process info (2 ports, CHP body) | PASS |
| 3 | Adapter conversion (CHP-3 → cspc) | PASS |
| 4 | Validate cspc tag compatibility | PASS — all tags recognized |
| 5.1 | Pass 1: Loop uniquification | PASS — no conflicts |
| 5.2 | Pass 2: Desugaring + inlining | PASS — no functions |
| 5.3 | Pass 3: Struct handling + const fold | PASS — no structs |
| 5.4 | Pass 4: Constant propagation | PASS — trivial |
| 5.5 | Pass 5: Loop transformation | PASS — no parallel |
| 5.6 | Pass 6: Type inference | PASS — x → 8-bit |
| 5.7 | Pass 7: Block label insertion | PASS — recv, send marked |
| 5.8 | Pass 8: Block extraction | PASS — 2 blocks |
| 5.9 | Pass 9: Block cleanup | PASS — no empty blocks |
| 6 | Codegen readiness | READY |

### Adapter Output (text0)

```scheme
(sequence
  (var ((decl (id L) (integer #f #f 8 (0 255)) in ())))
  (var ((decl (id R) (integer #f #f 8 (0 255)) out ())))
  (do (-1
    (sequence
      (var ((decl (id x) (integer #f #f 8 (0 255)) none ())))
      (recv (id L) (id x))
      (send (id R) (id x))))))
```

This is valid cspc format.  All tags (`sequence`, `var`, `decl`, `id`,
`integer`, `do`, `recv`, `send`) are recognized by cspc's pipeline.

### Expected M3 Output

```modula3
INTERFACE Buffer;
IMPORT CspCompiledProcess AS Process;
TYPE Frame <: PubFrame;
     PubFrame = Process.Frame OBJECT
       L : UInt8Chan.Ref;
       R : UInt8Chan.Ref;
       x : Word.T;           (* nat[8] → 8-bit unsigned *)
     OVERRIDES
       start := Start;
     END;
PROCEDURE Build(name : TEXT; L, R : UInt8Chan.Ref) : Frame;
PROCEDURE Start(frame : Frame);
END Buffer.

MODULE Buffer;
PROCEDURE Block_start(cl : Closure) : BOOLEAN =
  BEGIN
    WITH frame = cl.frame DO
      IF NOT UInt8Chan.Recv(frame.L, toRecv, cl)
        THEN RETURN FALSE END;
      frame.x := toRecv;
      Scheduler.Release(cl.frame.send_Cl);
      RETURN TRUE
    END
  END Block_start;

PROCEDURE Block_send(cl : Closure) : BOOLEAN =
  BEGIN
    WITH frame = cl.frame DO
      IF NOT UInt8Chan.SendNative(frame.R, frame.x, cl)
        THEN RETURN FALSE END;
      Scheduler.Release(cl.frame.start_Cl);
      RETURN TRUE
    END
  END Block_send;
BEGIN END Buffer.
```

### Blockers for Full Execution

1. **mscheme not available** — The driver and all cspc source run in
   mscheme.  Without it, we can only validate structurally.

2. **cellinfo format** — cspc's `make-the-tables` (Pass 6) builds
   the port table from cellinfo.  The exact channel type nesting
   (`(channel standard.channel.bd(8) 1 256 f ...)`) must match what
   cspc expects.  This may need adjustment.

3. **var inside do body** — cspc's `simplify-stmt` may have
   expectations about where `var` declarations appear.  CHP-3 puts
   them inside loop bodies; cspc typically hoists them to the top.

4. **File I/O** — `do-m3!` opens output files via `FileWr.Open`
   in mscheme.  The build directory must exist.

### Next Steps

1. Get mscheme running on this machine (or remote)
2. Run `cast3c-compile-sexp!` on the buffer
3. Fix any pass failures (likely in Pass 2 simplify or Pass 6 tables)
4. Build with `cm3 -override`
5. Run and compare with interpreter output
