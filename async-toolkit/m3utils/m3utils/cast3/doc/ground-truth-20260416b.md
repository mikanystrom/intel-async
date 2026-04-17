# Ground Truth Re-run — April 16, 2026 (post syntax migration)

Agent: A.
Supersedes: `ground-truth-20260416.md`.

Every number below is from a fresh run on the current commit
(cast3-agent-a after merging origin/csp-decomposition).

## Summary Table

| Suite | Result | Notes |
|-------|--------|-------|
| Full parse sweep | **657/668** OK | 7 expected errors, 4 deliberate negatives |
| Manual walk parse (70) | **69/70** | e14-anon-array (deliberate) |
| Manual walk compile (69) | **50/69** | 19 structural fails |
| Coverage (22) | **20/22** | f21-proc-plus, f22-proc-inout fail compile |
| Diff battery core (4) | **3 PASS, 1 PARTIAL** | hello is print-only |
| cspc regression (13) | **13/13 PASS** | byte-identical SHAs |
| MIPS sequential (7) | **7/7 PASS** | all hex tests run correctly |

## 1. Full Parse Sweep

```
find cast3 -name '*.cast3' -not -path '*/formal/*' -not -path '*/.lake/*'
```

| Metric | Count |
|--------|------:|
| Total .cast3 files | 668 |
| Parse OK | 657 |
| Expected errors (.expected-error) | 7 |
| Unexpected failures | 4 |

The 4 "unexpected" failures are all deliberate negative tests
that don't have `.expected-error` files:
- `edge/20-keyword-id.cast3` — reserved word as identifier
- `edge/21-unicode-id.cast3` — non-ASCII identifier
- `manual-walk/e14-anon-array.cast3` — anonymous array literal
- `multifile/adversarial/degenerate/broken.cast3` — intentionally malformed

**Effective parse rate: 657/657 non-negative files (100%).**

## 2. Manual Walk — 69/70 parse, 50/69 compile

Parse: 69/70 (e14-anon-array is the 1 deliberate failure).

Compile through cast3c: 50/69.  19 structural failures (same set
as the earlier ground-truth — imports, generics, subcells, PRS,
expression gaps like ne/~/rep/abstract).

## 3. Coverage — 20/22

| Feature | Status |
|---------|--------|
| f01–f19 (types, arith, compare, shifts, bit-range, selection, loops, parallel, ghost, pragma, named-type, enum) | **ALL PASS** |
| f20-proc-minus | PASS (was FAIL before grammar fix) |
| f21-proc-plus | FAIL (compile: adapter gap) |
| f22-proc-inout | FAIL (compile: adapter gap) |

Improvement: f20-proc-minus now passes (was 19/22 → now 20/22).

## 4. Diff Battery (core)

| Test | Status |
|------|--------|
| buffer | PASS |
| counter | PASS |
| prodcons | PASS |
| hello | PARTIAL (print-only, no port events) |

## 5. cspc Regression

13/13 PASS, 0 DIFF, 0 FAIL.  Byte-identical SHAs for all baselined
tests.

## 6. MIPS Sequential Hex Tests — 7/7 PASS

All 7 hex tests compile, build, and run correctly:
trivial, arith, branch, loop, jal, memory, count10.

Sample output (count10):
```
count10: 0 1 2 3 4 5 6 7 8 9 HALT
```

Results: 7 ran, 0 failed, 0 skipped.

## What Changed Since Last Ground Truth

| Metric | Previous (20260416) | Current (20260416b) |
|--------|--------------------:|--------------------:|
| Total .cast3 files | ~500 | **668** |
| Parse OK (non-negative) | 278/285 | **657/657** |
| Manual walk compile | 50/69 | **50/69** |
| Coverage | 19/22 | **20/22** (+1) |
| cspc regression | 13/13 | **13/13** |

Key improvements:
- **379 more .cast3 files parse** (from manual-walk, interp,
  multifile, edge, designs additions).
- **Coverage +1**: f20-proc-minus now compiles (grammar accepts
  procedure `-` param direction).
- **Full syntax migration complete**: all non-negative files use
  the REFERENCE_STRUCTURE syntax (direction-before-name, port-as-
  type-constructor, record...end, `[]`/`:` selection).
