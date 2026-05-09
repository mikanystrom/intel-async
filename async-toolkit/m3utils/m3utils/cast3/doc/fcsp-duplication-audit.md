# FCSP Duplication Audit — May 9, 2026

**Question:** Does the CHP-3 pipeline reimplement anything that
cspc already handles for FCSP?

**Method:** For each function in cast3c-lower.scm, cast3-to-csp.scm,
cast3c-driver.scm, and cast3c-records.scm, compare against cspc's
convert.scm, fold-constants.scm, inline.scm, handle-assign.scm,
vars.scm, type.scm, expr.scm, comms.scm, sensitivity.scm, and
codegen-m3.scm.

---

## 1. Expression Operators

### cspc handles natively (convert.scm lines 205-313):
`+ - * / % ** == != < > >= <= & && | || ^ << >> not - (unary neg)`

All as direct S-expression tags: `(+ a b)`, `(- a b)`, etc.

### CHP-3 pipeline:
**cast3-to-csp.scm (lines 344-384)** renames elaborator tags to
cspc tags:
`add→+`, `sub→-`, `mul→*`, `div→/`, `mod→%`, `exp→**`,
`eq→==`, `ne→!=`, `lt→<`, `gt→>`, `le→<=`, `ge→>=`,
`and→&`, `or→|`, `xor→^`, `lshift→<<`, `rshift→>>`,
`neg→-`, `not→not`, `pos→(identity)`

**cast3c-lower.scm:** Does NOT touch arithmetic/comparison/logical/
bitwise operators. The default `(else (map chp3-lower-expr expr))`
clause passes them through unchanged.

**Finding: NO DUPLICATION.** The cast3-to-csp.scm rename pass is
a format translation (elaborator tags → cspc tags), not a
reimplementation. After renaming, cspc handles these operators
natively. The lowering pass correctly does not touch them.

---

## 2. Statement Types

### cspc handles natively (convert.scm lines 41-195):
`sequence`, `parallel`, `assign`, `assign-operate`, `loop`,
`sequential-loop`, `parallel-loop`, `increment`, `decrement`,
`var`, `var1`, `structure-decl`, `recv`, `send`, `do`, `if`,
`nondet-if`, `nondet-do`, `eval`, `procedure-skeleton`

### CHP-3 pipeline:
**cast3-to-csp.scm** handles:
`sequence`, `par→parallel`, `send`, `recv`, `assign`, `var1`,
`nondet-if`, `if`, `loop→do`, `skip`, `ghost-*→skip`, `assert`,
`print`, `elab-loop→sequential-loop`, `elab-par-loop→parallel-loop`

**cast3c-lower.scm** handles:
`post-inc→increment`, `post-dec→decrement`, `assign` (with special
cases for unpack/pack/abstract), `var1` (with type conversion),
`repl-sel/repl-if→if` (replicated guard expansion),
`if`/`nondet-if` (replicated guard check), `do`/`nondet-do`/`loop`
(CHP-3 format → cspc guard-pair format), `sequential-loop`,
`parallel-loop`, `send`, `recv`, `eval`, `discard-assign→eval`,
`recv-discard→recv`, `skip`, `block→sequence`, `call→eval`,
`ghost-*→skip`, `procedure-skeleton/func-def/type-def/const-def→skip`

**Findings:**

| Construct | CHP-3 Code | cspc Code | Duplication? |
|-----------|-----------|-----------|-------------|
| `sequence`/`parallel` | Recurse and pass through | `convert.scm` handles | **NO** — format is identical |
| `assign` | Lower RHS expressions, special-case pack/unpack | `convert.scm` handles basic assign | **NO** — CHP-3 has pack/unpack that FCSP lacks |
| `send`/`recv` | Lower expressions | `convert.scm` handles | **NO** — format is identical |
| `var1` | Convert type via `convert-type-to-csp`, register repr types | `convert.scm` handles | **PARTIAL** — see §4 below |
| `increment`/`decrement` | `post-inc→increment`, `post-dec→decrement` | `convert.scm` desugars `increment→assign-operate` | **NO** — tag rename, cspc handles rest |
| `if`/`nondet-if` | Expand replicated guards, lower sub-expressions | `convert.scm` handles fixed guards | **NO** — replicated guards are CHP-3 specific |
| `do`/`loop` | CHP-3 `(loop body)` → cspc `(do (#t body))` or `(do guards...)` | `convert.scm` handles `(do guards...)` | **NO** — format translation, not reimplementation |
| `sequential-loop`/`parallel-loop` | Lower expressions, string→symbol idx | `convert.scm` handles | **NO** — format normalization |
| `eval` | Lower expression | `convert.scm` handles | **NO** — format identical |
| `skip` | Pass through | `convert.scm` handles | **NO** |
| `ghost-*` | Strip to skip | N/A (FCSP has no ghosts) | **NO** — CHP-3 specific |
| `block` | Flatten to sequence | N/A (FCSP has no M3-style blocks) | **NO** — CHP-3 specific |

---

## 3. Type Handling

### cspc handles natively (convert.scm lines 343-383):
`integer`, `boolean`, `string`, `node`, `node-array`, `structure`,
`array`, `channeltype`

### CHP-3 pipeline:
**convert-type-to-csp** (cast3-to-csp.scm lines 464-671) translates
CHP-3/parser type formats to cspc's `(integer ...)`, `(boolean ...)`,
`(structure ...)`, `(array ...)` format.

Input tags handled: `nat-sugar-type`, `int-sugar-type`, `bits-type`,
`sbits-type`, `nat-type`, `int-type`, `bool-type`, `integer`,
`boolean`, `string`, `void-type`, `shared-type`, `named-type`, `id`,
`nil-type`, `record-type`, `array-type`, `enum-type`, `set-type`,
`represents-type`, `port-type`, `channel-type`

**Finding: NO DUPLICATION.** This is a format translation from
CHP-3/parser type representations to cspc's internal format. The
parser emits `(nat-sugar-type 8)` but cspc expects `(integer #f #f 8 ())`.
The conversion is necessary and correct — cspc does not know about
CHP-3 type syntax.

**CONCERN:** `convert-type-to-csp` is 208 lines and handles BOTH
parser format AND elaborator format types in the same function.
This suggests incomplete normalization upstream — the elaborator
should normalize all types to a single internal format before
this function runs.

---

## 4. Variable Declarations

### cspc handles natively:
`convert-var1-stmt` in convert.scm creates `CspAst.DeclarationStmt`
from `(var1 (decl1 (id SYM) TYPE INIT))`.

### CHP-3 pipeline:
**cast3c-lower.scm line 602-607:** Calls `convert-type-to-csp` on
the type before passing to cspc. Also calls
`chp3-register-var-repr-type!` to track represents-type info.

**Finding: BORDERLINE.** The lowering pass converts the type inside
var1 before cspc sees it. cspc's convert.scm then converts the
(already-converted) type again. This is NOT harmful because
`convert-type-to-csp` is idempotent on cspc-format types — if the
type is already `(integer ...)`, it passes through the `((integer) ...)`
case unchanged.

However, the TYPE CONVERSION SHOULD HAPPEN IN ONE PLACE. Currently
it happens in cast3c-lower.scm (for var1), in cast3c-driver.scm
(for formals, returns), and in cast3c-records.scm (for record
fields). Then cspc converts again. The fix: normalize ALL types
once in cast3-to-csp.scm before the lowering pass, and remove
the scattered convert-type-to-csp calls.

---

## 5. Guard/Selection Handling

### cspc handles natively (convert.scm lines 156-181):
`(do guard-pair ...)`, `(if guard-pair ...)`, `(nondet-if ...)`,
`(nondet-do ...)` where each guard-pair is `(EXPR BODY)`.

cspc expects guards as bare pairs. cspc does NOT handle:
- Replicated guards (`repl-sel`, `repl-if`, `repl-det-guard`)
- Runtime replicated guards (non-constant bounds)
- `else` guards (convert.scm has no `else` handling)

### CHP-3 pipeline:
**cast3c-lower.scm** expands replicated guards and handles `else`.
Then passes guard pairs to cspc.

**Finding: NO DUPLICATION.** Replicated guard expansion and
`else`-guard handling are CHP-3-specific. cspc does not have these
concepts. The lowering pass correctly expands them to the guard-pair
format cspc expects.

**CONCERN:** `nondet-if` in cast3c-lower.scm (line 627-633) is
converted to `(if ...)` — it loses the nondeterminism annotation.
cspc's convert.scm handles `nondet-if` natively
(`CspAst.NondetSelectionStmt`). The lowering should preserve
`nondet-if` and let cspc distinguish deterministic from
nondeterministic selection.

---

## 6. Loop Handling

### cspc handles natively (convert.scm lines 92-116):
`(loop idx range sep-id stmt)` — FCSP format with separator ID
`(sequential-loop idx range stmt)`, `(parallel-loop idx range stmt)`
`(do guard-pair ...)` — repetition (while-do)

### CHP-3 pipeline:
**cast3-to-csp.scm lines 240-258:** Converts CHP-3 `(loop body)`
to cspc `(do ...)` format by extracting guard pairs from inner
`if`/`nondet-if`, or wrapping in `(#t body)` for infinite loops.

**cast3c-lower.scm lines 642-667:** Also converts `do`/`nondet-do`/
`loop` to `(do ...)` format.

**Finding: POTENTIAL DUPLICATION.** Both cast3-to-csp.scm AND
cast3c-lower.scm handle `loop→do` conversion. If cast3-to-csp.scm
runs first and converts `loop` to `do`, then cast3c-lower.scm
also handles `do`. The `loop` case in cast3c-lower.scm is only
reached if cast3-to-csp.scm did NOT convert it — which means the
code paths are redundant but not conflicting. However, having the
same logic in two places is a maintenance risk.

**Fix:** Remove `loop` handling from one of the two files. Since
cast3-to-csp.scm runs before cast3c-lower.scm, and it already
converts `loop→do`, the `loop` case in cast3c-lower.scm (inside
the `memq '(do nondet-do loop)` check) should be unreachable for
the `loop` tag. Verify and remove if confirmed dead.

---

## 7. Send/Recv

### cspc handles natively:
`convert.scm` lines 148-154: `(send port value)`, `(recv port var)`
`comms.scm`: Sensitivity analysis for channel operations.

### CHP-3 pipeline:
**cast3c-lower.scm lines 670-685:**
- `send` → recurse into sub-expressions
- `recv` → recurse into sub-expressions
- `recv-discard` → `(recv port (id _discard))` — CHP-3 specific
- `discard-assign` → `(eval expr)` — CHP-3 specific

**Finding: NO DUPLICATION.** The lowering pass only recurses into
send/recv expressions. It does not reimplement send/recv handling.
`recv-discard` is a CHP-3-specific tag (FCSP does not have discard
receive syntax). The conversion to `(recv port (id _discard))` is
correct — it introduces a dummy variable that cspc handles normally.

---

## 8. Function/Procedure Calls

### cspc handles natively:
`inline.scm`: Inlines function bodies via `*the-func-tbl*`. Handles
`apply`, `proc-call`, and `call-intrinsic` tags.
`fold-constants.scm`: Folds constant function results.
`sensitivity.scm`: Tracks channel sensitivity through calls.
`type.scm`: Derives return types for `apply` and `proc-call`.

### CHP-3 pipeline:
**cast3c-lower.scm lines 264-320:** Routes calls through proc-tbl:
- `call` builtins (b2i, i2b, ord, val, succ, pred) → `call-intrinsic`
- `call` to proc-tbl entry → `proc-call`
- `call` to func-tbl entry → `apply`
- `apply` to proc-tbl entry → `proc-call`

**Finding: NO DUPLICATION for routing.** The proc-tbl dispatch
(proc-call vs apply) is CHP-3-specific — FCSP does not have
`proc-call`. cspc's `inline.scm` was extended to handle `proc-call`
correctly (pass through, never inline).

**CONCERN — succ/pred/ord handling conflict:**
- `cast3-to-csp.scm` (lines 420-422): `succ→(+ x 1)`, `pred→(- x 1)`, `ord→identity`
- `cast3c-lower.scm` (lines 343-360): `succ→(call-intrinsic 'succ x)`, `pred→(call-intrinsic 'pred x)`, `ord→(call-intrinsic 'ord x)`

These are CONFLICTING approaches. If `cast3-to-csp.scm` runs first,
`succ` becomes `(+ x 1)` and the lowering pass never sees it. If
the lowering pass sees `succ`, it wraps it in `call-intrinsic`.
The `call-intrinsic` approach is correct for enum types (where
succ/pred must respect encoding); the inline approach is correct
only for integers. Currently both paths exist — which runs depends
on whether the elaborator has already resolved `succ` or not.

**Fix:** Remove the `succ`/`pred`/`ord` cases from cast3-to-csp.scm.
The lowering pass should be the authority. For ordinal enums,
`(call-intrinsic 'succ x)` is correct; for integers, codegen
handles `succ` as `+1`. Inlining `succ→(+1)` in cast3-to-csp.scm
bypasses enum encoding logic.

---

## 9. Additional Findings

### 9a. `not` operator classification (expr.scm)

`not` was moved from `*boolean-ops*` to `*polymorphic-ops*` to
support CHP-3 bitwise `not` on integers. However, this changes
FCSP behavior where `not` is always boolean. The classification
should be gated on `(chp3-mode?)`, or `not` should remain in
`*boolean-ops*` and CHP-3 bitwise-not should use `~` instead.

**Impact:** FCSP programs using `not` in integer contexts may get
different type inference than before.

### 9b. `reduce-add`/`reduce-and` in cast3-to-csp.scm

Lines 425-437 convert `reduce-add`, `reduce-mul`, `reduce-and`,
`reduce-or`, `reduce-xor` to `loop-expression`. This conversion
is correct and does NOT duplicate cspc — cspc handles
`loop-expression` natively (convert.scm line 278-283).

### 9c. Default `else` clauses

Both `chp3-lower-expr` (line 469) and `convert-expr-to-csp`
(line 440) have `else` clauses that do real work: recursive
lowering of unknown nodes. Per coding-practices.tex, these should
be `(error ...)` clauses. Unknown expression tags pass through
silently, which means if a CHP-3-specific tag leaks past the
lowering, cspc will crash later with an unhelpful error from
`convert-expr` (line 315: `"unknown keyword"`).

### 9d. `member-access` for record fields

cspc's convert.scm (line 257-260) handles `member-access` natively
via `CspAst.MemberAccessExpr`. The lowering pass (cast3c-lower.scm
lines 242-261) ALSO handles `member-access` — but for a different
purpose: resolving enum/constant member-access to integers.
After resolution, remaining `member-access` nodes (for record
field access) pass through to cspc unchanged. This is NOT
duplication — the lowering handles the CHP-3-specific semantics
(enum constants), and cspc handles the FCSP semantics (record fields).

---

## Summary

| Area | Duplicated? | Action |
|------|------------|--------|
| Arithmetic/comparison/bitwise operators | **NO** | None needed |
| Statement types (assign, send, recv, etc.) | **NO** | None needed |
| Type conversion | **NO** (format translation) | Consider single-point normalization |
| Variable declarations | **BORDERLINE** | Normalize types once upstream |
| Guard/selection | **NO** | Fix: preserve nondet-if tag (§5) |
| Loop handling | **YES** — loop→do in two places | Remove `loop` from cast3c-lower.scm if dead |
| Send/recv | **NO** | None needed |
| Function calls | **NO** for routing | Fix: succ/pred/ord conflict (§8) |
| `not` classification | **SIDE EFFECT** | Gate on (chp3-mode?) |

### Items requiring action (ordered by urgency):

1. **succ/pred/ord conflict (§8):** Remove from cast3-to-csp.scm.
   Lowering pass is the authority. Inlining `succ→(+1)` bypasses
   enum encoding.

2. **nondet-if lost (§5):** cast3c-lower.scm converts `nondet-if`
   to `if`, losing nondeterminism annotation. cspc distinguishes
   these. Preserve the tag.

3. **`not` classification (§9a):** Gate on `(chp3-mode?)` or use
   `~` for CHP-3 bitwise-not.

4. **loop→do duplication (§6):** Verify `loop` tag is dead in
   cast3c-lower.scm; remove if confirmed.

5. **Type conversion scatter (§4):** Currently called in 4 files.
   Should be one normalization point.

6. **Default else clauses (§9c):** Both lowering and conversion
   have catch-all `else` doing real work. Should error on
   unknown tags.
