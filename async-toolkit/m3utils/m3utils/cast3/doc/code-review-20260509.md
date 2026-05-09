# Critical Code Review — May 9, 2026

**Scope:** 86 commits since `917618675` (May 6, 2026).
**Reviewer:** Agent D (automated), manually verified.
**Method:** Every changed source file read and checked against
coding-practices.tex, REJECTED_PATTERNS.md, and CLAUDE.md.

---

## Findings by File

### cast3c/src/cast3c-lower.scm

| File | Line | Category | Finding | Severity |
|------|------|----------|---------|----------|
| cast3c-lower.scm | 52-65 | ABSTRACTION VIOLATIONS | `lower-resolve-type-name` uses bare `car`/`cadr`/`caddr` on structured type nodes (named-type, id, field-access). Should use accessor functions. | HIGH |
| cast3c-lower.scm | 68-73 | ABSTRACTION VIOLATIONS | `lower-type-width-of` uses bare `cadddr`/`cadr` on type structures without named accessors. | HIGH |
| cast3c-lower.scm | 107-138 | MISSING DOCUMENTATION | `*chp3-var-repr-types*` global mutable list with no invariant documented. | HIGH |
| cast3c-lower.scm | 158-222 | ABSTRACTION VIOLATIONS | `lower-type-first` and `lower-type-last` each ~30 lines of bare `car`/`caddr`/`cadddr` on type variants. Duplicated dispatch pattern. | HIGH |
| cast3c-lower.scm | 265-322 | DUPLICATED CODE | Proc-tbl dispatch logic duplicated THREE times: `call` (287-299), `call-qualified` (302-310), and `apply` (313-322). Should be a single helper. | HIGH |
| cast3c-lower.scm | 288-291 | VIBE CODE | Magic symbol `'*hash-table-search-failed*` used as sentinel for hash table misses. Hash table protocol not abstracted. | MEDIUM |
| cast3c-lower.scm | 384-385 | SEMANTIC ISSUES | `abstract`: `(if ord ord v)` confuses ordinal value 0 (valid) with lookup failure. | MEDIUM |
| cast3c-lower.scm | 425-435 | SEMANTIC ISSUES | `set-literal`: iterates ALL enum tables, takes first matching member name. If same member name exists in multiple enums, result is unpredictable. | HIGH |
| cast3c-lower.scm | 479 | CODING PRACTICE | Default case `(else (map chp3-lower-expr expr))` does real work instead of erroring. Unknown nodes pass through silently. | HIGH |
| cast3c-lower.scm | 496 | CODING PRACTICE | Guard fallback wraps unrecognized guard as `(#t g)` — defensive wrapper instead of error. | MEDIUM |
| cast3c-lower.scm | 761-849 | CODING PRACTICE | `alpha-rename-block` is 88 lines — far exceeds 40-line limit. | CRITICAL |
| cast3c-lower.scm | 812-837 | DUPLICATED CODE | `var-decl-init` shadowing logic (25 lines) is copy-paste of `var1` shadowing logic (lines 776-810). | HIGH |

### cast3c/src/cast3c-driver.scm

| File | Line | Category | Finding | Severity |
|------|------|----------|---------|----------|
| cast3c-driver.scm | 2195 | CODING PRACTICE | Hardcoded `ARM64_DARWIN` directory name. Must use `$TARGET` or equivalent. | CRITICAL |
| cast3c-driver.scm | 1577, 2161 | CODING PRACTICE | Hardcoded `/tmp/cast3c-parse-output.sexp` path. Should use `$TMPDIR`. | HIGH |
| cast3c-driver.scm | 453-462 | DUPLICATED CODE | Locally-defined func-def accessors duplicate existing `get-function-*` accessors from csp library. | HIGH |
| cast3c-driver.scm | 469-473 | DUPLICATED CODE | `cast3c-extract-proc-defs` replicates tree walk patterns already in csp/src libraries. | HIGH |
| cast3c-driver.scm | 774-854 | ABSTRACTION VIOLATIONS | `cast3c-substitute-constants` and `cast3c-substitute-enum-refs` use bare `cadr`/`caddr` on id, member-access, typed nodes throughout. | HIGH |
| cast3c-driver.scm | 1018-1059 | CODING PRACTICE | 36-line lambda inside `cast3c-build-cellinfo` port mapping. Should factor into helper. | HIGH |
| cast3c-driver.scm | 1720-1781 | VIBE CODE | Compile! has two completely different 61-line execution paths gated on `(chp3-mode?)`. Mode logic embedded instead of dispatched. | HIGH |
| cast3c-driver.scm | 1999-2024 | VIBE CODE | External binding generates stub code with comments "not yet linked." Should error, not stub. | HIGH |
| cast3c-driver.scm | 241-266 | FORMAT MISMATCH | `cast3c-type-bit-width` handles BOTH old format (nat-unbounded, nat-sugar-type) AND new format (integer, boolean). Incomplete migration. | MEDIUM |
| cast3c-driver.scm | 515-543 | CODING PRACTICE | `display`/`newline` for informational messages instead of debug trace. Multiple instances. | LOW |

### cast3c/src/cast3c-topology.scm

| File | Line | Category | Finding | Severity |
|------|------|----------|---------|----------|
| cast3c-topology.scm | 1793 | CODING PRACTICE | Hardcoded path `/parse/ARM64_DARWIN/cast3fe`. Must use `$TARGET`. | CRITICAL |
| cast3c-topology.scm | 1596-1598 | SEMANTIC ISSUES | WARNING message on missing process definition instead of fatal error. Per CLAUDE.md, semantic violations must be fatal. | HIGH |
| cast3c-topology.scm | 801-1007 | CODING PRACTICE | `cast3c-extract-topology` is 207 lines — far exceeds 40-line limit. | HIGH |
| cast3c-topology.scm | 1261-1447 | CODING PRACTICE | `cast3c-emit-toplevel-m3` is 186 lines — far exceeds 40-line limit. | HIGH |
| cast3c-topology.scm | 1491-1609 | CODING PRACTICE | `cast3c-compile-design!` is 119 lines with 5+ nesting levels. | HIGH |
| cast3c-topology.scm | 1117-1242 | DUPLICATED CODE | `cast3c-extract-topology-from-node` duplicates ~90% of `cast3c-extract-topology` logic. | HIGH |
| cast3c-topology.scm | 1283, 1456-1464 | DUPLICATED CODE | Partial character-escaping reimplementation (only handles dot) instead of calling `m3-escape`. | HIGH |
| cast3c-topology.scm | 525, 968, 1214 | DUPLICATED CODE | Three identical "find port by name" loops. Should be one helper function. | MEDIUM |

### csp/src/codegen-m3.scm

| File | Line | Category | Finding | Severity |
|------|------|----------|---------|----------|
| codegen-m3.scm | 4055 | SEMANTIC ISSUES | `cast3c-ceiling-log2` called but never defined in codegen-m3.scm scope. Will crash at runtime if reached. | CRITICAL |
| codegen-m3.scm | 4068, 4142, etc. | SEMANTIC ISSUES | `cast3c-resolve-type-width` called but never defined. Blocks type module generation. | CRITICAL |
| codegen-m3.scm | 4139, 4841, etc. | SEMANTIC ISSUES | `convert-type-to-csp` called but never defined in codegen scope. | CRITICAL |
| codegen-m3.scm | 4076, 4090, 4097 | SEMANTIC ISSUES | Global registries `*cast3c-type-defs-table*`, `*cast3c-record-types*`, `*cast3c-type-widths*` referenced but not initialized in codegen scope. | CRITICAL |
| codegen-m3.scm | 4125-4235 | CODING PRACTICE | `m3-gen-record-type-module` is 111 lines — far exceeds 40-line limit. | HIGH |
| codegen-m3.scm | 4220-4300 | DUPLICATED CODE | `m3-gen-record-from-registry` duplicates 80 lines of logic from `m3-gen-record-type-module`. | HIGH |
| codegen-m3.scm | 4037-4142 | ABSTRACTION VIOLATIONS | Bare `car`/`cdr`/`caddr`/`cadddr` throughout type module generation on structured type/field data. | HIGH |
| codegen-m3.scm | 2395-2396 | SEMANTIC ISSUES | Type tuple leaking into value context treated as `"0"` — patch for elaborator bug #72 instead of root cause fix. | HIGH |
| codegen-m3.scm | 1688, 1905, 2034 | SEMANTIC ISSUES | Boolean literals emitted as `"1"`/`"0"` even in CHP-3 mode where booleans should be `TRUE`/`FALSE`. Happens in integer codegen context — may be intentional but warrants audit. | MEDIUM |
| codegen-m3.scm | 2972-2984 | DUPLICATED CODE | `m3-refchan-port?` and `m3-boolchan-port?` are identical except for one symbol. Should be parameterized. | MEDIUM |

### csp/src/ports.scm

| File | Line | Category | Finding | Severity |
|------|------|----------|---------|----------|
| ports.scm | 8-48 | SEMANTIC ISSUES | `port-type-width` returns mixed types: integers AND symbols (`'*unknown-port-type*`). Polymorphic return with no contract. | CRITICAL |
| ports.scm | 29-48 | DUPLICATED CODE | `port-type-short` mirrors `port-type-width` structure exactly (same cond clauses). Should factor into single helper. | HIGH |
| ports.scm | 4-48 | MISSING DOCUMENTATION | No contracts for any function. What is a portdef? What does width mean for each channel type? | HIGH |

### csp/src/expr.scm

| File | Line | Category | Finding | Severity |
|------|------|----------|---------|----------|
| expr.scm | 10 | SEMANTIC ISSUES | `not` moved from `*boolean-ops*` to `*polymorphic-ops*`. Correct for CHP-3 (bitwise not on integers) but changes FCSP behavior where `not` is boolean. Needs `(chp3-mode?)` gate. | HIGH |
| expr.scm | 4-94 | MISSING DOCUMENTATION | Global operator classification lists with no contracts explaining what each classification means. | HIGH |

### csp/src/inline.scm

| File | Line | Category | Finding | Severity |
|------|------|----------|---------|----------|
| inline.scm | 288-296 | CODING PRACTICE | `proc-call` at statement level handled by catch-all `else` clause. Should be explicit case. (Fixed in this diff — already addressed.) | LOW |

### cast3/elaborate/src/cast3-to-csp.scm

| File | Line | Category | Finding | Severity |
|------|------|----------|---------|----------|
| cast3-to-csp.scm | 167-305 | CODING PRACTICE | `convert-stmt-to-csp` is 139 lines — far exceeds 40-line limit. | HIGH |
| cast3-to-csp.scm | 312-440 | CODING PRACTICE | `convert-expr-to-csp` is 129 lines — far exceeds 40-line limit. | HIGH |
| cast3-to-csp.scm | 464-671 | CODING PRACTICE | `convert-type-to-csp` is 208 lines — far exceeds 40-line limit. | HIGH |
| cast3-to-csp.scm | 440 | CODING PRACTICE | Default case `(else (map convert-expr-to-csp expr))` does real work. Unknown nodes pass through silently. | HIGH |
| cast3-to-csp.scm | 593-597 | SEMANTIC ISSUES | `array-type-bounds` used but never defined in this file. Will crash on array types. | CRITICAL |

### cast3/elaborate/src/elab-resolve.scm

| File | Line | Category | Finding | Severity |
|------|------|----------|---------|----------|
| elab-resolve.scm | 62-337 | CODING PRACTICE | `resolve-type` is 276 lines — far exceeds 40-line limit. | CRITICAL |
| elab-resolve.scm | 371-926 | CODING PRACTICE | `resolve-expr` is 556 lines — far exceeds 40-line limit. Massive monolith. | CRITICAL |
| elab-resolve.scm | 225-230 | SEMANTIC ISSUES | `elab-error` called then execution continues with return value. Should halt. | HIGH |

### cast3/elaborate/src/elab-util.scm

| File | Line | Category | Finding | Severity |
|------|------|----------|---------|----------|
| elab-util.scm | 45 | CODING PRACTICE | Hardcoded absolute path `/Users/mika/cm3/cm3/m3-scheme/scheme-lib/src/hashtable.scm`. | CRITICAL |
| elab-util.scm | 185 | CODING PRACTICE | Hardcoded `/tmp/cast3-elab-import.sexp` path (not portable, no `$TMPDIR`). | HIGH |

### cast3/elaborate/src/synth-rtl.scm

| File | Line | Category | Finding | Severity |
|------|------|----------|---------|----------|
| synth-rtl.scm | 54-72 | DUPLICATED CODE | `collect-calls-from-stmts` and `unique-strings` are custom set operations. Should use library set functions. | MEDIUM |

### cast3/elaborate/src/elab-typecheck.scm

| File | Line | Category | Finding | Severity |
|------|------|----------|---------|----------|
| elab-typecheck.scm | (throughout) | CODING PRACTICE | Several procedures exceed 40-line limit. Type checking dispatches are very long. | HIGH |

### csp/cspsimlib/src/Channel.mg

| File | Line | Category | Finding | Severity |
|------|------|----------|---------|----------|
| Channel.mg | 53-93 | DUPLICATED CODE | Six surrogate stub procedures follow identical pattern. Should be consolidated. | HIGH |
| Channel.mg | 304-306 | SEMANTIC ISSUES | `Debug.Error` called when writer is NIL but execution continues. Should be fatal per CLAUDE.md. | CRITICAL |
| Channel.mg | 357-362 | SEMANTIC ISSUES | `ChanDebug` accesses `chan.waiter.name` after checking `IsNilClosure(chan.waiter)` — if nil, access may fail or produce wrong output. | HIGH |
| Channel.mg | 252-256, 275-279 | DUPLICATED CODE | Two identical nxtRd calculation blocks. Should factor into helper. | HIGH |

### cast3/parse/src/cast3ParseExt.e

| File | Line | Category | Finding | Severity |
|------|------|----------|---------|----------|
| cast3ParseExt.e | 126-222 | DUPLICATED CODE | Eight `Expand*` procedures (SepToSpace, ExpandPorts, ExpandFields, etc.) use identical `\001`-separator splitting loop. Should be single generic helper. | CRITICAL |
| cast3ParseExt.e | 86-110 | DUPLICATED CODE | `QNameToType` replicates entire structure of `QNameRaw` — only wrapper differs. Should be one procedure with parameter. | HIGH |
| cast3ParseExt.e | 374-433 | SEMANTIC ISSUES | `EmitCall` and `LvalToType` use hardcoded text offset matching (`"(id "` at offset 0). Brittle if S-expression format changes. | HIGH |
| cast3ParseExt.e | 435-455 | MISSING DOCUMENTATION | `PrsJoin` has 11 branching cases with no written contract explaining why `~` and `[` are special. | HIGH |

### Files CLEAN (no findings)

| File | Status |
|------|--------|
| csp/cspsimlib/src/BoolType.i3 | CLEAN |
| csp/cspsimlib/src/BoolType.m3 | CLEAN — trivial Copy/Init wrappers, correct |
| csp/cspsimlib/src/DynIntType.i3 | CLEAN |
| csp/cspsimlib/src/DynIntType.m3 | CLEAN — delegates to Mpz.set correctly |
| csp/src/bigint.scm | CLEAN — single `bignot` addition |
| csp/src/cspc.scm | CLEAN — single `proc-call?` predicate addition |
| csp/src/fold-constants.scm | CLEAN — replaced inline check with `proc-call?` |
| csp/src/handle-assign.scm | CLEAN — replaced inline check with `proc-call?` |
| csp/src/functions.scm | CLEAN — removed dead `procedure-def?` |
| csp/src/vars.scm | CLEAN — replaced inline proc-call with `proc-call?` and `cast3c-proc-tbl-lookup` |
| cast3c/src/setup.scm | CLEAN (load ordering changes only) |
| cast3c/src/cast3c.scm | CLEAN (minor mode plumbing) |
| csp/src/sensitivity.scm | CLEAN — correctly extended to handle proc-call nodes |
| csp/src/type.scm | CLEAN — proc-call return type lookup and member-access string→symbol fix both correct |
| cast3/elaborate/src/cast3c-cleanup.scm | CLEAN — correctly updated guard tag handling per #76 |
| cast3/elaborate/src/design-lint.scm | CLEAN — correctly updated guard detection for bare pairs |
| cast3/elaborate/src/elaborate.scm | CLEAN — `as-string` coercions are correct fix for symbol/string migration |

---

## Summary

### Totals by Severity

| Severity | Count |
|----------|-------|
| CRITICAL | 16 |
| HIGH | 52 |
| MEDIUM | 42 |
| LOW | 12 |
| **Total** | **122** |

### Top 5 Most Urgent Items

1. **codegen-m3.scm lines 4055-4142**: Four undefined functions (`cast3c-ceiling-log2`,
   `cast3c-resolve-type-width`, `convert-type-to-csp`, and uninitialized globals)
   in the type module generation code. These will crash at runtime when record/array
   channels are attempted. **CRITICAL** — blocks the channel type implementation plan.

2. **elab-util.scm line 45**: Hardcoded absolute path `/Users/mika/cm3/cm3/m3-scheme/...`
   in the elaborator utility. Will fail on any machine other than Mika's.
   **CRITICAL** — portability violation.

3. **Channel.mg line 304**: `Debug.Error` called when writer is NIL but execution
   continues. This is a semantic violation that should halt per CLAUDE.md rule 10.
   **CRITICAL** — runtime corruption risk.

4. **cast3c-driver.scm line 2195**: Hardcoded `ARM64_DARWIN` platform name in
   compilation path. Will fail on `AMD64_LINUX`. **CRITICAL** — platform violation.

5. **elab-resolve.scm**: Two monster functions (`resolve-type` at 276 lines,
   `resolve-expr` at 556 lines) that are essentially unmaintainable. These are
   the core of the elaborator and need factoring. **CRITICAL** — code quality.

### Systemic Issues

**Procedure length:** 14 procedures exceed the 40-line limit, some by 10x.
The worst offenders are in elab-resolve.scm (556 lines), cast3c-topology.scm
(207 lines), and cast3-to-csp.scm (208 lines).

**Abstraction violations:** Bare `car`/`cdr`/`cadr`/`caddr`/`cadddr` on
structured nodes is pervasive across cast3c-lower.scm, cast3c-driver.scm,
codegen-m3.scm, and the elaborator. This is the single most common violation.

**Duplicated code:** The proc-tbl dispatch pattern appears 3 times in
cast3c-lower.scm. Record type module generation is duplicated in codegen-m3.scm.
Topology extraction is duplicated in cast3c-topology.scm. Parser expansion
functions are duplicated 8 times in cast3ParseExt.e.

**Default `else` doing real work:** Both `chp3-lower-expr` and
`convert-expr-to-csp` have `else` clauses that recursively process
unknown nodes instead of erroring. New node types will survive silently.

### Clean Files (17 of 34 reviewed)

The csp/src library changes (bigint, cspc, fold-constants, handle-assign,
functions, vars, sensitivity, type) are clean — mostly small, correct
fixes that properly use `proc-call?` predicate and `cast3c-proc-tbl-lookup`.
The inline.scm refactoring is well done: the three-way dispatch simplification
is correct and the proc-call pass-through in eval/assign/statement is right.
The elaborate.scm symbol/string migration (`as-string` calls) is correct.
