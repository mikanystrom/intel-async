# cast3c Phase A1 — S-Expression Adapter Report

**Date**: April 15, 2026
**Author**: Agent D
**Files**: `cast3/elaborate/src/cast3c-adapter.scm`, `cast3/elaborate/src/test-adapter.py`

## Overview

The adapter converts CHP-3's elaborated flat-design S-expressions into
cspc's internal format so that cspc's 9-pass compilation pipeline can
process CHP-3 designs.

## Node Tag Mapping

### Statements

| CHP-3 | cspc | Notes |
|-------|------|-------|
| `(seq s1 s2 ...)` | `(sequence s1' s2' ...)` | Direct rename |
| `(par s1 s2 ...)` | `(parallel s1' s2' ...)` | Direct rename |
| `(loop body)` | `(do (-1 body'))` | `*[body]` → always-true do-loop |
| `(loop (sel ...))` | `(do (g1 s1) (g2 s2))` | `*[g1→s1:g2→s2]` → guarded do |
| `(sel (guard g s) ...)` | `(local-if (g' s') ...)` | Deterministic selection |
| `(det-sel ...)` | `(local-if ...)` | Same as sel |
| `(send port val)` | `(send port' val')` | Same tag, convert children |
| `(recv port var)` | `(recv port' var')` | Same tag, convert children |
| `(assign lhs rhs)` | `(assign lhs' rhs')` | Same tag, convert children |
| `(var-decl "x" type)` | `(var ((decl (id x) type' none ())))` | String name → symbol, wrap in decl |
| `(var-decl-init "x" type val)` | `(var ((decl (id x) type' none val')))` | Same + init value |
| `(skip)` | `skip` | Atom, not list |
| `(ghost-assign ...)` | `skip` | Ghost state dropped |
| `(ghost-var-decl ...)` | `skip` | Ghost state dropped |
| `(print expr)` | `(eval (apply (id print) expr'))` | Intrinsic call |
| `(assert expr)` | `(eval (apply (id assert) expr'))` | Intrinsic call |
| `(call "f" args...)` | `(eval (apply (id f) args'...))` | Function call as stmt |
| `(chp body)` | `body'` | Wrapper stripped |
| `(block ...)` | `(sequence decls... body...)` | Flattened |

### Expressions

| CHP-3 | cspc | Notes |
|-------|------|-------|
| `(ident "x")` | `(id x)` | String → symbol |
| `(qualified "M" "n")` | `(id M.n)` | Dotted symbol |
| `(int-lit N)` | `N` | Raw number |
| `(bool-lit #t)` | `#t` | Pass through |
| `(add a b)` | `(+ a' b')` | Named → symbolic |
| `(sub a b)` | `(- a' b')` | |
| `(mul a b)` | `(* a' b')` | |
| `(div a b)` | `(/ a' b')` | |
| `(mod a b)` | `(% a' b')` | |
| `(exp a b)` | `(** a' b')` | |
| `(eq a b)` | `(== a' b')` | |
| `(ne a b)` | `(!= a' b')` | |
| `(gt a b)` | `(> a' b')` | |
| `(lt a b)` | `(< a' b')` | |
| `(ge a b)` | `(>= a' b')` | |
| `(le a b)` | `(<= a' b')` | |
| `(and a b)` | `(& a' b')` | Bitwise AND |
| `(or a b)` | `(\| a' b')` | Bitwise OR |
| `(xor a b)` | `(^ a' b')` | |
| `(lshift a b)` | `(<< a' b')` | |
| `(rshift a b)` | `(>> a' b')` | |
| `(not a)` | `(not a')` | Same tag |
| `(neg a)` | `(- a')` | Unary minus |
| `(bit-range e hi lo)` | `(bits e' lo' hi')` | Reversed order |
| `(field-access e "f")` | `(member-access e' f)` | String → symbol |
| `(array-access e i)` | `(array-access e' i')` | Same tag |
| `(probe p)` | `(probe p')` | Same tag |
| `(if-expr c t e)` | `(apply (id choose) c' t' e')` | Ternary → intrinsic |
| `(call "f" args...)` | `(apply (id f) args'...)` | Function call |
| `(pack e)` | `(apply (id pack) e')` | Intrinsic call |
| `(unpack e)` | `(apply (id unpack) e')` | Intrinsic call |

### Types

| CHP-3 | cspc | Notes |
|-------|------|-------|
| `(nat-sugar-type (int-lit N))` | `(integer #f #f N (0 2^N-1))` | Unsigned, full range |
| `(bits-type (int-lit N))` | `(integer #f #f N (0 2^N-1))` | Same as nat-sugar |
| `(sbits-type (int-lit N))` | `(integer #f #t N (-2^(N-1) 2^(N-1)-1))` | Signed |
| `(nat-type lo hi)` | `(integer #f #f W (lo hi))` | Width from range |
| `(int-type lo hi)` | `(integer #f #t W (lo hi))` | Signed |
| `(bool-type)` | `boolean` | Atom |
| `(nat-unbounded)` | `(integer #f #f () ())` | Infinite precision |
| `(int-unbounded)` | `(integer #f #t () ())` | Infinite precision |
| `(named-type "X")` | `(integer #f #f () ())` | Resolved by elaborator |
| `(record-type (field ...))` | `(structure ...)` | Record → struct |

### Guards

| CHP-3 | cspc | Notes |
|-------|------|-------|
| `(guard cond body)` | `(cond' body')` | Bare pair |
| `(else-guard body)` | `(else body')` | else keyword |

## Test Results

4/4 tests pass.  All CHP-3 node tags converted to cspc equivalents.

| File | CHP-3 Tags | cspc Tags | Status |
|------|-----------|-----------|--------|
| buffer.cast3 | seq, loop, var-decl, recv, send, ident, nat-sugar-type, int-lit | sequence, do, var, recv, send, id, integer, decl | PASS |
| gcd.cast3 | seq, loop, sel, guard, var-decl, recv, send, assign, ident, ne, gt, sub, nat-sugar-type, int-lit | sequence, do, local-if, var, recv, send, assign, id, !=, >, -, integer, decl | PASS |
| counter_bits.cast3 | seq, loop, var-decl, assign, send, ident, add, bits-type, int-lit | sequence, do, var, assign, send, id, +, integer, decl | PASS |
| buf_pipeline.cast3 | seq, send, ident, int-lit | sequence, send, id, integer, decl, var | PASS |

## Key Design Decisions

1. **`loop` → `do`**: CHP-3's `*[body]` maps to cspc's `(do (-1 body))`
   (always-true guard).  When the loop body is a `sel`, the guards
   are lifted directly into the `do`: `*[g→s]` → `(do (g s))`.

2. **`sel` → `local-if`**: CHP-3's deterministic selection maps to
   cspc's `local-if` (non-blocking, evaluated at runtime).  This is
   correct for guards that don't probe channels.  For waiting
   selections (guards that probe), a future pass would convert to
   cspc's `if` or `waiting-if`.

3. **Ghost state dropped**: Ghost variables and assignments are
   converted to `skip`.  The compiler never sees ghost state.

4. **Identifiers**: CHP-3 uses strings (`"x"`); cspc uses symbols
   (`x`).  The adapter converts via `string->symbol`.

5. **Integer literals**: CHP-3 wraps in `(int-lit N)`; cspc uses
   bare numbers.  The adapter unwraps.

6. **Bit-range order**: CHP-3 uses `(bit-range expr hi lo)`;
   cspc uses `(bits expr lo hi)`.  Arguments are reordered.

## What the Adapter Does NOT Handle (Future Work)

1. **Procedures**: CHP-3 procedures compile to M3 PROCEDURE
   declarations.  cspc has no equivalent — this is genuinely new
   code (Phase B).

2. **Records/pack/unpack**: Currently converted to intrinsic calls.
   Phase D will add proper struct handling via cspc's pack.scm.

3. **Waiting selections**: Guards that probe channels need
   conversion to cspc's `waiting-if` format (Phase C).

4. **Multi-file topology**: The flat-design → cspc topology
   generation (replacing .sys files) is Phase A2.

5. **Enum types**: Not yet mapped to cspc's integer constants.

6. **Type checking**: The adapter converts types syntactically but
   does not validate that operations match their declared types.
   cspc's Pass 6 (type inference) handles this.
