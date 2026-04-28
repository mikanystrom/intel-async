# Session Notes — April 26, 2026 (Part 2)

## Open Issues

1. Interpreter: randomize nondeterministic selection guard
   evaluation order. Currently picks first true guard, which
   masks bugs — nondeterminism should BEHAVE nondeterministically.
   Shuffle guard order on every evaluation. This will immediately
   surface the FP priority cascade bug and any other misuse of `:`.

2. Write a dedicated test for nondeterministic guard randomization.
   A process with `:` and overlapping guards must produce different
   orderings across runs (or within a run). Verify that first-match
   bias is gone.

3. Run the FPAdd smoke test (1.0 + 2.0 = 3.0) through the
   interpreter with randomized nondet guards. If FPAdd uses `:`
   where guards overlap, the randomization will expose it. Use
   this as a real-world validation of task 1.

4. Critical reading of the CAST-3/CHP-3 reference manual — DONE.
   38 findings (manual-review-findings.md). Author reviewed
   printed copy (manual-annotations-20260426.md). All findings
   vetted and dispositioned in task-manual-revision.md. Two
   manual revision commits applied (c858b26c5, 115cf43f3) with
   changes package for tracked edits.

5. Implementation plan for manual changes → toolchain updates
   written (manual-implementation-plan.md). 12 items covering
   parser, elaborator, interpreter, compiler. Not yet scheduled.

## Completed since Part 1

- Randomize nondet guard order in interpreter — DONE
- Nondet randomization test — DONE
- FPAdd nondet verification — confirmed Inf+(-Inf) bug
- FP nondet fix — all : replaced with [] or #[ in 30+ files
- Alternative FP test implementations removed (1993 lines)
- Pack/unpack field order fix (MSB-first per FCSP)
- Pack/unpack acceptance tests (6 tests, correct expected output)
- Interpreter ref-cell fix (nested out-parameter write-through)
- Interpreter test suite expanded (13 new tests)
- MipsSeq interpreter working — prints 42 for trivial.hex
- All symlinks removed from cast3/ tree (git mv)
- All m3overrides cleaned (single include to top-level)
- 12 semantic warnings promoted to fatal errors
- Minimips build fixed (import("cast3"), no .top)
- nat unbounded → native 32-bit (GMP elimination)

## Open

- MipsSeq compiled sim still 59s for count10k (~1400 IPS).
  nat fix didn't help (MipsSeq uses bits[32] which was
  already native). 17x slower than FCSP 3.4s. Root cause
  unknown — needs profiling of compiled binary.
- Manual implementation plan (12 items) not yet scheduled.
- Manual revision task file ready for doc agent
  (task-manual-revision.md).
