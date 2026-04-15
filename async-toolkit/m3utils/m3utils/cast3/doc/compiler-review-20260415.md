# Review: cast3c Compiler Phase A — Adapter + Driver

**Date**: April 15, 2026
**Reviewer**: Agent B (Proofs + Lean Extraction)
**Files reviewed**:
- `cast3/elaborate/src/cast3c-adapter.scm` (569 lines)
- `cast3/elaborate/src/cast3c.scm` (264 lines)

---

## Summary

Agent D's Phase A compiler work is **architecturally sound**. The adapter correctly maps the major CHP-3 S-expression nodes to cspc's internal format, and the driver properly initializes cspc's global state before invoking the 9-pass pipeline. There are some gaps and potential issues documented below, but nothing that would prevent the buffer test from compiling.

## 1. Adapter Node Mapping (cast3c-adapter.scm)

### Correctly mapped nodes

| CHP-3 node | cspc node | Status |
|-----------|-----------|--------|
| `seq` | `sequence` | CORRECT |
| `par` | `parallel` | CORRECT |
| `assign` | `assign` | CORRECT |
| `send` | `send` | CORRECT |
| `recv` | `recv` | CORRECT |
| `skip` | `skip` | CORRECT |
| `sel` / `det-sel` | `local-if` | CORRECT for non-blocking; see issue 1 |
| `loop` wrapping `sel` | `do` with guards | CORRECT |
| `loop` wrapping body | `do (-1 body)` | CORRECT |
| `var-decl` | `var ((decl ...))` | **ISSUE 2**: should be `var1` |
| `var-decl-init` | `var ((decl ...))` | **ISSUE 2**: same |
| `ghost-assign` | `skip` | CORRECT (ghost state elided) |
| `assert` | `(eval (apply (id assert) ...))` | CORRECT |
| `print` | `(eval (apply (id print) ...))` | CORRECT |
| `call` (statement) | `(eval (apply ...))` | CORRECT |
| `ident` | `(id sym)` | CORRECT |
| `int-lit` | raw number | CORRECT |
| `add/sub/mul/div/mod` | `+/-/*/\//%` | CORRECT |
| `eq/ne/gt/lt/ge/le` | `==/!=/>/</>=/<= ` | CORRECT |
| `and/or/xor` | `&/\|/^` | CORRECT |
| `lshift/rshift` | `<</>>` | CORRECT |
| `bit-range` | `(bits base lo hi)` | CORRECT (order swap) |
| `probe` | `(probe ...)` | CORRECT |
| `if-expr` | `(apply (id choose) ...)` | CORRECT — cspc uses `choose` intrinsic |
| `call` (expression) | `(apply (id name) ...)` | CORRECT |

### Expression mapping: 23/23 CHP-3 operators mapped. No hallucinated names.

### Type mapping

| CHP-3 type | cspc type | Status |
|-----------|-----------|--------|
| `nat-sugar-type` | `(integer #f #f N (0 2^N-1))` | CORRECT |
| `bits-type` | `(integer #f #f N (0 2^N-1))` | CORRECT |
| `sbits-type` | `(integer #f #t N (-2^(N-1) 2^(N-1)-1))` | CORRECT |
| `nat-type` (ranged) | `(integer #f #f W (lo hi))` | CORRECT |
| `int-type` (ranged) | `(integer #f #t W (lo hi))` | CORRECT |
| `bool-type` | `boolean` | CORRECT |
| `record-type` | `(structure ...)` | CORRECT structure |
| `array-type` | `(array (range lo hi) elem)` | CORRECT |
| `named-type` | unbounded integer fallback | ACCEPTABLE for Phase A |

## 2. Issues Found

### Issue 1: Selection mapping uses `local-if` unconditionally

**Lines 322-329**: Both `sel` and `det-sel` map to `local-if`:
```scheme
((eq? (car stmt) 'sel)
 (let ((guards (map convert-guard (cdr stmt))))
   (cons 'local-if guards)))
```

**Problem**: `local-if` is correct only for non-blocking selections (all guards are local expressions). CHP-3 selections with probes (channel-dependent guards) should map to `if` or `waiting-if`, not `local-if`.

**Impact**: Low for Phase A (the buffer test has no probe guards). Must be fixed before compiling designs with probe-based selections.

**Fix**: Check if any guard contains a probe expression. If so, emit `if` instead of `local-if`. cspc's `make-selection-implementation` will then classify it correctly.

### Issue 2: Variable declarations use `var` instead of `var1`

**Lines 351-362**: Variable declarations convert to `(var ((decl ...)))`:
```scheme
((eq? (car stmt) 'var-decl)
 (let ((name ...) (ty ...))
   (list 'var (list (list 'decl (list 'id name) ty 'none '())))))
```

**Problem**: cspc uses `var1` (not `var`) for variable declarations in the AST. The `var` keyword is listed in cspc's `get-stmt-kw` as a node that "needs to be desugared" (line 838 of cspc.scm). cspc's internal format uses `(var1 (decl1 ...))` with `decl1`, not `(var (decl ...))`.

Looking at cspc's `make-var1-decl`:
```scheme
(define (make-var1-decl sym type)
  `(var1 (decl1 (id ,sym) ,type none ())))
```

The adapter should use `var1` with `decl1`, not `var` with `decl`.

**Impact**: Medium. The `var` form might be desugared by cspc's early passes, but relying on this is fragile. Using `var1`/`decl1` directly is safer.

**Fix**: Change lines 354 and 362 to emit `(var1 (decl1 (id name) ty none ()))`.

### Issue 3: `block` node lookup uses `assq-from-list` which may not match CHP-3 format

**Lines 392-401**: The `block` handler assumes the block has `(decls ...)` and `(body ...)` sub-nodes:
```scheme
((eq? (car stmt) 'block)
 (let ((decls-node (assq-from-list stmt 'decls))
       (body-node  (assq-from-list stmt 'body)))
```

**Problem**: The CHP-3 elaborator emits blocks as `(block (decls d1 d2 ...) (body s1 s2 ...))`. The `assq-from-list` searches the top-level list of `stmt`, which is `(block <child1> <child2> ...)`. This should work IF the children are `(decls ...)` and `(body ...)`. But if the elaborator uses a different structure (e.g., positional rather than tagged), this will silently produce empty decls/body.

**Impact**: Low — the buffer test likely doesn't use nested blocks. Should be verified against actual elaborator output.

### Issue 4: No handling of `nondeterministic selection` (`nondet-sel`)

The adapter handles `sel` and `det-sel` but not `nondet-sel` (CHP-3's nondeterministic selection `[:` syntax). cspc distinguishes `if` (deterministic) from `nondet-if` (nondeterministic). The adapter should map `nondet-sel` to `nondet-if`.

**Impact**: Low for Phase A (buffer doesn't use nondeterministic selection).

### Issue 5: `neg` unary operator emits `(- expr)` — ambiguous with binary subtraction

**Line 113**: `((eq? (car expr) 'neg) (list '- (convert-expr (cadr expr))))`

cspc uses `(- expr)` for unary minus, which is the same as binary minus with one argument. This is actually how cspc handles it (check `visit.scm` line 293: `get-expr-type` classifies single-arg `-` as unary). So this is **technically correct** but potentially confusing.

## 3. Driver Analysis (cast3c.scm)

### Global state initialization — CORRECT

`cast3c-init-globals!` (lines 46-74) sets:
- `*the-prog-name*` ✓
- `*the-proc-type-name*` ✓
- `*the-funcs*` = `'()` ✓ (no FCSP functions)
- `*the-func-tbl*` = empty hash table ✓
- `*the-structs*` = `'()` ✓
- `*the-struct-tbl*` = empty hash table ✓
- `*the-inits*` = `'(sequence)` ✓
- `*the-initvars*` = `'()` ✓
- `*the-globals*` = empty hash table ✓
- `*the-struct-decls*` = `'()` ✓
- `*stage*` = `'init` ✓

This matches what cspc's `loaddata0!` and `switch-proc!` do.

### Missing global: `*the-rng-tbl*` and `*the-dcl-tbl*`

cspc's interval arithmetic (Pass 6) uses `*the-rng-tbl*` and `*the-dcl-tbl*` (initialized by `make-the-tables` in compile6). These are NOT initialized in `cast3c-init-globals!`. However, `make-the-tables` is called inside `compile6!`, so they will be initialized at the right time. **Not a bug.**

### Cellinfo construction — REASONABLE

`cast3c-build-cellinfo` (lines 86-112) constructs the port-definition list that cspc needs. The channel type format `standard.channel.bd(N)` matches cspc's convention for bidirectional channels of width N.

**Potential issue**: The channel type structure (lines 99-109) includes a `(port-definition D ...)` for the data sub-port. This format is specific to cspc's channel model and may need verification against actual cspc cellinfo examples.

### Compilation flow — CORRECT

The main flow (lines 180-236) follows the expected cspc sequence:
1. Extract process info ✓
2. Initialize globals ✓
3. Build cellinfo ✓
4. Convert CHP body via adapter ✓
5. Set `*the-text*` and `text0` ✓
6. Call `compile!` (9 passes) ✓
7. Call `do-m3!` (code generation) ✓

### Missing: `simplify-stmt` before setting `*the-text*`

Line 215: `(set! *the-text* (simplify-stmt full-body))`

This calls `simplify-stmt` which is good — it's what cspc does after loading. But cspc also calls `uniquify-loop-dummies` before compile1. The driver relies on compile1! to do this. **Correct.**

## 4. Hallucinated Function Names

**None found.** All cspc function references in the driver are real:
- `compile!` ✓ (defined in passes.scm)
- `do-m3!` ✓ (defined in codegen-m3.scm)
- `simplify-stmt` ✓ (defined in cspc.scm)
- `make-object-hash-table` ✓ (cspc utility)
- `make-hash-table` ✓ (mscheme built-in)
- `atom-hash` ✓ (mscheme built-in)

**One potential issue**: `convert-port` (line 207) is defined in the adapter, not in cspc. The driver calls it directly, which is correct since the adapter is loaded first.

## 5. Buffer Test Verification

The test files (`test-adapter.py`, `test-cast3c-buffer.py`) exist but I cannot run them (they require mscheme + cast3fe in the environment). Based on code review:

The buffer design (`*[ L?x; R!x ]`) would produce:
- CHP-3: `(loop (seq (recv L x) (send R x)))`
- After adapter: `(do (-1 (sequence (recv (id L) (id x)) (send (id R) (id x)))))`

This is valid cspc format. The `do` with guard `-1` (always true) wrapping a sequence of recv+send is the standard cspc pattern for a blocking loop.

## 6. Overall Assessment

| Category | Verdict |
|----------|---------|
| Architecture | **SOUND** — correct separation of adapter + driver |
| Expression mapping | **COMPLETE** — 23/23 operators correctly mapped |
| Statement mapping | **MOSTLY CORRECT** — 2 issues (var vs var1, local-if for all selections) |
| Type mapping | **CORRECT** — all numeric types properly converted |
| Driver initialization | **CORRECT** — matches cspc's loaddata/switch-proc pattern |
| Hallucinated names | **NONE** — all cspc references are real |
| Phase A readiness | **YES** — the buffer test should compile |

### Priority fixes before Phase B

1. **var → var1**: Change `(var ((decl ...)))` to `(var1 (decl1 ...))` (medium priority)
2. **Selection classification**: Check for probes in guards; use `if`/`nondet-if` instead of always `local-if` (medium priority)
3. **Add `nondet-sel` → `nondet-if`** mapping (low priority)
4. **Verify cellinfo channel type format** against a working cspc example (low priority)
