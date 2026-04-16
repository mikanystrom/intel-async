# Mode Isolation Audit — Shared cspc File Modifications

**Date:** April 16, 2026
**Author:** Agent B
**Branch:** cast3-agent-b

## Scope

Identify modifications to `csp/src/*.scm` (shared cspc files that
cast3c also loads) made during cast3c development that potentially
extend FCSP semantics without a `*language-mode*` mode flag.

The Mode Isolation Principle is documented in
`cast3/AGENTS.md` and `~/.claude/projects/-Users-mika-cm3-intel-async/memory/feedback_no_silent_fcsp_extension.md`.

## Methodology

```
git log --oneline --since="2 weeks ago" -- csp/src/
```

For each commit, examined the diff, classified the change, and
verified whether `*language-mode*` gating is present where it
should be.

Regression baseline (`csp/tests/regression-baseline.txt`, 6 tests:
HelloWorld and 5 equal_46_* tests) re-run today and **PASSES** —
all 6 SHAs match.  This means cspc's CURRENT externally-visible
behavior on the baseline tests is unchanged.

## Changes Reviewed

| Commit | Date | Files | Verdict |
|---|---|---|---|
| 2035ee7de | 2026-04-16 | cspc.scm, setup.scm | **SAFE** (mode-flag infrastructure) |
| 90bcf795a | 2026-04-16 | codegen-m3.scm, interval.scm | **VIOLATION** (Scheme `#t`/`#f` handling, ungated) |
| bba9b87fd | 2026-04-15 | tests/sys/*.scm only | **SAFE** (test-only, not source) |
| f160f8dac | 2026-04-15 | m3makefile only | **SAFE** (build infrastructure) |
| 3b2c5dc1e | 2026-04-07 | bigint.scm | **SAFE** (FCSP bug fix, predates cast3c work) |
| d24c3942f | (older) | — | (not reviewed; predates split) |
| 0f4a9d49f | (older) | — | (not reviewed; predates split) |

---

## Detailed Findings

### 1. Commit `2035ee7de` — `*language-mode*` infrastructure — **SAFE**

**Files:** `csp/src/cspc.scm`, `csp/src/setup.scm`

**Change:** Adds the `*language-mode*` variable (defaults to `'fcsp`)
plus `(chp3-mode?)` and `(fcsp-mode?)` helpers.  No call site
consults the variable yet.

**Verdict:** SAFE.  This is the Mode Isolation infrastructure itself.
Default is `'fcsp` so cspc is unaffected.  cast3c's setup.scm sets
it to `'chp3` after loading.

---

### 2. Commit `90bcf795a` — boolean literal `#t`/`#f` handling — **VIOLATION**

**Files:** `csp/src/codegen-m3.scm`, `csp/src/interval.scm`

**Change:** Adds new cases to handle Scheme `#t`/`#f` values in three
shared functions:

- `expr-range` (interval.scm:48): `#t → make-point-range *big1*`,
  `#f → make-point-range *big0*`
- `m3-compile-native-int-assign` (codegen-m3.scm:1690): emits
  `"1"` for `#t`, `"0"` for `#f`
- `m3-set-dynamic-value` (codegen-m3.scm:1797): emits
  `Mpz.set_si(_, 1)` for `#t`, `Mpz.set_si(_, 0)` for `#f`

**Why this is a violation:**

FCSP's documented boolean convention is `true → -1` (all-ones,
two's-complement), not `true → 1`.  Manual section 3.2:

> "In cases where a boolean variable is implicitly converted to int,
>  false is interpreted as 0 and true is interpreted as -1."

cspc's own `fold-constants.scm:404` produces Scheme `#t`/`#f`
values during constant folding:

```scheme
((boolean)
 (if (bigint? res)
     (if (= 0 res) #f #t)
     (do-error)))
```

And `fold-constants.scm:411` correctly maps boolean→string with
FCSP's convention:

```scheme
((boolean? res)
 (if res "-1" "0"))
```

**Before commit 90bcf795a**, if a folded `#t`/`#f` ever reached
`expr-range` or `m3-set-dynamic-value`, the call would error out
("not an integer expression" / "can't set dynamic value").  The
commit "fixes" this by silently mapping to `1`/`0` — which
contradicts FCSP's `true=-1` convention.

**FCSP behavior before:** error or never-reached (depending on
whether a folded `#t` ever propagates to these sites).

**FCSP behavior after:** `#t` silently becomes `1`, NOT `-1`.

**Why the regression baseline still passes:** the 6 baseline tests
(HelloWorld + 5 equal_46_* tests) do not exercise constant-folded
boolean literals reaching codegen.  They produce byte-identical M3
because the new code paths are unreachable on this corpus.  A
broader test corpus might reveal real regressions.

**How to gate it:**

Wrap each of the three new clauses with `(chp3-mode?)`:

```scheme
;; In interval.scm:
((and (chp3-mode?) (eq? expr #t)) (make-point-range *big1*))
((and (chp3-mode?) (eq? expr #f)) (make-point-range *big0*))

;; In codegen-m3.scm m3-compile-native-int-assign:
((and (chp3-mode?) (boolean? rhs))
 (builder (if rhs "1" "0")))

;; In codegen-m3.scm m3-set-dynamic-value:
((and (chp3-mode?) (boolean? expr))
 (sa "Mpz.set_si(" m3id ", " (if expr "1" "0") ")"))
```

For FCSP mode, the previous error-or-skip behavior is preserved.

**Alternative fix (also acceptable):** in cast3c-specific code,
convert `(bool-lit #t)` to integer `1` BEFORE handing the AST to
the shared pipeline.  This avoids touching shared code at all.
The adapter (`cast3c-adapter.scm`) already maps `(bool-lit #t)`
to `1` for most expressions; verify it is consistent everywhere.

---

### 3. Commit `bba9b87fd` — merge with new test cell files — **SAFE**

**Files:** Only `csp/src/tests/sys/Dining*.scm` (test inputs).

**Verdict:** SAFE.  Test-only files, no semantics change.

---

### 4. Commit `f160f8dac` — split cspc into library + executable — **SAFE**

**Files:** Only `csp/src/m3makefile`.

**Verdict:** SAFE.  Build-system reorganization, no source code
changes.  cspc still produces identical output (verified by
`check-cspc-no-regression.sh`).

---

### 5. Commit `3b2c5dc1e` — nan leak in range analysis — **SAFE**

**Files:** `csp/src/bigint.scm` (predates the cast3c development
window, but reviewed because shared file).

**Change:** Replaces `range-extends?` with new `range-straddles?`
predicate in `range-/`, `range-<<`, `range-%` to fix nan
generation on non-negative ranges.  Also strips zero from divisor
to avoid 0/0.

**Verdict:** SAFE.  Pure FCSP bug fix — addresses a crash on valid
FCSP input (`mips_seq.csp` is FCSP).  Behavior change is only on
inputs that previously crashed; no FCSP source that was working
before now produces different output.

---

## Summary

- **1 VIOLATION**: commit 90bcf795a's boolean `#t`/`#f` handling in
  `codegen-m3.scm` and `interval.scm` is not gated by
  `*language-mode*` and silently disagrees with FCSP's `true=-1`
  convention.  The current regression baseline does not catch it
  because the 6 sample tests do not exercise constant-folded
  booleans reaching codegen.

- **0 REGRESSIONS** detected on the current 6-test baseline
  (re-run today: 6/6 PASS, all SHAs match).

- All other shared-file changes are either pure infrastructure
  (mode flag, build split) or pure FCSP bug fixes (nan leak).

## Recommendations (not implemented in this task)

1. **Gate the boolean handling in 90bcf795a** behind
   `(chp3-mode?)` in three call sites
   (`expr-range`, `m3-compile-native-int-assign`,
   `m3-set-dynamic-value`).  Alternative: convert `#t`/`#f` to
   integer 1/0 in cast3c's adapter BEFORE the shared pipeline
   sees them.

2. **Expand the cspc regression baseline** to include tests that
   exercise constant-folded boolean expressions reaching codegen
   (compares of constants, folded boolean literals in init values).
   The current 6-test baseline is too narrow to detect the
   violation in 90bcf795a.

3. **Add a `(chp3-mode?)` audit lint** to flag any new shared-file
   change that branches on Scheme `#t`/`#f` or other CHP-3-introduced
   value types without a mode guard.
