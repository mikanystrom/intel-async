# MiniMIPS End-to-End Milestone

## Goal

The CAST-3/CHP-3 interpreter executes the existing MiniMIPS test
programs (compiled C and assembly) and produces output matching
the existing FCSP simulator.

This is the **north star** for the language implementation.
Every gap in the interpreter, elaborator, parser, and tooling
that prevents this end-to-end run is a real gap.  Hitting it
means the entire toolchain works on a non-trivial design.

## Success criterion

```
$ bash scripts/run-minimips-test.sh count10k
[interpreter trace]
...
Final state:
  PC = 0x...
  $v0 = 10000
  $sp = ...
  ...
PASS — matches existing simulator output
```

The same script must run at least these test programs:

| Test | Source | Description |
|------|--------|-------------|
| `trivial.hex` | hand-written | Smallest possible — exits immediately |
| `arith.hex` | hand-written | ALU operations |
| `branch.hex` | hand-written | Conditional branches |
| `loop.hex` | hand-written | Backward branches |
| `jal.hex` | hand-written | Function call/return |
| `memory.hex` | hand-written | Load/store |
| `count10k` | C | Counts to 10000 |
| `collatz` | C | Collatz conjecture |
| `fibonacci` | C | Fibonacci sequence |
| `sort` | C | Bubble sort |

These programs already exist in `csp/mips/tests/`.

## Verification

The existing FCSP simulator (built from `mips_seq.csp` via cspc)
is the reference.  For each test, run both:

1. The existing simulator: `csp/mips/build/sim < tests/X.hex`
2. The new interpreter: `cast3 interp designs/minimips/mips_seq.cast3 < tests/X.hex`

Compare the final register file contents (or specific syscall
output) byte-for-byte.

## What this forces

### Critical gaps (from interpreter-gaps-2026-04-10.md)

The interpreter is currently 50% IMPLEMENTED.  This milestone
forces filling these specific gaps:

1. **Bit ranges `x{hi:lo}`** — MIPS decode uses bit-field
   extraction extensively (`opcode := instr{31:26}`).
2. **Loading from a flat-design with subcells** — even though
   the sequential MIPS is single-process, the interpreter must
   read the elaborated S-expression and run it without manual
   sproc construction.
3. **Procedure calls in expressions** — `add_overflows(...)` in
   selection guards.  Tested in toy examples but not at scale.
4. **Top-level subcells loading** — needed when we move to the
   pipeline version.

### Foreign procedure interface

The MIPS test programs are loaded from `.hex` files.  The
interpreter needs a way to call into M3 (or Scheme) to read
the file.  Options:

- **A**: Add `external procedure read_hex_file(filename : -text;
  base : -nat; mem : +- array of bits[32])` and implement it
  as a builtin in the interpreter.
- **B**: Pre-load the array via a Scheme initialiser before
  starting the interpreter (no language change, but loses
  composability).
- **C**: Add a `--load file=path/to/hex,target=array_name`
  command-line option to the interpreter driver.

Option A is the cleanest and forces the foreign-procedure
mechanism that the language already declares.

### Pseudo-syscalls

The MIPS test programs use SYSCALL for output (print_int,
print_string, exit).  The interpreter must implement these:

- `$v0 = 1` (print_int): print `$a0` as a decimal integer
- `$v0 = 4` (print_string): print null-terminated string at `$a0`
- `$v0 = 10` (exit): terminate the simulation
- `$v0 = 11` (print_char): print `$a0` as a character

These are not part of the language; they are an interpreter
extension.

## Phases

### Phase 1: Foundations (must work before any test runs)

- [ ] Bit range extraction `x{hi:lo}` in interpreter
- [ ] Procedure call in expression context with full coverage
- [ ] Top-level loading of single-process flat-design
- [ ] Foreign procedure `read_hex_file`
- [ ] Pseudo-syscall implementation

### Phase 2: Smallest test (`trivial.hex`)

- [ ] Trivial.hex parses, instruction memory loads
- [ ] Fetch one instruction
- [ ] Decode it
- [ ] Execute exit syscall
- [ ] Interpreter terminates

### Phase 3: Branches and arithmetic (`arith.hex`, `branch.hex`)

- [ ] R-type ALU instructions execute correctly
- [ ] I-type ALU instructions execute correctly
- [ ] Conditional branches (BEQ, BNE) work
- [ ] PC + delay slot mechanics work

### Phase 4: Function calls (`jal.hex`, `loop.hex`)

- [ ] JAL/JR work
- [ ] Stack pointer manipulation via SW/LW works
- [ ] Backward loops terminate

### Phase 5: Memory (`memory.hex`)

- [ ] LB, LH, LW, SB, SH, SW work
- [ ] Byte addressing within word works
- [ ] Load alignment exceptions work

### Phase 6: Compiled C programs

- [ ] count10k completes with correct output
- [ ] collatz completes with correct output
- [ ] fibonacci completes with correct output
- [ ] sort produces sorted output

### Phase 7: Pipeline decomposition

- [ ] Port the 7-process pipeline to CAST-3
- [ ] Multi-process interpreter runs the pipeline
- [ ] Output matches sequential reference for all tests
- [ ] Refinement proof in Lean (optional, future work)

## Tracking

Each phase is tracked in this document.  Status updated as
agents complete work.

## Why this is the right target

- **Concrete**: either it runs and matches, or it does not.
- **Realistic**: the test programs are actual C code.
- **Forcing**: every gap shows up; no half-implemented features.
- **Self-contained**: no dependency on external EDA tools.
- **Reusable**: the `.hex` files are stable across language revisions.
- **Demonstrable**: a 60-second video of the interpreter executing
  collatz makes the language real.
