# Replicated Guard Handling — Study & Status Report (#62)

## Current State (origin/csp-decomposition at 83428ea64)

The adapter (`cast3c-adapter.scm`) is the ACTIVE code path. It has
NOT been deleted. The replicated guard expansion code is intact and
functional for constant-bound cases.

## Expansion Code Location

### Constant-bound expansion
**File:** `cast3c-adapter.scm`, lines 1156-1300

The adapter handles ALL replicated selection variants:
- `repl-if` / `repl-sel` → flat `(if guard1 guard2 ...)` (lines 1202-1219)
- `repl-det-sel` → flat `(if guard1 guard2 ...)` (lines 1223-1240)
- `repl-nondet-sel` / `repl-nondet-if` → flat `(nondet-if ...)` (lines 1244-1261)
- `repl-det-guard` / `repl-nondet-guard` as statements → flat `(if ...)` (lines 1266-1283)

For each, the expansion algorithm is:
1. Extract index name, range (lo, hi), and guard template
2. Try to evaluate lo and hi as compile-time constants (`cast3c-lit-value`)
3. If constant: loop i from lo to hi, substituting the index variable
   in the template via `cast3c-subst-ident`, then converting each
   guard via `cast3c-convert-guard`
4. If runtime: emit `(runtime-repl-if ...)` for cspc's selection.scm

### Mixed guard expansion
**File:** `cast3c-adapter.scm`, lines 1516-1538
**Function:** `cast3c-expand-and-convert-guards`

Handles guard lists containing BOTH plain guards and replicated guards:
- Plain guards → `cast3c-convert-guard`
- Replicated guards → unroll and append expanded guards in place
- Result is one flat guard list

### Runtime-bound expansion
**File:** `cast3c-adapter.scm`, lines 1097-1108
**Function:** `cast3c-emit-runtime-repl-sel`

Emits `(runtime-repl-if idx (range lo hi) guard-expr body-stmt)` which
cspc's `selection.scm` (line 442) handles.

### Variable substitution
**File:** `cast3c-adapter.scm`, lines 755-765
**Function:** `cast3c-subst-ident`

Recursively walks an S-expression, replacing `(id sym)` matching the
index name with a bare integer value.

### N=0 (zero range) handling
**File:** `cast3c-adapter.scm`, scattered through repl handlers

When lo > hi (empty range), emits `(eval (call-intrinsic assert #f))`
(abort). The do-loop handler (line 1156) catches this and converts
to `skip` (loop exits immediately).

## Test Results

### 82 repl-* tests, baseline counts:

| Category | Count |
|----------|-------|
| Parse OK, compile OK, correct output | 27 |
| Parse OK, compile fails | 32 |
| Parse FAILS (test syntax bugs) | 23 |

### Parse failures (23 tests)
Tests with invalid CHP-3 syntax (e.g., selection-as-guard-expression,
nested brackets inside guard template). These are test bugs, not
pipeline bugs.

### Compile failures (32 tests)
Mostly `repl-loop-*` (replicated selection inside do-loop) and
`repl-*-proc` (replicated selection with procedure calls). The
build errors are in cspc codegen, not in the expansion itself.

### Passing tests (27 tests)
Standalone replicated selections with constant bounds. The
expansion works correctly for these cases.

## What's Missing

1. **repl-inside-do-loop**: The do-loop handler extracts guards
   from the body. When the body is a repl-if, it should first
   expand the repl-if to a flat if, THEN let the do-loop handler
   extract the guards. Currently the order is wrong — the do-loop
   handler sees the raw repl-if and wraps it as `(do (#t body))`.

2. **repl-with-proc-calls**: Procedure inlining conflicts with
   repl expansion. The inliner doesn't handle guards that contain
   replicated elements.

3. **23 test syntax bugs**: Tests use invalid syntax (selections
   as guard expressions). Need to be rewritten.

## Recommendations

The expansion code does NOT need to be "restored" — it exists and
works. What's needed:

1. Fix the do-loop handler to expand repl-if bodies BEFORE
   wrapping as do-loop guards.

2. Fix the procedure inliner to handle replicated guard elements.

3. Fix the 23 test files with syntax errors.

4. When the adapter is eventually deleted (Phase 4 of adapter
   elimination), the expansion logic should be moved to either
   the elaborator or a new lowering pass. The key functions to
   preserve: `cast3c-subst-ident`, `cast3c-expand-and-convert-guards`,
   `cast3c-emit-runtime-repl-sel`, and the N=0 edge case handling.
