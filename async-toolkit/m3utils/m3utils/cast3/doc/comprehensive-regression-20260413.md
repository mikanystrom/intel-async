# Comprehensive Regression — 2026-04-13

**Validator**: Agent A

---

## 1. IEEE 754 fadd Interpreter Validation

8 test vectors, all pass:

| # | Test | A (hex) | B (hex) | Expected | Actual | Status |
|---|------|---------|---------|----------|--------|--------|
| 1 | 1.0 + 1.0 | 3F800000 | 3F800000 | 40000000 | 40000000 | PASS |
| 2 | 0.0 + 0.0 | 00000000 | 00000000 | 00000000 | 00000000 | PASS |
| 3 | Inf + 1.0 | 7F800000 | 3F800000 | 7F800000 | 7F800000 | PASS |
| 4 | 1.0 + 0.0 | 3F800000 | 00000000 | 3F800000 | 3F800000 | PASS |
| 5 | 1.0 + (-1.0) | 3F800000 | BF800000 | 00000000 | 00000000 | PASS |
| 6 | 2.0 + 2.0 | 40000000 | 40000000 | 40800000 | 40800000 | PASS |
| 7 | NaN + 1.0 | 7FC00000 | 3F800000 | 7FC00000 | 7FC00000 | PASS |
| 8 | Inf + (-Inf) | 7F800000 | FF800000 | 7FC00000 | 7FC00000 | PASS |

Coverage: normal add, zero handling, infinity, NaN propagation,
opposite-sign cancellation, carry propagation, Inf-Inf → NaN.

Not yet tested: denormal, alignment shift (different exponents),
rounding modes, overflow to Inf, very small + very large.

## 2. SHA256 Multi-File Elaboration

3 files: sha256_types.cast3, sha256_compress.cast3, sha256_top.cast3

| Step | Status |
|------|--------|
| Parse all 3 | PASS |
| Multi-file elaborate | PASS (3+ processes in output) |

## 3. Regression Gate

```
verify-port-keyword-regression.sh: PASS — no regressions detected
  Parser positive: 109 tests
  Parser error: 63 tests
  Ops parser: 20/27 baseline, 27/27 actual
  MiniMIPS hex: 7/7
  Design parse: 47/54 baseline, 54/54 actual
```

## 4. Lean Build + Sorry Count

```
lake build Cast3 Cast3Proofs: Build completed successfully
Sorry markers: 25
  FPAddCorrectness.lean: 4 (new scaffolding)
  MipsPipelineRefinement.lean: ~4
  SlackElasticityReal.lean: ~4
  NetworkSemantics.lean: ~2
  Other: ~11
```

## Summary

| Area | Result |
|------|--------|
| fadd test vectors | 8/8 PASS |
| SHA256 multi-file | PASS |
| Regression gate | PASS |
| Lean build | PASS (25 sorry) |
