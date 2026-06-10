# Elaborator / Interpreter Code Duplication Study (#93 Phase 1)

_Original study: May 9, 2026.  Updated: June 10, 2026._

> **Design principle:** Elaboration is CAST, not CHP.  The elaborator
> should be a structural driver that calls the interpreter for ALL value
> computation.  There must not be a separate expression evaluator inside
> the elaborator.  Sequential constructs available at elaboration time
> must run through the interpreter.  CHP constructs (channels, parallel
> composition, selections with channel guards) are the OUTPUT of
> elaboration, not evaluated during it.

---

**UPDATE (June 2026):** Since the original study, two major changes
were made:

1. **The env-lookup conflict is resolved.**  interp.scm now contains
   an alist-based environment adapter (lines 603-674) that accepts
   elaborator environments.  The elaborator and interpreter CAN coexist.

2. **The elaborator now calls the interpreter.**  `eval-const-call`
   (elab-const.scm:358) calls `interp-stmt` to execute procedure
   bodies at elaboration time.  `elaborate.scm:645` calls `interp-stmt`
   for module body execution.

The architecture diagram, Question 1, and Question 4 from the original
study below are **outdated** — they describe the pre-bridge state.
The updated analysis follows after the original text.

---
---

# Original Study (May 2026) — preserved for reference

## Files Examined

| File | Lines | Purpose |
|------|-------|---------|
| `elaborate/src/elaborate.scm` | ~1310 | Multi-pass elaborator: produces flat-design |
| `elaborate/src/interp.scm` | ~5340 | CHP-3 interpreter: executes flat-design |
| `elaborate/src/elab-resolve.scm` | ~1450 | Type/expression resolution, name binding |
| `elaborate/src/elab-typecheck.scm` | ~3000 | Semantic type checking |
| `elaborate/src/elab-util.scm` | ~580 | Import resolution, file search, caching |
| `elaborate/src/elab-const.scm` | ~620 | Elaboration-time constant evaluation |
| `interp/src/Main.m3` | ~150 | M3 entry point for cast3interp binary |

---

## Question 1: Does the Elaborator Call the Interpreter?

**No.** The elaborator does not call the interpreter for expression
evaluation.  The two are strictly separate codebases that run
sequentially.  The separation is forced by a naming collision:
`interp.scm` redefines `env-lookup` (line 314), which would
shadow the elaborator's version and break elaboration.  The
`cast3c-driver` script (line 286) loads `interp.scm` only
*after* elaboration completes, with an explicit comment:

```bash
# Interpreter — load interp.scm AFTER elaboration completes
# (interp.scm redefines env-lookup which would break the elaborator)
```

### What the elaborator uses instead

The elaborator has its own partial expression evaluator:
`eval-const` in `elab-const.scm` (line 190).  This is a
pure function that folds constant expressions at elaboration
time.  It handles:

- Literal numbers, booleans, strings
- Identifiers bound to `const-def` values
- Qualified names (interface constants, enum values)
- Arithmetic: `+`, `-`, `*`, `/`, `%`, `**`, `<<`, `>>`
- Bitwise: `&`, `|`, `^`
- Comparison: `==`, `!=`, `<`, `>`, `<=`, `>=`
- Logical: `&&`, `||` (short-circuit)
- Type intrinsics: `bitsize`, `bytesize`, `first`, `last`,
  `succ`, `pred`, `ord`, `val`, `rep`, `abstract`, `decode`,
  `b2i`, `i2b`, `log2`
- `apply` nodes: checked for arity only, returned unevaluated

`eval-const` does **not** handle:

- Procedure body execution
- Variable mutation
- Channel operations
- Loop/selection/parallel composition
- Array/record construction
- Runtime designators

When `eval-const` encounters something it cannot fold, it returns
the original S-expression unchanged.  This is correct: elaboration
only needs values for generic parameters, `const` declarations,
and type expressions.

### Call sites for eval-const

| Location | Line | Purpose |
|----------|------|---------|
| `elaborate.scm` | 165 | Evaluate generic parameter actuals |
| `elaborate.scm` | 459 | Evaluate `const-def` values |
| `elaborate.scm` | 810 | Evaluate imported module `const-def` values |
| `elab-resolve.scm` | 662-689 | Constant folding inside `resolve-expr` |
| `elab-typecheck.scm` | various | Range checks, strap value validation |

### How resolve-expr uses eval-const

`resolve-expr` (elab-resolve.scm line 371) recursively resolves
identifiers and types in expressions, then delegates constant
folding to `eval-const` for binary operators (lines 662-689):

```scheme
((+ * / % ** pow == != < > <= >= && || and or xor & | ^ << >> shl shr)
 (let ((a (resolve-expr (cadr expr) env))
       (b (resolve-expr (caddr expr) env)))
   (let ((av (if (number? a) a #f))
         (bv (if (number? b) b #f)))
     (if (and av bv)
         (let ((result (eval-const `(,tag ,av ,bv) env)))
           (cond ((number? result) result)
                 ((boolean? result) result)
                 (else `(,tag ,a ,b))))
         `(,tag ,a ,b)))))
```

There is no duplication here: `resolve-expr` resolves names,
then calls `eval-const` for arithmetic.  The folding logic
exists in one place only.

---

## Question 2: Shared vs. Duplicated Code

### Shared code paths

The elaborator and interpreter share **no code at runtime**.
They are loaded into the same Scheme image but never coexist
simultaneously (interp.scm is loaded after elaboration completes).

However, both load the same supporting modules before
elaboration begins.  The load order in `run-interp.sh`
(lines 25-30) and `cast3c-driver` is:

```
types.scm → env.scm → generics.scm → elab-util.scm →
elab-const.scm → elab-resolve.scm → elab-typecheck.scm →
elaborate.scm
```

Then, after elaboration produces `*flat*`:

```
interp.scm
```

`interp.scm` redefines `env-lookup` (line 314) and `env-set`
(line 338), replacing the elaborator's versions with its own
hash-table-based environment.  After this point, the elaborator
functions are effectively dead code.

### Duplicated functionality

The following functionality is **reimplemented** in both
`eval-const` (elaborator) and `eval-expr` (interpreter):

| Functionality | eval-const (elab-const.scm) | eval-expr (interp.scm) |
|---------------|---------------------------|----------------------|
| Integer arithmetic | Lines 343-402 | Lines 1329-1405 |
| Comparison operators | Lines 404-432 | Lines 1406-1460 |
| Boolean logic | Lines 434-460 | Lines 1462-1497 |
| Bitwise operations | Lines 462-490 | Lines 1330-1360 |
| Shift operations | Lines 343-402 | Lines 1360-1380 |
| `bitsize`/`bytesize` | Lines 540-560 | Lines 1560-1590 |
| `first`/`last` | Lines 510-530 | Lines 1520-1550 |
| `succ`/`pred` | Lines 532-540 | Lines 1540-1560 |
| `ord`/`val` | Lines 545-558 | Lines 1592-1612 |
| `b2i`/`i2b` | Lines 560-575 | Lines 1640-1650 |
| `log2` | Lines 580-590 | Lines 1659-1670 |
| Enum member access | Lines 280-340 | Lines 1520-1540 |
| Qualified name lookup | Lines 250-280 | Lines 2308-2380 |

The implementations are not identical copies — they use
different environment models and handle different edge cases:

- `eval-const` uses the elaborator's `env-lookup` (alist-based,
  with interface records).
- `eval-expr` uses the interpreter's `env-lookup` (hash-table-based,
  with ref-cells for VAR parameters).

- `eval-const` returns the original sexp when it can't fold.
- `eval-expr` raises a runtime error for unresolvable expressions.

- `eval-const` does not handle variable mutation.
- `eval-expr` handles assignment, ref-cells, and scope management.

### Node accessor duplication

Both `elab-const.scm` and `interp.scm` define their own S-expression
accessor functions:

| Accessor | elab-const.scm | interp.scm |
|----------|---------------|------------|
| `get-id-name` | Line 138 | Line 874 |
| `get-binop-lhs` | Line 181 | Line 889 |
| `get-binop-rhs` | Line 183 | Line 891 |
| `get-unop-arg` | Line 185 | Line 893 |
| `get-apply-proc` | — (`get-apply-proc`) | Line 895 |
| `get-member-access-base` | Line 165 | Line 916 |
| `get-member-access-field` | Line 167 | Line 918 |
| `get-qualified-module` | Line 149 | Line 920 |
| `get-qualified-name` | Line 151 | Line 922 |

These are trivial `(cadr ...)` / `(caddr ...)` wrappers, but
they are duplicated because the files are independently authored.
A shared accessor module would eliminate this duplication.

`elab-resolve.scm` also defines its own copies of `sexp-tag`
(line 14), `get-def-name` (line 37), `get-id-name` (line 43),
etc.  Three independent sets of the same accessors exist.

---

## Question 3: Where Do They Diverge in Behavior?

### Environment model

The elaborator uses an **alist-with-imports** environment:
- `make-env` creates a list of bindings (name . value)
- `env-import!` links an interface record into the scope
- `env-lookup` searches the binding list, then imports
- Environments are persistent (no mutation for scoping)

The interpreter uses a **hash-table-with-markers** environment:
- `env-empty` (line 101) creates a mutable hash table
- `env-update!` (line 346) mutates bindings in-place
- `env-push-scope` / `env-pop-to-marker` (lines 512-522)
  implement block scoping via marker stack
- `env-get-box` (line 362) returns ref-cells for VAR params

These are fundamentally different data structures.  The
elaborator's environment tracks types and declarations; the
interpreter's environment tracks runtime values.

### Type handling

**Elaborator** (elab-typecheck.scm):
- `resolve-type-fully` (line 1371) expands all named types
  recursively to concrete type expressions
- `static-type-of` (line 1534) infers expression types without
  evaluation
- `normalize-type` (line 314) unifies legacy and new type tags
- `type-equal?` compares structural identity
- Maintains type information as S-expression type nodes

**Interpreter** (interp.scm):
- `type-expr-bit-width` (line 638) computes bit widths from
  type expressions for pack/unpack and bit operations
- `var-type-set!` / `var-type-lookup` (lines 742-751) track
  variable types for deferred unpack resolution
- `type-check-assign` (line 797) validates assignment at runtime
  (checks range, signedness)
- Maintains type information as side tables (`*var-type-env*`,
  `*record-type-registry*`)

**Key divergence:** The elaborator resolves types structurally
and checks compatibility statically.  The interpreter tracks
types for pack/unpack width computation and assignment checking
but does not perform structural type comparison.

### Procedure handling

**Elaborator:**
- Procedures are `func-def` nodes in the flat-design
- The elaborator resolves types in formals and return types
- Bodies are resolved but NOT executed
- `eval-const` checks procedure arity but does not evaluate calls
- Procedure calls at elaboration time are limited to const contexts

**Interpreter:**
- `proc-table-add!` (line 535) registers procedures by name
- `eval-expr` `apply` case (line 1604) evaluates calls:
  binds actuals to formals with mode checking (-, +, +-),
  executes body, handles ref-cells for VAR parameters
- `call-qualified` (line 2308) handles module-qualified calls
- `call-foreign` (line 216) dispatches to M3 FFI

### Selection semantics

**Elaborator:**
- Does not execute selections
- `type-check-process!` verifies guard expressions are boolean

**Interpreter:**
- `interp-sel-nd` (line 3493): nondeterministic — first true guard
- `interp-sel-det` (line 3546): deterministic — error if >1 true
- In procedure context (`*call-context* = 'proc`), no-true-guard
  is a fatal error (procedures can't suspend)
- In CHP context, no-true-guard causes blocking

### Module begin...end bodies

**Elaborator:**
- Module bodies are processed as flat sequences of declarations
- No special begin...end handling visible in `elaborate.scm`
- Module-level initialization code (the begin...end block) is
  **not executed** by the elaborator

**Interpreter:**
- The interpreter receives processes from the flat-design
- Each process has a `chp` body that it executes
- Module-level begin...end code is **not present** in the
  flat-design output — it would need to be extracted and
  executed separately

**Gap:** Module initialization bodies (begin...end blocks) are
currently lost.  The elaborator does not emit them, and the
interpreter has no mechanism to execute them.  This means
module-level `var` assignments in begin...end blocks are
silently dropped.  For const-only initialization this is fine
(const values are folded by eval-const), but for computed
initialization (e.g., `var x := log2(N) + 1;` in a begin
block) the values are lost.

---

## Question 4: Making the Elaborator Call the Interpreter

### What would be needed

To make the elaborator call the interpreter for module
begin...end blocks, the following obstacles must be overcome:

1. **Environment model mismatch.**  The elaborator uses
   alist+imports environments; the interpreter uses hash table
   environments.  A bridge would need to convert the
   elaborator's resolved bindings (const values, type defs,
   interface records) into the interpreter's hash-table format
   so that the begin...end body can reference module-level
   constants and types.

2. **`env-lookup` conflict.**  Both files define `env-lookup`
   with incompatible signatures.  Loading both simultaneously
   would shadow one.  Solutions:
   - Namespace the interpreter's functions (e.g., `interp-env-lookup`)
   - Extract the interpreter's evaluator into a separate module
     that does not redefine shared names
   - Use a module system (mscheme's `require`) to isolate namespaces

3. **Node accessor duplication.**  Both files define `get-id-name`,
   `get-binop-lhs`, etc.  A shared accessor module would need
   to be extracted.

4. **Elaboration-time vs. runtime semantics.**  Module begin...end
   blocks are elaboration-time code.  They may call procedures,
   assign to variables, and use computed values to initialize
   interface exports.  The interpreter's `eval-expr` handles
   all of these, but it also handles CHP-specific operations
   (send, receive, probe, parallel composition) that are illegal
   at elaboration time.  A clean separation would need to either:
   - Restrict the interpreter to the procedure-safe subset when
     called from the elaborator
   - Use the elaborator's type checker to validate the code
     first, then hand it to the interpreter

5. **Side effects and ordering.**  Module begin...end blocks
   execute in import order (M3 semantics).  The elaborator would
   need to track execution order and feed results back into the
   environment for downstream elaboration.

### Estimated scope

| Component | Effort | Risk |
|-----------|--------|------|
| Extract shared accessors into a common module | Small | Low |
| Rename interpreter's env functions | Medium | Medium (many call sites) |
| Build env-conversion bridge | Medium | Low |
| Restrict interpreter to elaboration-safe subset | Medium | Medium |
| Thread execution results back to elaborator env | Large | High |

The highest-risk item is threading results back: module bodies
can assign to `var` declarations that are visible to importers.
The elaborator would need to capture these assignments and make
them visible as constants in the elaboration environment.

### Alternative: expand eval-const

A simpler alternative is to extend `eval-const` to handle the
specific constructs that appear in begin...end blocks:

- Variable declaration with initializer
- Assignment
- Sequential composition
- Procedure calls (evaluate the body, return the result)
- Selection (if-else)

This would keep the elaborator self-contained but require
duplicating more interpreter logic.  The tradeoff is isolation
(no env-lookup conflict) vs. duplication (more code in two places).

---

## Question 5: Known Bugs and Gaps

### Issue #29: Interpreter Build Integration

Four blockers documented in `doc/interpreter-integration.md`:

**Blocker 1 (HIGH): `(eval ...)` statement tag not handled.**
The parser emits `(eval (apply (id print) (id x)))` for
procedure calls used as statements (e.g., `print(x);`).  The
interpreter's `interp-stmt` does not handle the `eval` tag and
crashes with `"Unknown statement: eval"`.  This affects all
165 test files.

**Blocker 2 (MEDIUM): Multi-module process resolution.**
When `find-leaf-proc` tries to match instances to process
definitions, it looks for `(source-intf "ModName")` tags.
If the elaborator doesn't emit these (because processes are
in the same file), fallback to port-signature matching fails.
Tests like HelloChannel fail with "No leaf process for
instance: src".

**Blocker 3: No cast3interp in test runner.**
`run-interp.sh` uses standalone `mscheme`, not `cast3interp`.
Cast* runtime types (CastObject, CastInt, etc.) are unavailable.
External M3 procedures cannot be called.

**Blocker 4: No .cast3-to-interpretation pipeline.**
`cast3interp run` loads `.scm` files, not `.cast3` files.
No driver exists that orchestrates parse → elaborate →
interpret in one step.

### Issue #27: BNF Completeness

External bindings (FFI declarations) and external processes are
documented in the manual (Chapter 22) but missing from the
formal BNF grammar specification.  This is a documentation gap,
not a runtime bug.

### Additional gaps found in this study

**Gap A: Module begin...end bodies silently dropped.**
As described in Question 3, module-level initialization code
is not emitted by the elaborator and not executed by the
interpreter.  Computed initializations are lost.

**Gap B: Node accessor duplication across three files.**
`elab-const.scm`, `elab-resolve.scm`, and `interp.scm` each
define their own copies of S-expression accessors.  These
should be consolidated into a shared module.

**Gap C: `recv-expr` and `peek-expr` not supported.**
`interp.scm` lines 1499-1501 explicitly reject receive
expressions and peek expressions.  These must be hoisted
to statement level before interpretation.

**Gap D: Complex lvalue assignment incomplete.**
`interp.scm` line 2613: assignment to nested designators
like `(member-access (array-access ...))` is handled for
some patterns but may not cover all combinations.

**Gap E: No elaboration-time procedure execution.**
`eval-const` checks procedure arity (elab-const.scm line 596)
but returns the call unevaluated.  This means elaboration-time
procedure calls in `const` expressions are not actually
evaluated — they survive as symbolic expressions.  If a
`const` depends on a procedure call (e.g.,
`const CHECK = hamming_r(64)`), the value is not computed
at elaboration time.

---

## Architecture Diagram

```
                    cast3fe (parser)
                         │
                    S-expression AST
                         │
     ┌───────────────────┼───────────────────┐
     │                   │                   │
  elab-util.scm    elab-resolve.scm    elab-const.scm
  (import/cache)   (name resolution)   (const folding)
     │                   │                   │
     └───────────────────┼───────────────────┘
                         │
                   elaborate.scm
              (5-pass elaboration)
                         │
              flat-design S-expression
                         │
            ┌────── LOAD BOUNDARY ──────┐
            │  interp.scm loaded here   │
            │  (redefines env-lookup)   │
            └───────────────────────────┘
                         │
                    interp.scm
            (CHP-3 concurrent simulator)
                         │
              simulation trace output
```

**UPDATE:** The load boundary no longer exists.  interp.scm's
alist adapter (lines 603-674) allows both environments to coexist.
The elaborator now calls `eval-expr` and `interp-stmt` directly.

---
---

# Updated Analysis (June 2026)

## Current Architecture

The env-lookup conflict is resolved.  interp.scm is now loaded
BEFORE the elaborator files (via setup.scm:294):

```
types.scm → env.scm → generics.scm →
interp.scm → elab-const.scm → elab-resolve.scm →
elab-typecheck.scm → elaborate.scm
```

interp.scm contains a dual-environment adapter (lines 603-674)
that detects environment type at runtime and dispatches to the
appropriate lookup implementation.  This allows `eval-expr` and
`interp-stmt` to accept elaboration environments directly.

## Where the Elaborator Calls the Interpreter

| Caller | Line | Callee | Purpose |
|--------|------|--------|---------|
| elab-const.scm | 161 | `eval-expr` | Unary op on constant |
| elab-const.scm | 261 | `eval-expr` | Unary binop |
| elab-const.scm | 268 | `eval-expr` | Binary binop |
| elab-const.scm | 358 | `interp-stmt` | Execute procedure body at elab time |
| elaborate.scm | 645 | `interp-stmt` | Execute module body code |

Plus ~25 sites in elab-resolve.scm, elab-typecheck.scm, and
elaborate.scm that call `eval-const`, which itself delegates
arithmetic to `eval-expr`.

## Remaining Duplicated Evaluation (16 sites, ~450 lines)

Despite the bridge, `eval-const` still reimplements many
operations instead of delegating to `eval-expr`:

### Trivial reimplementations (should delegate to eval-expr)

| Location | Feature | Lines | Interpreter equivalent |
|----------|---------|-------|----------------------|
| elab-const.scm:214-215 | `succ` → `(+ v 1)` | 2 | eval-expr:1984 |
| elab-const.scm:218-219 | `pred` → `(- v 1)` | 2 | eval-expr:1984 |
| elab-const.scm:222 | `ord` → identity | 1 | eval-expr:1993 |
| elab-const.scm:229-230 | `val` → extract | 2 | eval-expr:1997-2009 |
| elab-const.scm:234-235 | `b2i` | 2 | eval-expr ghost builtins |
| elab-const.scm:239-241 | `i2b` | 3 | eval-expr ghost builtins |
| elab-const.scm:245-248 | `log2` | 4 | eval-expr:1604 |
| elab-const.scm:177-181 | `bitsize` | 5 | eval-expr:2108 |
| elab-const.scm:183-188 | `bytesize` | 6 | eval-expr:2138 |
| elab-const.scm:192-196 | `first` | 5 | eval-expr:1922-1950 |
| elab-const.scm:199-203 | `last` | 5 | eval-expr:1953-1982 |
| elab-const.scm:207-210 | `number` | 4 | eval-expr:1899 |
| elab-resolve.scm:812-821 | Unary minus | 10 | eval-expr arithmetic |

### Complex reimplementations (need analysis before migrating)

| Location | Feature | Lines | Notes |
|----------|---------|-------|-------|
| elab-const.scm:272-337 | Enum ordinal + encoding lookup | 65 | **Duplicated in 3 places** |
| elab-resolve.scm:873-930 | Enum ordinal + encoding lookup | 57 | Near-duplicate of above |
| elab-resolve.scm:1019-1047 | Reduce loop unrolling | 28 | interp has `interp-reduce` |
| cast3-to-csp.scm:444-457 | `csp-eval-const-expr` | 14 | Standalone mini-evaluator |

### Elaboration-specific (NOT duplication — different representations)

| Location | Feature | Lines | Why it's different |
|----------|---------|-------|--------------------|
| types.scm:298-398 | `bitsize` on type S-expressions | 100 | Operates on type nodes, not runtime values |
| types.scm:511-620 | `subtype?` | 109 | Structural type comparison |
| elaborate.scm:42-88 | `resolve-type-consts` | 46 | Width from interval arithmetic |
| cast3-to-csp.scm:646-743 | Type width for cspc | 97 | Output format conversion |
| elab-resolve.scm:1267-1301 | Strap value range check | 34 | Uses `expt` for bounds |

These are NOT candidates for migration — they operate on type
S-expressions (elaboration-level representation), not runtime values.

## Duplicated Semantics Matrix

| Feature | Elab reimplements? | Interp handles? | Duplicated? |
|---------|-------------------|-----------------|-------------|
| Integer arithmetic | No (delegates) | Yes | No |
| Bitwise ops | No (delegates) | Yes | No |
| Comparison | No (delegates) | Yes | No |
| Boolean ops | No (delegates) | Yes | No |
| Unary minus | **Yes** | Yes | **Yes** |
| succ/pred | **Yes** | Yes | **Yes** |
| b2i/i2b | **Yes** | Yes | **Yes** |
| log2 | **Yes** | Yes | **Yes** |
| bitsize/bytesize | **Yes** (type-level) | Yes (runtime) | **Partial** |
| first/last | **Yes** (type-level) | Yes (runtime) | **Partial** |
| number (count) | **Yes** | Yes | **Yes** |
| ord/val | **Yes** | Yes | **Yes** |
| Enum ordinal lookup | **Yes (3 copies)** | Yes | **Yes** |
| Repr encoding lookup | **Yes (3 copies)** | Yes | **Yes** |
| Reduce expressions | **Yes** | Yes | **Yes** |
| Procedure calls | No (delegates) | Yes | No |
| Record/array access | No | Yes | No |
| Conditional expr | No | Yes | No |
| Type bound computation | **Yes** (type-level) | N/A | N/A |
| Generic param eval | Via eval-const | Via eval-const | No |
| Pack/unpack | No | Yes | No |

**13 features have duplicated semantics.  3 have triple duplication.**

## What Would Break If We Ripped Out Elab Evaluation?

### Category 1: Safe to migrate (~80 lines)

Trivial reimplementations (succ, pred, b2i, i2b, log2, number,
ord, val, unary minus) can be routed through `eval-expr` by
building the appropriate S-expression.  No interpreter changes
needed.  The env adapter already handles elaboration environments.

### Category 2: Needs deduplication, not migration (~120 lines)

Enum ordinal lookup and repr encoding lookup appear in 3 places.
These require symtab access (elaboration concern), so they can't
simply delegate to `eval-expr`.  The fix is to extract a single
shared function, not to route through the interpreter.

### Category 3: Different representations, keep as-is (~350 lines)

`bitsize`/`subtype?`/`resolve-type-consts`/type width computation
in types.scm and cast3-to-csp.scm operate on type S-expressions.
The interpreter's equivalents operate on runtime values.  These
are shared infrastructure, not duplication.

### No circular dependencies

The dependency is one-directional:
```
types.scm → interp.scm → elab-const.scm → elab-resolve.scm → elaborate.scm
```
The interpreter does NOT depend on the elaborator.

## Migration Plan

### Phase 1: Trivial delegations (low risk, ~80 lines)

Route succ, pred, b2i, i2b, log2, unary minus, number, ord, val
through `eval-expr`.  Each is a 1-2 line change.

**Estimated: ~50 lines deleted, ~30 lines added.**

Test: `run-type-tests.sh`, `verify-minimips.sh`.

### Phase 2: Deduplicate enum ordinal lookup (medium risk, ~120 lines)

Extract a single `elab-enum-ordinal` into `types.scm` or
`elab-const.scm`.  Call from both `eval-const-member-access` and
`resolve-expr`.  This is deduplication within the elaborator,
not migration to the interpreter.

**Estimated: ~60 lines deleted, ~30 lines added.**

Test: type-bound tests, enum tests, `verify-minimips.sh`.

### Phase 3: first/last/bitsize/bytesize unification

Keep `bitsize` in types.scm (shared infrastructure).  Route
eval-const's `first`/`last` through a shared function in types.scm.

**Estimated: ~25 lines changed.**

Test: type-bound tests.

### Phase 4: reduce-* unification

Route elab-resolve.scm's reduce unrolling through interp.scm's
`interp-reduce`.

**Estimated: ~28 lines deleted.**

Test: reduce expression tests.

### Phase 5: Remove csp-eval-const-expr

Replace cast3-to-csp.scm's standalone mini-evaluator with
`(eval-const expr (make-env #f))`.

**Estimated: ~14 lines deleted.**

Test: `verify-minimips.sh`, type tests.

### Summary

| Phase | Lines removed | Lines added | Risk |
|-------|-------------|-------------|------|
| 1. Trivial delegations | ~50 | ~30 | Low |
| 2. Enum ordinal dedup | ~60 | ~30 | Medium |
| 3. first/last/bitsize | ~25 | ~15 | Low |
| 4. reduce-* | ~28 | ~5 | Low |
| 5. csp-eval-const-expr | ~14 | ~3 | Low |
| **Total** | **~177** | **~83** | |

**Net reduction: ~94 lines of duplicated evaluation logic.**

The remaining ~350 lines of type-level computation in types.scm
and cast3-to-csp.scm are NOT duplication and should stay.
