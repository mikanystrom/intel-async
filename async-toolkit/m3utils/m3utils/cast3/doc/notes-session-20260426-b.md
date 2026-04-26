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

4. Critical reading of the CAST-3/CHP-3 reference manual
   (cast3/doc/cast3-manual.tex). Look for: inconsistencies
   between sections, gaps where constructs are used in examples
   but never defined, contradictions between prose and grammar,
   unclear semantics (what happens when X meets Y?), missing
   error conditions, features described but not implemented in
   the parser/elaborator/compiler, features implemented but not
   documented. Produce a findings report — not fixes, just the
   list of issues with section references.
