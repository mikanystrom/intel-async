# Test Coverage Report

**Date**: April 14, 2026
**Auditor**: Agent C

## CHP Construct Coverage

| Construct | Parser tests | Interp tests | Designs | Lean |
|-----------|:-----------:|:------------:|:-------:|:----:|
| send | 80 | 1 | 4 | 46 |
| recv | 68 | — | — | 40 |
| par | 105 | 7 | 23 | 31 |
| sel (nondet) | 46 | 3 | 4 | 29 |
| det-sel | 1 | — | — | — |
| simple-if | — | 1 | — | — |
| loop | 72 | 1 | 6 | 47 |
| counted-loop | — | — | — | — |
| ghost-var-decl | 8 | — | — | — |
| ghost-assign | 8 | — | — | — |
| pragma | 2 | — | 1 | — |
| seq of T | 1 | — | — | — |
| set of T | 4 | — | — | — |
| map from K to V | 1 | — | — | — |
| option T | 1 | — | — | — |
| strap port | 2 | — | — | — |
| port array | 2 | — | — | — |

## Coverage Gaps

### Well-covered (parser + interp + designs + Lean)
- send, recv, par, sel, loop

### Parser-only (no interpreter or Lean exercise)
- ghost-var-decl, ghost-assign, pragma, seq/set/map/option types,
  strap port, port array

### Missing entirely
- counted-loop: no tests at all
- det-sel: only 1 parser test, no interp/design/Lean
- simple-if: only 1 interp test

### Recommendations

1. **Add interp tests for ghost types**: exercise append, len,
   set_insert, map_put in a running interpreter test
2. **Add det-sel to interpreter**: ensure deterministic selection
   is exercised end-to-end
3. **Add counted-loop test**: `<i : 4 : Out!i>` should have a
   parser test + interp test
4. **Add strap to a synthesis test**: verify strap propagation
   through the marked-graph scheduler
5. **Add pragma to a synthesis test**: verify scheduler respects
   schedule_together and max_cycles
