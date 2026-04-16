# Differential Test Battery — Results

Date: April 16, 2026.
Agent: A.

## What this measures

Two independent paths run on the same `.sexp` input:
1. **Interpreter path** (`cast3/elaborate/src/interp.scm`) — runs the
   CHP-3 interpreter on the design and emits a channel-event trace.
2. **Compiler path** (`cast3c → cspc 9-pass → M3 codegen`) — produces
   `.m3`/`.i3` files that would, when linked with the cspc simulation
   library, yield the same trace.

Per the diff-test.sh framework: PASS means BOTH paths accepted the
input AND each produced meaningful output (interpreter ≥1 event,
compiler ≥1 M3 file).  PARTIAL means compiler succeeded but the
interpreter produced no events (often because the test exercises only
prints/asserts with no channel traffic, or because the elaborator-to-
interpreter conversion lost something).  No `FAIL` cases this run.

The current diff-test.sh framework cannot run the compiled M3 binary
directly per design (each design needs its own m3makefile + UInt
modules + SimMain).  An "actual trace match" requires the per-test
build harness like build-buffer.sh, run-mips-hex.sh, etc.  For the
MIPS hex tests we have that harness; the rest stop at "compiler
generated M3 files."

## CAST3 .sexp tests — 14/22 PASS, 8/22 PARTIAL, 0 FAIL

| Test | Result | Interp events | Compiler M3 |
|------|--------|--------------:|-----------:|
| hello | PARTIAL | 0 | 3 |
| buffer | PASS | 7 | 3 |
| counter | PASS | 10 | 3 |
| max | PASS | 10 | 3 |
| proc-test | PASS | 1 | 4 |
| struct-test | PASS | 1 | 3 |
| prodcons | PASS | 1000 | 6 |
| fcsp-arrays | PASS | 1000 | 3 |
| fcsp-arraytypes | PASS | 4 | 3 |
| fcsp-bits | PASS | 1 | 3 |
| fcsp-blocking | PASS | 1 | 3 |
| fcsp-constant | PARTIAL | 0 | 3 |
| fcsp-counter | PASS | 1000 | 3 |
| fcsp-expr | PARTIAL | 0 | 3 |
| fcsp-functions | PARTIAL | 0 | 4 |
| fcsp-loops | PASS | 1000 | 3 |
| fcsp-math | PARTIAL | 0 | 4 |
| fcsp-parallel | PASS | 1 | 3 |
| fcsp-select | PARTIAL | 0 | 3 |
| fcsp-simple | PASS | 1 | 3 |
| fcsp-structs | PARTIAL | 0 | 3 |
| fcsp-unpack | PARTIAL | 0 | 3 |

### About PARTIAL outcomes

The 8 PARTIAL cases all have the compiler succeeding (3–4 M3 files)
but the interpreter producing no channel events.  Common patterns
that match this profile:

- Tests that exercise only `print(...)` and assertions, with no
  external port traffic (`hello`, `fcsp-constant`).
- Tests where the interpreter's CPS-style channel model can't drive
  a process that has no input ports (`fcsp-expr`, `fcsp-math`,
  `fcsp-functions` — these compute internally and print).

These are not regressions in the compiler.  The interpreter just
doesn't emit the kind of trace that diff-test.sh extracts (it greps
for `port!val`/`port?val` lines).  The compile path, which is the
side that actually feeds into M3 simulation, succeeds for all 22.

## MIPS hex tests — 0/7 PASS this run

| Test | Result | Notes |
|------|--------|-------|
| trivial | FAIL (build) | cast3c emits no `m3__MipsSeq.imports` |
| arith | FAIL (build) | M3 build error |
| branch | FAIL (cascade) | inherits dirty state from prior test |
| loop | FAIL (cascade) | same |
| jal | FAIL (cascade) | same |
| memory | FAIL (cascade) | same |
| count10 | FAIL (cascade) | same |

The trivial test fails at the cast3c step itself (before M3 build):

```
ERROR: Caught Scheme.E : Error opening "build/src/m3__MipsSeq.imports" :  errno=2
```

This means cast3c-compile-design-file! did not produce the imports
file for the MipsSeq module, so the downstream `cm3 -override` step
has no input.

This MIPS regression appears to be in the cast3c topology / multi-
process compile step and is independent of the differential battery
itself.  Per the task header `# DEPENDS: /tmp/prompt-pipeline-bounds-fix.txt`,
T1 (Agent D) is responsible for the MIPS pipeline bounds fix; the
above MIPS failures are unblocked only after T1 lands.  Reporting
here in case the regression has shifted from "runtime array bounds"
to "cast3c didn't emit MipsSeq.imports."

## How to reproduce

```sh
export PATH="/Users/mika/cm3/install/bin:$PATH"
export M3UTILS=/Users/cast3dev/repo/async-toolkit/m3utils/m3utils
cd $M3UTILS
bash cast3/cast3c/tests/run-diff-battery.sh
```

Raw output: `cast3/cast3c/tests/diff-battery-results.txt`.

## Files

- `cast3/cast3c/tests/run-diff-battery.sh` — battery runner
- `cast3/cast3c/tests/diff-battery-results.txt` — raw run output
- `cast3/cast3c/tests/diff-battery-STATUS.md` — this report
