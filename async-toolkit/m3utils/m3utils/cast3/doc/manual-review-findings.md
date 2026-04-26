# CAST-3/CHP-3 Reference Manual — Critical Review Findings

**Document reviewed:** `cast3/doc/cast3-manual.tex` (4,073 lines, 21 chapters)
**Date:** April 26, 2026
**Cross-referenced against:** grammar (`cast3-grammar.md`), S-expression schema
(`contracts/sexp-schema.md`), parser source (`cast3/parse/src/`), elaborator
(`cast3/elaborate/src/`), interpreter/compiler delta inventory, Lean extraction
audit, test files (`cast3/tests/`), FCSP manual (`csp/doc/csp/csp.tex`).

---

## Summary

| Severity | Count | Description |
|----------|-------|-------------|
| Critical | 6 | Contradictions, missing semantics, grammar/prose mismatch |
| Important | 18 | Gaps, unclear semantics, missing error conditions |
| Minor | 14 | Clarity, naming, missing examples |
| **Total** | **38** | |

---

## Chapter 1: Introduction (lines 87–314)

### F1. `module extends`/`replace` contradiction
- **Section:** 1.3, line 283
- **Category:** Contradiction
- **Severity:** Critical
- **Description:** Manual states "No module `extends`/`replace`" but the grammar
  (`cast3-grammar.md` §5, lines 92–102) fully specifies `module_extends` and
  `replace_stmt`. The parser implements both. The S-expression schema has
  `module-extends` and `replace` node types. Even test file
  `tests/multi_replace.cast3` exists (though its comment wrongly says "extends
  keyword not in grammar"). Either remove the feature from the parser/grammar or
  document it in the manual.

### F2. `branded` type status unclear
- **Section:** 1.3, line 162
- **Category:** Contradiction
- **Severity:** Important
- **Description:** Manual says "Branding removed." Grammar §10 line 199 has
  `| BRANDED type_expr`. Schema has two entries marked `REMOVED`. The keyword
  `branded` is NOT in the reserved word list. Status is ambiguous: partially
  removed, partially present. Should be fully stripped or fully documented.

### F3. Division-by-zero semantics contradictory
- **Section:** 1.3, lines 196–200
- **Category:** Contradiction
- **Severity:** Critical
- **Description:** Line 197 says `/` `%` (truncated): "Division by zero
  returns 0" (per FCSP). Line 200 says `div` `mod` (floored): "Division by
  zero is a checked runtime error." This is internally consistent (two different
  operators, two different behaviors). However, Chapter 13 (line 2547) says
  "Division by zero is a checked runtime error" without qualifying which
  operator. A reader of Chapter 13 alone would think ALL division-by-zero is
  an error, contradicting the FCSP-inherited `/` behavior.

---

## Chapter 2: Lexical Structure (lines 316–541)

### F4. Based literal format undocumented
- **Section:** 2.3, line 461
- **Category:** Gap
- **Severity:** Minor
- **Description:** Syntax `16_FF`, `2_1010`, `8_177` is shown but never formally
  defined. Is `16_F` valid or must it be `16_0F`? Are leading zeros significant?
  Manual shows examples but gives no production rule.

### F5. String escape sequences lack examples
- **Section:** 2.3, lines 487–492
- **Category:** Minor
- **Severity:** Minor
- **Description:** Lists escape sequences (`\n`, `\xHH`, `\OOO`, etc.) but
  provides no usage examples in string literals.

---

## Chapter 3: Types (lines 544–1019)

### F6. `bits[W]`/`nat[W]` subtype relationship inconsistent
- **Section:** 3.2, lines 603–606 vs. 4.1
- **Category:** Inconsistency
- **Severity:** Critical
- **Description:** §3.2 says `bits[W]` and `nat[W]` are "mutual subtypes" (both
  directions assignable). §4 (Subtypes) says `bits[W] <: nat[0..2^W-1]`
  (one direction only). §3.2 also states "overflow semantics depend on the
  target variable's type, not the source." These are subtly different claims.
  The manual needs to clarify: is `nat[8] := bits_var` always legal? Does it
  range-check or truncate? The current prose allows both readings.

### F7. Open array bounds mechanism unexplained
- **Section:** 3.6, lines 906–910
- **Category:** Gap
- **Severity:** Important
- **Description:** Shows syntax `array of T` and says "bounds determined at
  runtime" but never explains HOW the bounds are determined. Via generic
  parameter? Via initialization? Via `first`/`last`? No examples.

### F8. Default initializer for subranges with non-zero lo
- **Section:** 3.2, lines 705–721
- **Category:** Unclear semantics
- **Severity:** Important
- **Description:** Default table says `nat` defaults to 0. But what about
  `nat[5..20]`? Zero is not in the range. Manual says "for ranges not
  including 0, an explicit initializer is required" — but doesn't say whether
  this is checked at elaboration or runtime, or what error results.

### F9. Set type element restriction unstated
- **Section:** 3.7, line 861
- **Category:** Gap
- **Severity:** Minor
- **Description:** Sets are described as "a subset of an enumeration" but the
  manual never clarifies whether set elements can be computed at runtime or
  must be enumeration constants. Grammar shows `set of type_expr` which is
  more general than the prose implies.

### F10. Fixed-width type rationale missing
- **Section:** 3.2, lines 683–703
- **Category:** Gap
- **Severity:** Minor
- **Description:** States "the synthesizer enforces the restriction, not the
  elaborator" for fixed-width types on ports, but never explains WHY synthesis
  requires fixed-width or what error you get.

---

## Chapter 4: Subtypes (lines 1023–1080)

### F11. Port compatibility "exactly the same" undefined
- **Section:** 4.2, lines 1057–1060
- **Category:** Unclear semantics
- **Severity:** Important
- **Description:** Says ports must match "exactly" with "compatible types" but
  never defines "compatible." Does it mean identical? Subtype-assignable?
  Needs cross-reference to §3 assignability rules.

---

## Chapter 5: Interfaces (lines 1083–1171)

### F12. Opaque type bound restriction unjustified
- **Section:** 5.3, lines 1158–1159
- **Category:** Gap
- **Severity:** Important
- **Description:** States "The only legal opaque type bound is `process(...)`.
  Non-process opaque types are not supported." No rationale. What error
  results from `type T <: nat[8]`?

### F13. Partial revelation port mapping syntax ambiguous
- **Section:** 5.3, line 1250
- **Category:** Unclear semantics
- **Severity:** Important
- **Description:** Shows `reveal T <: X.T (R => ReadPort)` for port mapping.
  Missing: syntax for multiple port mappings. Can you write
  `(R => ReadPort, W => WritePort)`?

### F14. Interface variables scope unclear
- **Section:** 5.2, lines 1121–1123
- **Category:** Unclear semantics
- **Severity:** Minor
- **Description:** Says interface variables are "accessible to importers;
  initialized in the module's begin...end body." Missing: are they read-only
  for importers? What if multiple modules export the same interface?

---

## Chapter 6: Modules (lines 1179–1371)

### F15. Module "reachable" undefined
- **Section:** 6.5, lines 1335–1340
- **Category:** Gap
- **Severity:** Minor
- **Description:** Completeness check says "every interface reachable from root
  has a backing module." Term "reachable" is not defined.

---

## Chapter 7: Generics and Parameters (lines 1374–1544)

### F16. Derived interface extension vs. override rules missing
- **Section:** 7.3, lines 1442–1454
- **Category:** Gap
- **Severity:** Important
- **Description:** Derived interfaces can add declarations between `;` and
  `end`. Missing: can they override parent declarations? Or only extend?

### F17. Semantic substitution not explained
- **Section:** 7.6, lines 1548–1551
- **Category:** Unclear semantics
- **Severity:** Important
- **Description:** States CHP-3 uses "semantic substitution" (not textual like
  M3) but gives no examples showing the difference or consequences.

---

## Chapter 8: Imports (lines 1555–1611)

### F18. Search path and package concepts undefined
- **Section:** 8.4, lines 1597–1600
- **Category:** Gap
- **Severity:** Important
- **Description:** Says `import X` looks for `X.cast3` on search path but
  never defines what a "package" is or how the search path is configured.

### F19. Circular import granularity unspecified
- **Section:** 8.4, line 1603
- **Category:** Missing error condition
- **Severity:** Minor
- **Description:** Says "Circular imports are rejected" but doesn't specify
  whether the check is at file level, interface level, or type level. Can
  two interfaces import each other if they use only opaque types?

---

## Chapter 9: Procedures and Tasks (lines 1615–1814)

### F20. Procedure purity not formally defined
- **Section:** 9.1, line 1716
- **Category:** Unclear semantics
- **Severity:** Important
- **Description:** Procedures are described as "pure computation" (line 149)
  and usable in const expressions (line 1716). But "pure" is never formally
  defined. Can a procedure read global variables? Call other procedures with
  side effects?

### F21. Task mutual recursion detection informally specified
- **Section:** 9.4, lines 1776–1781
- **Category:** Missing error condition
- **Severity:** Minor
- **Description:** Says tasks cannot recurse "either directly or mutually" but
  the boundary is informal. What if task A calls procedure P which calls task B
  which calls A? Is that detected?

---

## Chapter 10: Process Bodies (lines 1817–2026)

### F22. PRS syntax completely missing
- **Section:** 10.5, lines 1992–2004
- **Category:** Gap
- **Severity:** Critical
- **Description:** PRS (production-rule sets) are a major language feature.
  Manual says "PRS blocks are consumed as opaque brace-matched text. A
  separate PRS parser handles the body." But the manual provides NO syntax
  definition, NO semantics, NO examples beyond a one-line fragment. A reader
  cannot write a PRS block from this manual alone.

### F23. Shared variable proof obligation undefined
- **Section:** 10.3, lines 1957–1975
- **Category:** Unclear semantics
- **Severity:** Critical
- **Description:** States "Proving that shared variables are used correctly
  (no races, stability when needed) is the designer's responsibility" and
  that multiple writers create a "proof obligation." But the proof obligation
  is never defined: is it mutual exclusion? Disjoint access? Stability?
  No reference to CDB-3 or Lean formalization.

### F24. Environment block rationale missing
- **Section:** 10.6, lines 2020–2023
- **Category:** Gap
- **Severity:** Minor
- **Description:** States `env` blocks flip port directions but gives no
  rationale or usage example.

---

## Chapter 11: Statements (lines 2029–2480)

### F25. Repetition with guards: grammar/prose mismatch
- **Section:** 11.10, lines 2254–2274 vs. Grammar line 3588
- **Category:** Contradiction
- **Severity:** Critical
- **Description:** Prose shows `*[ a > b -> S : b > a -> T ]` — repetition
  with guards at the `*[` level. Grammar says `<repetition> ::= '*' '['
  <chp_body> ']'` — no guard syntax on `*[`. The prose implies guards
  directly on repetition; the grammar requires `*[ [ g -> S ] ]` (selection
  inside repetition). These have DIFFERENT semantics: `*[ g -> S ]` exits
  when g is false; `*[ [ g -> S ] ]` blocks when g is false. CLAUDE.md
  documents this distinction but the manual does not warn readers.

### F26. Simple if `#[...]` not in grammar
- **Section:** 11.10, lines 2231–2252
- **Category:** Gap
- **Severity:** Important
- **Description:** Manual defines `#[ G -> S [] ... ]` as "simple if" (no
  blocking when no guard is true). Grammar has no production rule for `#[`.
  Either the grammar is incomplete or this is syntactic sugar that should be
  explained.

### F27. Conditional expression `(? ... )` not in grammar
- **Section:** 12.6, lines 2572–2593
- **Category:** Gap
- **Severity:** Important
- **Description:** Manual defines `(? cond -> e1 : e2 )` as conditional
  expression. Grammar has no production rule for `(?`. Must be added.

### F28. Pragma semantics incomplete
- **Section:** 11.15, lines 2438–2481
- **Category:** Gap
- **Severity:** Minor
- **Description:** Lists 4 pragmas (schedule_together, insert_skid, max_cycles,
  serialize) but gives no formal specification. References "marked graph" and
  "directed circuit" without defining these terms.

### F29. Reduce expression form choice unclear
- **Section:** 11.14, lines 2390–2420
- **Category:** Unclear semantics
- **Severity:** Minor
- **Description:** Shows `(+ i : N : expr)` and `(; i : N : body)` but doesn't
  clearly explain when to use each form.

---

## Chapter 12/13: Expressions and Channel Operations (lines 2485–3084)

### F30. Receive expression hoisting semantics unspecified
- **Section:** 14.5, lines 3046–3052
- **Category:** Unclear semantics
- **Severity:** Important
- **Description:** States the compiler "hoists the receive to a statement before
  the surrounding expression is evaluated." For `R!(A? + B?)`, are both
  receives hoisted? In what order? Does A? block the entire expression or just
  its own hoisted statement? Evaluation model is critical for CHP semantics.

### F31. Peek expression stability guarantee missing
- **Section:** 14.6, lines 3070–3080
- **Category:** Gap
- **Severity:** Important
- **Description:** `L#?` returns value "without consuming the channel token."
  Missing: is the value guaranteed stable between peek and subsequent receive?
  What if another process sends between peek and receive?

### F32. Nondeterministic value `_` type inference missing
- **Section:** 12.8, lines 2639–2648
- **Category:** Gap
- **Severity:** Minor
- **Description:** `R!_` sends an arbitrary value, but the type of `_` is never
  defined. If used in `R!(1 + _)`, what is the type?

---

## Chapter 15: Subcells (lines 3087–3145)

### F33. Elaboration-time conditional missing else semantics
- **Section:** 15.3, lines 3140–3144
- **Category:** Gap
- **Severity:** Important
- **Description:** Shows `[ N = 1 -> var buf := new(...) ]` but doesn't specify
  what happens when `N != 1`. Does the process disappear? Is there an implicit
  `else -> skip`?

---

## Chapter 16: Ghost State and Contracts (lines 3148–3237)

### F34. Contract semantics completely undefined
- **Section:** 16.3, lines 3214–3231
- **Category:** Gap
- **Severity:** Critical
- **Description:** Lists three contract forms (assume, guarantee, invariant) and
  says they are "tracked in CDB-3 and formalized in Lean." But the manual
  provides NO formal semantics: when are contracts checked? What does assume
  mean operationally? Does invariant hold at every program point or between
  iterations? What is the relationship between contracts and ghost variables?
  A reader cannot use contracts from this manual alone.

### F35. Ghost type operations have no signatures
- **Section:** 16.2, lines 3188–3203
- **Category:** Gap
- **Severity:** Important
- **Description:** Lists operations (append, len, concat, set_insert,
  set_remove, member, card, map_put, map_get, map_has, etc.) without
  signatures, return types, or error conditions. Also: naming is inconsistent
  (`len` vs `card`, `concat` vs no `set_concat`).

### F36. Option type operations missing from grammar
- **Section:** 16.2, lines 3201–3203
- **Category:** Gap
- **Severity:** Important
- **Description:** Manual lists `some(x)`, `none`, `unwrap(o)`, `is_some(o)`,
  `is_none(o)`. Grammar has only `none` and `some(expr)`. The remaining three
  operations have no grammar rule.

---

## Chapter 19: Grammar (lines 3348–3761)

### F37. Receive/peek syntax: grammar vs manual mismatch
- **Section:** Grammar §14 vs. Manual §14.5
- **Category:** Inconsistency
- **Severity:** Important
- **Description:** Grammar shows functional form `RECV(lvalue)`, `PEEK(lvalue)`.
  Manual (and FCSP heritage) specifies postfix `L?` and `L#?`. These are
  different syntaxes. The parser likely accepts both, but the grammar should
  document what the manual says.

---

## Cross-Cutting Issues

### F38. Undocumented features in parser: process type methods
- **Category:** Implemented but not documented
- **Severity:** Important
- **Description:** The parser implements `proc_method`, `task_method`,
  `method_override`, `reveal_proc_method`, `reveal_task_method`. The
  S-expression schema defines corresponding node types. The grammar and
  manual have NO mention of methods. No test files exercise them. This is
  an entire subsystem that is either planned-but-undocumented or
  abandoned-but-not-removed.

### Reserved words with no use
- `by`, `in`, `override`, `shared` are reserved but have no grammar rule
  or manual section.

### Error conditions not systematized
- The manual mentions "elaboration error" and "checked runtime error" in
  scattered locations. No comprehensive table or section lists all error
  conditions.

---

## Findings by Severity

### Critical (6)
- F1: `extends`/`replace` contradiction (manual says removed; grammar/parser have it)
- F3: Division-by-zero semantics contradictory across chapters
- F6: `bits[W]`/`nat[W]` subtype relationship inconsistent between chapters
- F22: PRS syntax completely missing
- F23: Shared variable proof obligation undefined
- F25: Repetition with guards: grammar/prose mismatch (different semantics)

### Important (18)
- F7, F8, F11, F12, F13, F16, F17, F18, F20, F26, F27, F30, F31, F33,
  F34, F35, F36, F37, F38

### Minor (14)
- F2, F4, F5, F9, F10, F14, F15, F19, F21, F24, F28, F29, F32, plus
  reserved words and error conditions
