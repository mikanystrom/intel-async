# Critical Review: cast3c Adapter

Date: April 19, 2026
Reviewer: Agent C
Source: `cast3/cast3c/src/cast3c-adapter.scm` (1050 lines)
Reference: `cast3/contracts/sexp-schema.md` (S-expression contract)

---

## 1. Expression Node Coverage

### S-expression schema expression nodes vs adapter handling:

| Node | Schema Line | Adapter Line | Status |
|------|------------|-------------|--------|
| `(ident "x")` | 381 | 38 | OK |
| `(qualified "I" "n")` | 382 | 42 | OK |
| `(int-lit N)` | 383 | 61 | OK |
| `(hex-lit N)` | 384 | 65 | OK |
| `(bool-lit B)` | 385-386 | 76 | OK |
| `(string-lit "s")` | 387 | 80 | OK |
| `(add e1 e2)` | 390 | 84 | OK |
| `(sub e1 e2)` | 391 | 86 | OK |
| `(mul e1 e2)` | 392 | 88 | OK |
| `(div e1 e2)` | 393 | 90 | OK → `/` |
| `(mod e1 e2)` | 394 | 92 | OK → `%` |
| `(exp e1 e2)` | 395 | 94 | OK → `**` |
| `(eq e1 e2)` | 396 | 100 | OK → `==` |
| `(ne e1 e2)` | 397 | 105 | OK → `!=` |
| `(lt e1 e2)` | 398 | 115 | OK |
| `(gt e1 e2)` | 399 | 110 | OK |
| `(le e1 e2)` | 400 | 125 | OK |
| `(ge e1 e2)` | 401 | 120 | OK |
| `(and e1 e2)` | 402 | 135 | OK → `&` |
| `(or e1 e2)` | 403 | 137 | OK → `|` |
| `(xor e1 e2)` | 404 | 139 | OK → `^` |
| `(lshift e1 e2)` | 405 | 164 | OK → `<<` |
| `(rshift e1 e2)` | 406 | 166 | OK → `>>` |
| `(neg e)` | 409 | 172 | OK |
| `(not e)` | 410 | 170 | OK |
| `(pos e)` | 411 | 174 | OK (identity) |
| `(field-access e "f")` | 414 | 186 | OK → `member-access` |
| `(array-access e i)` | 415 | 192 | OK |
| `(bit-range e hi lo)` | 416 | 179 | OK → `(bits e lo hi)` |
| `(probe e)` | 419 | 198 | OK |
| `(pack e)` | 422 | 254 | OK → `call-intrinsic` |
| `(unpack e)` | 423 | 256 | OK → `call-intrinsic` |
| `(call "f" args)` | 426 | 226 | OK → `apply` |
| `(call-qualified "I" "f" args)` | 427 | 238 | OK |
| `(bitsize T)` | 430 | 282 | OK |
| `(bytesize T)` | 431 | 286 | OK |
| `(first T)` | 432 | 291 | OK |
| `(last T)` | 433 | 295 | OK |
| `(succ e)` | 434 | 299 | OK → `+ 1` |
| `(pred e)` | 435 | 304 | OK → `- 1` |
| `(ord e)` | 436 | 319 | OK (identity) |
| `(val n T)` | 437 | 311 | OK |
| `(rep e T)` | 438 | — | **MISSING** |
| `(abstract e)` | 439 | — | **MISSING** |
| `(decode e T)` | 440 | — | **MISSING** |
| `(anon-array e...)` | 443 | — | **MISSING** |
| `(reduce-add "i" range e)` | 446 | 260 | OK |
| `(reduce-mul "i" range e)` | 447 | — | **MISSING** |
| `(reduce-and "i" range e)` | 448 | 266 | OK |
| `(reduce-or "i" range e)` | 449 | — | **MISSING** |
| `(reduce-xor "i" range e)` | 450 | — | **MISSING** |

**Extra nodes handled (not in schema):**
| Node | Adapter Line | Notes |
|------|-------------|-------|
| `(instantiated ...)` | 49 | qualified_name variant |
| `(inst-qualified ...)` | 54 | generic+member |
| `(bit-and e1 e2)` | 141 | parser alternate name |
| `(bit-or e1 e2)` | 143 | parser alternate name |
| `(bit-xor e1 e2)` | 145 | parser alternate name |
| `(bit-not e)` | 153 | parser alternate name |
| `(|| e1 e2)` | 158 | short-circuit |
| `(&& e1 e2)` | 160 | short-circuit |
| `(recv-expression e)` | 206 | FCSP postfix L? |
| `(peek e)` | 213 | FCSP #L? |
| `(if-expr c t e)` | 218 | conditional expression |
| `(cond-expr c t e)` | 326 | bracketed conditional |
| `(call-lvalue lv args)` | 246 | lvalue call |
| `(floored-div e1 e2)` | 335 | M3-style div |
| `(floored-mod e1 e2)` | 339 | M3-style mod |
| `(b2i e)` | 344 | bool→int |
| `(i2b e)` | 350 | int→bool |
| `(string-conv e base)` | 357 | string conversion |

### Expression Finding Summary

**Missing from adapter (5 schema nodes):**
1. **E1: `(rep e T)`** — representation conversion (abstract → concrete encoding)
2. **E2: `(abstract e)`** — inverse of rep (concrete → abstract)
3. **E3: `(decode e T)`** — raw bits to abstract type
4. **E4: `(anon-array e...)`** — anonymous array literal
5. **E5: `reduce-mul`, `reduce-or`, `reduce-xor`** — 3 of 5 reduce variants

**Finding E6:** The default `else` clause (line 363) silently
converts unknown expression nodes by mapping children:
`(cons (car expr) (map cast3c-convert-expr (cdr expr)))`.
This means unhandled nodes pass through without error but may
produce incorrect cspc code if the operator name doesn't match.

---

## 2. Qualified Name Handling

| Form | Adapter | Status |
|------|---------|--------|
| `(ident "x")` | Line 38 → `(id x)` | OK |
| `(qualified "I" "n")` | Line 42 → `(id I.n)` | OK |
| `(instantiated "G" (actuals ...))` | Line 49 → `(id G)` | OK (actuals dropped — elaborator resolves) |
| `(inst-qualified "G" (actuals ...) "T")` | Line 54 → `(id G.T)` | OK |
| `(field-access e "f")` | Line 186 → `(member-access e f)` | OK |

**Finding Q1:** `inst-qualified` at line 54 uses `(cadddr expr)` for the
member name, but the schema shows it as the 4th element
`(inst-qualified "Gen" (actuals ...) "T")`. The `cadddr` is correct —
car="inst-qualified", cadr="Gen", caddr=(actuals...), cadddr="T". OK.

**No issues found** with qualified name handling.

---

## 3. External Bindings

**Finding EX1:** External bindings (`(external-process (binding ...))`)
are handled in `cast3c-driver.scm`, NOT in the adapter. The adapter's
`cast3c-convert-stmt` has no case for `external-process`. This is
correct by design — the driver detects external processes at the
`cast3c-extract-process` level and routes them to
`cast3c-compile-external-process!` before the adapter ever sees
the body.

**Finding EX2:** External functions/tasks (`func-external`,
`task-external`) are not handled by the adapter either. These
are declaration-level constructs processed during procedure
compilation (cast3c-procedures.scm), not CHP body conversion.

**Status: Correct.** External bindings are handled at the right level.

---

## 4. Mode Isolation

**Finding MI1:** The adapter itself has NO `chp3-mode?` gates.
All conversions apply unconditionally. This is correct because:
- The adapter is loaded only by cast3c (which sets `*language-mode*`
  to `'chp3` in setup.scm)
- The adapter is not shared with cspc
- The adapter converts CHP-3 syntax to cspc format; cspc then
  applies its own mode-gated behavior

**Finding MI2:** `floored-div` and `floored-mod` (lines 335-341)
are passed through to cspc unchanged. cspc's `visit.scm` (line 332)
checks `(chp3-mode?)` and errors if these appear in FCSP mode.
This is the correct isolation pattern — the adapter doesn't need
to gate because cspc gates downstream.

**Finding MI3:** `b2i` and `i2b` (lines 344-351) are CHP-3-only
operations. They are handled by converting to cspc's existing
`choose` and `!=` primitives, which work in both modes. No gating
needed.

**Status: Correct.** Mode isolation is maintained by the architecture
(adapter is cast3c-only) rather than by explicit gates.

---

## 5. Floored Division/Modulo Mapping

**Finding FD1:** `(div e1 e2)` → `(/ e1 e2)` (truncated, FCSP)
and `(mod e1 e2)` → `(% e1 e2)` (truncated, FCSP). These are
the FCSP `/` and `%` operators with toward-zero semantics.

**Finding FD2:** `(floored-div e1 e2)` → `(floored-div e1 e2)` and
`(floored-mod e1 e2)` → `(floored-mod e1 e2)`. These pass through
unchanged to cspc, which has native support (codegen-m3.scm emits
`DIV`/`MOD` for native-width, `DynamicInt.FlooredQuotient`/
`FlooredRemainder` for arbitrary-precision).

**Status: Correct.** Both division models are correctly mapped.

---

## 6. Statement Node Coverage

| Node | Schema | Adapter Line | Status |
|------|--------|-------------|--------|
| `(var-decl "n" T)` | 342 | 801 | OK → `var1` |
| `(var-decl-init "n" T e)` | 343 | 810 | OK → `var1 + assign` |
| `(ghost-var-decl ...)` | 344 | 842 | OK → `skip` (dropped) |
| `(ghost-var-decl-init ...)` | 345 | 844 | OK → `skip` |
| `(assign lv e)` | 346 | 776 | OK (with pack/unpack special cases) |
| `(ghost-assign lv e)` | 347 | 840 | OK → `skip` |
| `(send ch e)` | 348 | 758 | OK |
| `(recv ch lv)` | 349 | 766 | OK |
| `(skip)` | 350 | 836 | OK |
| `(assert e)` | 351 | 856 | OK |
| `(print e)` | 352 | 861 | OK |
| `(seq s1 s2 ...)` | 353 | 683 | OK → `sequence` |
| `(par s1 s2 ...)` | 354 | 687 | OK → `parallel` |
| `(sel (guard ...) ...)` | 355 | 738 | OK → `if` |
| `(loop s)` | 356 | 723 | OK → `do` |
| `(elab-loop ...)` | 357 | 695 | OK → `sequential-loop` |
| `(elab-par-loop ...)` | 358 | 709 | OK → `parallel-loop` |
| `(pragma ...)` | 361 | 848 | OK → `skip` |
| `(block ...)` | 364 | 871 | OK → `sequence` |
| `(method-call ...)` | 367 | — | **MISSING** |
| `(chp-proc-def ...)` | 370 | — | **MISSING** |
| `(chp-task-def ...)` | 371 | — | **MISSING** |
| `(reveal-proc-method ...)` | 374 | — | **MISSING** |
| `(reveal-task-method ...)` | 375 | — | **MISSING** |

**Extra statement nodes handled:**
| Node | Adapter Line | Notes |
|------|-------------|-------|
| `(det-sel ...)` | 743 | same as sel → `if` |
| `(simple-if ...)` | 751 | single guard + else-skip |
| `(recv-discard ...)` | 820 | `Chan?` without target |
| `(post-inc lv)` | 826 | `x++` → `assign x (+ x 1)` |
| `(post-dec lv)` | 831 | `x--` → `assign x (- x 1)` |
| `(abort)` | 852 | |
| `(chp body)` | 866 | CHP block wrapper |
| `(chp-block s)` | 883 | inner CHP block |
| `(call ...)` as stmt | 891 | → `eval (apply ...)` |
| `(call-qualified ...)` as stmt | 891 | → `eval (apply ...)` |
| `(call-lvalue ...)` as stmt | 891 | → `eval (apply ...)` |

### Statement Finding Summary

**Missing from adapter (5 schema nodes):**
1. **S1: `(method-call obj "method" args)`** — M3-style method calls
2. **S2: `(chp-proc-def ...)`** — nested procedure declaration in CHP
3. **S3: `(chp-task-def ...)`** — nested task declaration in CHP
4. **S4: `(reveal-proc-method ...)`** — method reveal
5. **S5: `(reveal-task-method ...)`** — method reveal

These are handled by the cast3c-driver (S2/S3 by cast3c-procedures.scm
and cast3c-tasks.scm respectively). S1/S4/S5 are M3-style method
features that the current cast3c pipeline does not support.

**Finding S6:** The default `else` clause (line 895) wraps unhandled
statements as `(eval (cast3c-convert-expr stmt))`. This silently
converts unknown statement forms to expression evaluations, which
may produce incorrect code without any error.

---

## 7. Type Node Coverage

| Node | Schema | Adapter Line | Status |
|------|--------|-------------|--------|
| `(nat-sugar-type W)` | 277 | 502 | OK |
| `(nat-type lo hi)` | 276 | 531 | OK |
| `(int-type lo hi)` | 278-279 | 543 | OK |
| `(bits-type W)` | 280 | 510 | OK |
| `(sbits-type W)` | 281 | 518 | OK |
| `(bool-type)` | 282 | 554 | OK → `integer 1-bit` |
| `(int-unbounded)` | 283 | 572 | OK |
| `(nat-unbounded)` | 284 | 571 | OK |
| `(named-type "N")` | 285 | 579 | OK (with warning) |
| `(qualified-type "I" "N")` | 286 | 596 | OK (with warning) |
| `(process-type ...)` | 287 | — | N/A (not a data type) |
| `(record-type ...)` | 288 | 630 | OK → `structure` |
| `(enum-type ...)` | 289 | — | **MISSING** |
| `(set-type T)` | 290 | — | **MISSING** |
| `(array-type lo hi T)` | 291 | 646 | OK |
| `(channel-type T)` | 292 | — | N/A (subcells only) |
| `(represents-type ...)` | 293 | — | **MISSING** |
| `(nil-type)` | — | 556 | OK → `integer 0-bit` |
| `(string-type)` | — | 562 | OK → `(string #f)` |
| `(shared-type T)` | — | 567 | OK (unwrap) |
| `(open-array-type T)` | — | — | **MISSING** |
| `(instantiated-type ...)` | — | 609 | OK (with warning) |
| `(inst-type ...)` | — | 619 | OK (with warning) |
| `(int-sugar-type W)` | 279 | — | **MISSING** |

### Type Finding Summary

**Missing from adapter (6 type nodes):**
1. **T1: `(enum-type ...)`** — enums are handled by cast3c-records.scm,
   not the adapter. But if an enum-type reaches cast3c-convert-type,
   it falls through to the default `else ty` which passes it through
   unconverted. This may cause cspc to misinterpret it.
2. **T2: `(set-type T)`** — set types are not compiled
3. **T3: `(represents-type ...)`** — representation types are handled
   by the records subsystem, but no adapter conversion
4. **T4: `(open-array-type T)`** — open arrays
5. **T5: `(int-sugar-type W)`** — signed integer sugar. The adapter
   handles `nat-sugar-type` but not `int-sugar-type`. If one reaches
   the adapter it falls through.
6. **T6: Default `else ty` (line 653)** — unhandled types pass through
   silently. This is a catch-all that hides bugs.

---

## 8. Stale Mappings

**Finding ST1: `branded-type` is handled in types.scm but not in the
adapter.** The schema marks it as "REMOVED" (line 294). Since it has
no adapter mapping, any `branded-type` reaching the adapter would
fall through to the default. Correct behavior (removed feature).

**Finding ST2:** No stale mappings found. All handled nodes correspond
to current parser/schema constructs.

---

## Summary Table

| Category | Total | Handled | Missing | Extra |
|----------|-------|---------|---------|-------|
| Expression nodes | 42 | 37 | 5 | 18 |
| Statement nodes | 20 | 15 | 5 | 11 |
| Type nodes | 16 | 10 | 6 | 5 |
| **Total** | **78** | **62** | **16** | **34** |

The adapter handles 62/78 schema nodes (79.5%), plus 34 extra nodes
from the parser/elaborator that aren't in the schema.

### Severity Classification

**HIGH (will crash or produce wrong code):**
- E1-E3: `rep`, `abstract`, `decode` — representation conversion ops
  will pass through to cspc as unknown operators
- E6/S6: Silent fallthrough for unknown nodes hides bugs

**MEDIUM (feature gap, won't crash):**
- E4: `anon-array` — anonymous array literals
- E5: `reduce-mul`, `reduce-or`, `reduce-xor` — 3 reduction variants
- S1: `method-call` — not supported yet
- T1: `enum-type` falls through without conversion
- T5: `int-sugar-type` falls through without conversion

**LOW (acceptable design choice):**
- S2-S5: Nested proc/task/method handled elsewhere
- T2-T4: Ghost/unsynthesizable types
- T6: Default fallthrough is intentional catch-all

### Priority Fixes

1. Add `enum-type` → `(integer #f #f W ())` where W = ceiling-log2(count)
2. Add `int-sugar-type` → `(integer #f #t W ())` parallel to nat-sugar-type
3. Add `rep`/`abstract`/`decode` → error with clear message
4. Add `reduce-mul`, `reduce-or`, `reduce-xor` parallel to reduce-add
5. Replace silent fallthrough with explicit error + the fallthrough
   (display a warning, then fall through)
