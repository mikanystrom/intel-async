# Design Study — Recv Expression Syntax

**Date:** April 16, 2026
**Author:** Agent B
**Task:** T6 — analyze options for recv-expression and peek syntax

## Background

FCSP uses postfix `?` for receive-as-expression and prefix-`#` postfix-`?`
for peek:

```
csp/cspparse/src/csp.y, lines 257-259:
  recv_expr     lvalue '?'         // L?    receives from L
  peek_expr     '#' lvalue '?'     // #L?   peeks at L
  probe_expr    '#' lvalue         // #L    boolean probe
```

CHP-3 uses function-call form:

```
cast3/parse/src/cast3.y, lines 472-473:
  recv_expr     T_RECV  '(' lvalue ')'   // recv(L)
  peek_expr     T_PEEK  '(' lvalue ')'   // peek(L)
```

The probe `#L` is the same in both languages.

**Why CHP-3 deviates:** CHP-3 added a ternary conditional expression
(documented in `cast3-manual.tex` line 185: "Add ternary `? :`"):

```
cast3/parse/src/cast3.y, line 387:
  ternary  lor_expr '?' expr ':' ternary_expr   // c ? t : e
```

This collides with FCSP's postfix `?`.  After parsing `lvalue`,
the LALR(1) parser sees `?` and cannot decide between:

- shift to ternary middle: `lvalue ? expr : expr`
- reduce to recv_expr: `lvalue ?`

with only one token of lookahead.

The ternary is heavily used in real CHP-3 designs: 29 occurrences
across 6 floating-point pipeline files (`cast3/designs/fp/...`),
mostly for compact NaN/inf/zero classification:

```
var a_is_nan : bits[1] = (ua.exp = EXP_MAX) & (ua.mant # 0) ? 1 : 0;
```

The receive-expression `recv(L)` is used in 3 test files
(`recv-expr.cast3`, `peek-expr.cast3`, `fcsp-blocking.cast3`) and
not in any production design.

---

## Option 1 — Keep `recv(L)` / `peek(L)` (status quo)

### Pros
- Already implemented, tested, documented in test comments.
- Unambiguous to humans: function-call syntax is visually distinct from
  probe `#L` and ternary `c ? t : e`.
- Two new keywords (`recv`, `peek`) cost almost nothing — they would
  shadow user-defined identifiers of the same name, but no design
  uses `recv`/`peek` as identifiers.
- Consistent with CHP-3's other M3-style deviations (`:=` for assign,
  `=` for equality, `#` for not-equal, `begin..end`, `record..end`).
- No regression risk for existing CHP-3 designs.

### Cons
- Diverges from FCSP without being listed in the manual's
  "intentional deltas" section (lines 118–212).  Currently undocumented
  as a deviation.
- Cannot textually port FCSP code that uses `L?` in expression context.
- Visually heavier: `recv(L)` is 7 chars vs FCSP's 2 chars `L?`.

### Parsing complexity
Trivial — already done.  No grammar conflict.  `T_RECV` and `T_PEEK`
are reserved words in the lexer.

### FCSP compatibility
Partial.  Statement-form receive `L?x` is identical.  Expression-form
`L?` and peek `#L?` require textual rewrite.

### Coding implications
None for new code.  Porting FCSP requires textual substitution of
`L?` (in expression position) → `recv(L)` and `#L?` → `peek(L)`.
Probably scriptable with a simple regex over migration sets.

---

## Option 2 — Remove ternary, use FCSP postfix `L?` / `#L?`

### Pros
- Exact FCSP syntax — perfect porting.
- Removes the LALR conflict entirely.
- Smaller grammar.

### Cons
- **Breaks 29 ternary uses across 6 FP design files** (`fp_unpack.cast3`,
  `fp_mul_unpack.cast3`, `fp_fma_unpack.cast3`, `fp_mul.cast3`,
  `fp_add.cast3`, `fp_add_generic.cast3`).
- Ternary is documented as an intentional CHP-3 addition (manual line
  185).  Removing it contradicts the spec and reverts a documented
  decision.
- Each ternary use must be rewritten.  Ternary appears in **expression
  position** (e.g., `var x : bits[1] = COND ? 1 : 0;`).  CHP-3's
  selection `[ ... ]` is a **statement**, so the rewrite requires
  splitting one declaration into a declaration + selection statement:

  ```
  // Before:
  var a_is_nan : bits[1] = (ua.exp = EXP_MAX) & (ua.mant # 0) ? 1 : 0;

  // After (no ternary):
  var a_is_nan : bits[1];
  [ (ua.exp = EXP_MAX) & (ua.mant # 0) -> a_is_nan := 1
  [] else -> a_is_nan := 0 ];
  ```

  This roughly triples the line count for affected variable
  declarations.

### Parsing complexity
Trivial — exactly the FCSP grammar, drop one production.

### FCSP compatibility
100% for receive/peek.

### Coding implications
Significant churn.  All FP unpack/classify code becomes more verbose.
Some constants in module headers cannot be initialized inline (would
need procedure-form initializers).

---

## Option 3 — Resolve the LALR conflict; keep both syntaxes

Three sub-options, all of which preserve the ternary AND restore
postfix recv.

### 3a — Distinct token for postfix recv: `?>` and `#?>`

Use `?>` as the recv-expression postfix:

```
recv_expr    lvalue T_RECV_POSTFIX     // L?>
peek_expr    '#' lvalue T_RECV_POSTFIX // #L?>
```

**Pros:** No grammar conflict.  Lexer change is one regex.  Visual
similarity to FCSP's `?` (close enough).  Works in LALR(1).
Statement-form receive `L?x` is unaffected.

**Cons:** Not strictly FCSP — `?>` is a CHP-3-specific token.  Adds
a new lexer state to disambiguate `?>` from `?` followed by `>`.

**Parsing complexity:** Low.  Lexer adds `?>` as a single token; one
new grammar production.

**FCSP compat:** Cosmetic — `L?>` reads almost like `L?`.  Migration
is one-character textual edit.

### 3b — Distinct token for ternary: `??` instead of `?`

Use `??` for ternary middle: `c ?? t : e`.

**Pros:** Frees plain `?` for postfix recv.  Recv syntax becomes
exact FCSP.

**Cons:** Ternary `c ?? t : e` is non-standard and ugly.  29 ternary
uses must be rewritten.  Confuses anyone familiar with C/Java/M3
ternary `?:` form.

**Parsing complexity:** Same as 3a — one lexer token, no grammar
conflict.

**FCSP compat:** Full for receive.

### 3c — Replace ternary with `if c then t else e` expression form

Use M3-style conditional expression: `if c then t else e`.

**Pros:**
- Frees `?` for postfix recv (full FCSP compat).
- M3 stylistically consistent (CHP-3 already uses M3 idioms).
- More readable than `?:` for non-trivial branches.
- No new lexer state needed.

**Cons:**
- 29 ternary uses must be rewritten.
- `if` is already a keyword in CHP-3 (used for selection — but
  selection lives in CHP statement context only, so expression-form
  `if` is unambiguous in expression context).
- Slightly verbose: `if (a) then 1 else 0` vs `(a) ? 1 : 0`.

**Parsing complexity:** Medium.  Adding `if`-expression to
`primary_expr` is straightforward but requires careful precedence
handling (must not conflict with statement-form `if` when
expression appears in a CHP statement).  Likely needs a different
keyword (e.g., `cond`) or wrapping parens.

**FCSP compat:** Full for receive.

### 3d — Lexer / parser context hack

Track parser state.  If the previous token was an lvalue and the
context is end-of-statement (next significant token is `;`, `,`,
`)`, `]`, `}`), tokenize `?` as `T_RECV_POSTFIX`; otherwise as
ternary `?`.

**Pros:** Both syntaxes preserved literally.  No source changes.

**Cons:** Lookahead is fragile.  Edge cases (e.g., `(L?)` in arg
list) require care.  Lexer becomes context-aware, which complicates
debugging and error reporting.  Generally a sign of language design
trouble.

**Parsing complexity:** High.  Real risk of subtle bugs.

**FCSP compat:** Full.

---

## Option 4 — Replace ternary with selection statement (no expr form)

Drop ternary entirely.  Use selection `#[ c -> ... [] else -> ... ]`
or `[ c -> ... [] else -> ... ]` as a statement only.

### Pros
- Selection is the idiomatic CHP construct.  Already exists.
- Postfix `?` recv is restored to exact FCSP syntax.

### Cons
- Same as Option 2: breaks 29 ternary uses, requires verbose rewrites
  with intermediate variables.
- Selection cannot appear in expression position — variable
  initializers, function arguments, return statements all need
  refactoring.
- Removes a documented language feature.

### Parsing complexity
Trivial — drop the ternary production.

### FCSP compatibility
Same as Option 2.

### Coding implications
Same as Option 2 — the rewrite cost is identical.

---

## Comparison Matrix

| Option | FCSP compat | Code churn | Parser risk | Loses feature | Doc cost |
|---|---|---|---|---|---|
| 1. `recv(L)` (status quo) | Partial | None | None | None | Add to "intentional deltas" |
| 2. Postfix `?`, drop ternary | Full | High (29 uses) | None | Ternary | Update spec |
| 3a. `?>` postfix | ~Full | Low (3 tests) | Low | None | Add `?>` token |
| 3b. `??` ternary | Full for recv | High (29 uses) | None | Plain ternary | Document `??` |
| 3c. `if c then t else e` | Full for recv | High (29 uses) | Medium | Plain ternary | Doc new form |
| 3d. Context-sensitive `?` | Full | None | High | None | Doc context rule |
| 4. Selection only | Full | High (29 uses) | None | Ternary | Update spec |

---

## Recommendation

**Adopt Option 1 (`recv(L)` / `peek(L)`) and elevate it to an
"intentional CHP-3 delta from FCSP" in the manual.**

### Rationale

1. **Zero migration cost.**  All current CHP-3 designs (including
   29 ternary uses in the FP pipeline) work as-is.

2. **The ternary is not negotiable.**  It is documented as an
   intentional CHP-3 addition (manual line 185), heavily used in
   real designs, and removing it would degrade the FP code's
   readability significantly.  The other options that preserve
   ternary all add their own quirks.

3. **The receive-expression deviation is small.**  CHP-3 already
   has many intentional deltas from FCSP: `:=` for assignment, `=`
   for equality, `#` for not-equal, M3-style records, M3-style
   procedures with `begin..end`, etc.  Adding `recv(L)` / `peek(L)`
   to this list is consistent with the existing pattern of
   M3-style additions.

4. **Function-call form is more readable** to programmers from C,
   Python, M3, and other mainstream languages.  Postfix `?` is a
   FCSP-specific idiom that requires explanation.

5. **Migration from FCSP is rare** compared to writing new CHP-3
   code.  A migration script is trivial (regex `(\w+)\?` →
   `recv(\1)` plus context check).

6. **Other options have hidden costs:**
   - 3a (`?>`): adds a non-standard token that doesn't appear in
     either FCSP or M3.  Looks like a typo.
   - 3b (`??`): ugly ternary, breaks reader expectations.
   - 3c (`if-then-else` expr): conflicts with statement-form `if`
     unless we use a different keyword; verbose.
   - 3d (context-sensitive `?`): fragile lexer hack; debugging
     nightmare.
   - 2 and 4: lose ternary, requires rewriting 29 production uses.

### What to do (in a separate task — not this one)

1. Add to `cast3-manual.tex`'s "intentional deltas from FCSP" list:

   > **Receive-expression and peek use function-call syntax.**
   > FCSP's postfix `L?` and prefix-`#` postfix-`?` `#L?` collide
   > with CHP-3's ternary conditional `c ? t : e` (a documented
   > CHP-3 addition, manual §1.x).  CHP-3 spells receive-as-
   > expression `recv(L)` and peek `peek(L)`.  The statement-form
   > receive `L?x` is unchanged.

2. Document the migration recipe in a comment at the top of
   `recv-expr.cast3` and `peek-expr.cast3` (already done in
   recv-expr.cast3 line 2; peek-expr.cast3 lines 1–7).

### Future re-evaluation

If the project later prioritizes machine-translation of large
existing FCSP corpora into CHP-3, revisit Option 3a (`?>` postfix)
as the lowest-risk way to restore near-FCSP syntax.  The cost of
adding `?>` as a token is small enough that it can be done
opportunistically when other lexer work is happening.

---

## Out of Scope

This study analyzes syntax choice only.  Not addressed:

- Semantics of receive-expression in compound expressions (FCSP
  manual specifies blocking semantics; CHP-3 should match).
- Type inference for receive-expression result (already handled
  via channel data type).
- Implementation in cast3c codegen (already implemented for
  `recv(L)` / `peek(L)`).
