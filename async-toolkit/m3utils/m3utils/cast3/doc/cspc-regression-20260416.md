# cspc Regression Check — April 16, 2026

Agent: A.

## Regression run (pre-fix)

```
bash cast3/scripts/check-cspc-no-regression.sh
```

13 tests discovered, 12 PASS, 1 failure:

| Test | Result | Details |
|------|--------|---------|
| simple_46_HELLOWORLD | PASS | |
| equal_46_{A,ASS,B,D,STRING} | PASS | |
| arrays_46_xref | PASS | |
| collatz_46_COLLATZ_40_20_44_44_41_ | PASS | |
| first_46_SYSTEM | PASS | |
| loops_46_{U,W} | PASS | |
| select_46_SELECT | PASS | |
| **equal_46_C** | **FAIL** (no M3) | `expr-range : not an integer expression : #t` |

## Root cause

`equal_46_C` contains `(assign (id x) (&& 10_2 10_1))`.  FCSP's
`&&` on two nonzero integers evaluates to `#t` (Scheme boolean)
during fold-constants.  The resulting `(assign x #t)` reaches the
range analyzer and codegen, which need to map `#t` to an integer.

Commit `911c51794` ("Mode Isolation — gate violations behind
*language-mode*") overzealously gated ALL `#t`/`#f` handling behind
`(chp3-mode?)`, meaning FCSP mode left `#t` unhandled and errored.

This was a Mode Isolation overcorrection: the INTENT was to gate the
CHP-3-specific `true=1` mapping, but the EFFECT was to remove FCSP's
own `true=-1` mapping too.

## Three sites fixed

### 1. `csp/src/interval.scm` — `expr-range`

Before (line 63-64):
```scheme
((and (chp3-mode?) (eq? expr #t)) (make-point-range *big1*))
((and (chp3-mode?) (eq? expr #f)) (make-point-range *big0*))
```

After:
```scheme
((eq? expr #t) (make-point-range (if (chp3-mode?) *big1* (- *big1*))))
((eq? expr #f) (make-point-range *big0*))
```

FCSP: `#t → range[-1]`, CHP-3: `#t → range[1]`.  Both modes: `#f → range[0]`.

### 2. `csp/src/codegen-m3.scm` — `m3-compile-native-int-assign`

Before (line 1714):
```scheme
((and (chp3-mode?) (boolean? rhs))
 (builder (if rhs "1" "0")))
```

After:
```scheme
((boolean? rhs)
 (builder (if rhs (if (chp3-mode?) "1" "-1") "0")))
```

FCSP: `#t → -1`, CHP-3: `#t → 1`.

### 3. `csp/src/codegen-m3.scm` — `m3-set-dynamic-value`

Before (line 1826):
```scheme
((and (chp3-mode?) (boolean? expr))
 (sa "Mpz.set_si(" m3id ", " (if expr "1" "0") ")"))
```

After:
```scheme
((boolean? expr)
 (sa "Mpz.set_si(" m3id ", " (if expr (if (chp3-mode?) "1" "-1") "0") ")"))
```

## Verification (post-fix)

```
bash cast3/scripts/check-cspc-no-regression.sh
```

13/13 PASS.  All 12 previously-passing tests have byte-identical
SHAs.  equal_46_C now generates valid M3 code with `x := -1` for
FCSP's `true=-1` convention.  New baseline saved.

## Principle applied

Per MODE ISOLATION PRINCIPLE (AGENTS.md §57): "same entry point,
different integer mapping per language mode."  Both FCSP and CHP-3
need `#t`/`#f` handling in range analysis and codegen — only the
integer value differs.  The original gating was overly restrictive;
the fix keeps the gate to select which value, not whether to handle
the case at all.
