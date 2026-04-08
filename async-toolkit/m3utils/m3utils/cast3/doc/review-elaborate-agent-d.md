# Review: Agent B's Elaboration Libraries and Synthesis Backend

**Reviewer:** Agent D (formal verification)
**Date:** 2026-04-08
**Files reviewed:**
- `cast3/elaborate/src/types.scm`
- `cast3/elaborate/src/env.scm`
- `cast3/elaborate/src/generics.scm`
- `cast3/elaborate/src/elaborate.scm`
- `cast3/elaborate/src/synth-rtl.scm`
- `cast3/tests/synth/Buffer.sv`, `Counter.sv`, `Stage.sv`

---

## Overall Assessment

The elaboration pipeline is thoughtfully designed and follows sound principles.
The M3 substitution model for generics is correctly implemented, the
environment scoping is clean, and the synthesis backend produces readable,
structurally correct SystemVerilog for the simple cases tested.

That said, I found **several bugs** ranging from cosmetic to potentially
hardware-breaking.  Below is a categorized list.

---

## 1. types.scm — Type Operations

### 1.1 BUG: `bitsize` for `int-type` is wrong

```scheme
((int-type? t)
 (let ((lo (range-lo t)) (hi (range-hi t)))
   (if (and (number? lo) (number? hi))
       (ceiling-log2 (+ (- hi lo) 1))    ;; ← WRONG
       #f)))
```

This computes the number of bits needed for the *range width* `hi - lo + 1`,
which is correct for unsigned (nat-type) but **wrong for signed types**.
`int[-128..127]` has range width 256, `ceiling-log2(256) = 8`, which happens
to be correct, but `int[-3..3]` has range width 7, `ceiling-log2(7) = 3`,
which gives 3 bits — but you need 3 bits for the magnitude plus 1 sign bit
(the correct answer for two's complement is `ceiling-log2(max(|lo|, |hi|+1)) + 1`,
or more precisely the minimum width that can represent both endpoints in two's
complement).

For `int[0..5]`, this gives `ceiling-log2(6) = 3` bits, but the value 5
requires `3` unsigned bits and `4` signed bits. Whether this is a bug depends
on whether `int-type` means "two's complement encoding" or "unsigned offset
encoding". **The spec should clarify this.** If int is two's complement (the
common case), the formula is wrong for most asymmetric ranges.

**Impact:** Medium. Gets the right answer for symmetric ranges (most common)
but wrong for asymmetric ones. Will produce wrong bit widths in synthesis.

### 1.2 BUG: `bitsize` for `represents-type` with explicit encoding

```scheme
((and (pair? enc) (eq? (car enc) 'encoding-explicit))
 (let ((pairs (cdr enc)))
   (if (null? pairs) 0
       (let loop ((ps pairs) (mx 0))
         (if (null? ps) (ceiling-log2 (+ mx 1))
             (loop (cdr ps) (max mx (caddar ps))))))))
```

`(caddar ps)` is `(car (cdr (cdr (car ps))))`.  The explicit encoding
in sexp-schema is `("val1" int-value) ("val2" int-value)`, so each
pair is a two-element list `("val" value)`.  `(caddar ps)` would be
`(car (cdr (cdr ("val" value))))` = error (cdr of a number).

The correct accessor is `(cadar ps)` → `(car (cdr (car ps)))` to get the
int-value.  Or more likely `(cdr (car ps))` if the pair structure is
`("val" . value)`.

**Impact:** Crash on any explicit encoding.  Untested path.

### 1.3 CONCERN: `subtype?` for process types checks `(eq? (port-dir sub-p) (port-dir sup-p))`

```scheme
(and sub-p
     (eq? (port-dir sub-p) (port-dir sup-p))  ;; ← direction must match
     (case (port-dir sup-p) ...))
```

This requires ports to have the **same direction** for subtyping to hold.
But process subtyping should allow **any** subtype to be used where a
supertype is expected.  An input port direction match is indeed required
(you can't substitute an output for an input), so this check is correct.
No bug, but worth confirming this is the intended rule.

### 1.4 CONCERN: `type-equal?` for branded types

```scheme
((or (branded-type? a) (branded-type? b))
 #f)  ;; eq? already checked above
```

This is correct: two branded types are equal iff they are `eq?` (identical
objects).  But the comment is the only documentation of this invariant.
If anyone creates two branded types from the same inner type, they will
silently be treated as distinct.  **This is the intended M3 semantics**,
but it relies on branded types being cons'd fresh each time.  If the
type is read from a file (deserializing S-expressions), `eq?` will always
return `#f`, even for the "same" branded type.  **This breaks across
serialization boundaries.**

**Impact:** Low for now (everything is in-process), but will bite when
branded types cross an elaboration/synthesis boundary.

### 1.5 MISSING: `nat-sugar-type` not handled by `bitsize`

`(nat-sugar-type w)` should be resolved to `(nat-type 0 (2^w - 1))` before
reaching `bitsize`.  If a sugar type leaks through to `bitsize`, it returns
`#f` silently.  The code relies on the caller having resolved sugar types
first, but there's no assertion.  Adding a clause for sugar types (or a
loud error) would be safer.

---

## 2. env.scm — Scope and Environment

### 2.1 BUG: `env-bind!` uses `set-cdr!` for replacement

```scheme
(define (env-bind! env name value)
  (let ((existing (assoc name (env-bindings env))))
    (if existing
        (set-cdr! existing value)     ;; ← BUG: set-cdr! on an alist entry
        ...)))
```

An alist entry is `(name . value)`.  `(set-cdr! existing value)` replaces
the cdr, which works for dotted pairs `(name . value)`.  But if the entry
was originally `(cons name value)`, the cdr is already `value`, so this is
fine.  **Not actually a bug**, but fragile — if anyone creates entries as
`(list name value)` instead of `(cons name value)`, this will create a
malformed alist entry `(name value . new-value)`.

Since `env-bind!` always conses with `(cons name value)`, this is internally
consistent.  But `env-lookup` does `(cdr found)` to get the value, so it
relies on the dotted-pair representation.

**Impact:** None currently, but **add a comment** documenting that entries
must be dotted pairs.

### 2.2 MISSING: No import cycle detection

If interface A imports B and B imports A, the environment chain will not
detect this — it will just fail to find the second one during registration.
The code silently ignores missing imports:

```scheme
((import)
 (let ((ir (env-lookup global-env (cadr item))))
   (if ir (env-import! mod-env ir))))  ;; silent no-op if not found
```

**Impact:** Silent failure on circular imports.  Should at least warn.

### 2.3 CONCERN: `env-export!` filters by `(cddr intf-sexp)`

```scheme
(define (env-export! env intf-sexp)
  (let ((decls (filter ... (cddr intf-sexp))))
    ...))
```

This skips elements at positions 0 (tag) and 1 (name) via `cddr`.  But
the interface sexp is `(interface "Name" import ... decl ...)`, so `cddr`
includes import forms.  The filter correctly excludes them via `memq`,
so this works.  But it relies on import forms never having a `car` that
matches the declaration tags.  Safe in practice.

---

## 3. generics.scm — Generic Instantiation

### 3.1 BUG: Memoization key uses raw actuals, not evaluated ones

```scheme
(let* (...
       (key (memo-key gen-name actuals)))   ;; ← raw actuals
  (or (memo-lookup key)
      (let* ((prepared (prepare-actuals formals actuals env))
             ...)))
```

The memo key is built from `actuals` (the raw, unevaluated parameters),
not `prepared` (the resolved values).  If the same generic is instantiated
with `(int-lit 8)` and later with just `8` (after constant folding), the
memo will **miss** and re-instantiate.  Worse, if two different expressions
evaluate to the same value, the memo will produce **two different
instantiations** with different object identities, which matters for branded
types.

**Impact:** Correctness issue for branded types in generic contexts.  For
value-only generics, it's a performance issue (redundant work).

**Fix:** Compute the key from `prepared` (evaluated actuals), not raw actuals.

### 3.2 CONCERN: `sexp-substitute` for qualified-type resolves to the *declaration*, not the type

```scheme
((eq? (car sexp) 'qualified-type)
 (let* ((intf-name (cadr sexp))
        (member-name (caddr sexp))
        (resolved (env-lookup-qualified subst-env intf-name member-name)))
   (if resolved resolved sexp)))
```

If `env-lookup-qualified` returns a `(type-def "T" (record-type ...))`,
the substituted result is the **entire `type-def` form**, not just the type.
This would produce `(type-def "T" (record-type ...))` where a type expression
is expected, which is malformed.

**Impact:** Bug in any generic that uses a qualified type reference like
`Elem.T` where `Elem` is an interface parameter.  The elaborator may
partially compensate by re-resolving in `resolve-type`, but this creates
nested `type-def` wrappers that shouldn't be there.

**Fix:** `sexp-substitute` should extract the type body from type-def/type-opaque
before returning.

### 3.3 MISSING: `param-function` parameters are untested

The code handles `param-function` in `prepare-actuals` (pass-through) and
`env-substitute` (bind directly), but there's no test, and
`env-lookup-local-formal` includes `param-function` in the value-param
category.  Whether function params actually work in a real generic
instantiation is unverified.

---

## 4. elaborate.scm — Elaboration Pipeline

### 4.1 BUG: `elab-loop` range is inclusive but range-expr `(range lo hi)` semantics are unclear

```scheme
((elab-loop)
 ...
 (if (and (number? lo) (number? hi))
     `(seq ,@(let iter ((i lo) (acc '()))
               (if (> i hi) ...)))))
```

The unrolling iterates `i` from `lo` to `hi` inclusive (`> i hi` stops).
But the sexp-schema says `(range lo-expr hi-expr)` without specifying
inclusive/exclusive.  The CHP `<i : N : ...>` notation iterates from `0`
to `N-1` (exclusive upper bound), like the original CSP `<i : N>`.

If the range is meant to be `[lo, hi)` (exclusive hi), this unrolls
**one too many** iterations.  If `[lo, hi]` (inclusive), it's correct.

**Impact:** Off-by-one in every elaboration-time loop, affecting array
sizes, ring topologies, etc.  **Must be clarified in sexp-schema.md.**

### 4.2 BUG: `reduce-*` unrolling has wrong default

```scheme
((reduce-add reduce-mul ...)
 ...
 (if (> i hi) (if acc acc `(int-lit 0))
     ...))
```

For `reduce-mul`, the identity element should be `1`, not `0`.  For
`reduce-and`, it should be all-ones (or `#t`), not `0`.  For `reduce-or`
and `reduce-xor`, `0` is correct.

**Impact:** `reduce-mul` with an empty range returns 0 instead of 1.
`reduce-and` with an empty range returns 0 instead of all-ones.

### 4.3 CONCERN: `module-extends` is a no-op

```scheme
;; === Pass 4: Process extends ===
(for-each
 (lambda (decl)
   (if (and (pair? decl) (eq? (car decl) 'module-extends))
       ;; TODO: extends/replace support
       #f))
 decls)
```

Module extends/replace is unimplemented.  Silently ignored.

### 4.4 CONCERN: `resolve-expr` for `not` (Boolean) conflicts with `not` (bitwise)

```scheme
((not)
 (let ((a (eval-const (cadr expr) env)))
   (if (boolean? a) (not a) `(not ,a))))
```

In CHP, `~x` (bitwise not) and `¬x` (logical not) are distinct, but both
map to the `not` sexp tag.  `eval-const` checks for boolean, but if `a` is
an integer, it passes through as `(not ,a)`.  This means `(not 5)` stays
as `(not 5)` (correct), but `(not #t)` evaluates to `#f` at elaboration
time (also correct).  However, `(not 0)` stays as `(not 0)` even though
semantically it might mean `#t` (if `0` is falsy in CHP).

**Impact:** Minor.  CHP booleans are distinct from integers, so this is
likely correct.  But the shared `not` tag is a design smell.

### 4.5 CONCERN: No type checking during elaboration

The elaborator resolves types and expands generics but does **no type
checking**.  There's no verification that:
- Send/recv channel types match
- Assigned values fit in the target type's range
- Port bindings in subcells are type-compatible
- Process types declared in interfaces match their reveals

All of this is deferred to... nothing.  The synthesis backend silently
generates whatever it's given.

**Impact:** High.  Type errors become silent hardware bugs.

---

## 5. synth-rtl.scm — FSM Synthesis

### 5.1 BUG (HARDWARE): Valid deasserts before transfer on recv

```scheme
;; recv: assert ready, wait for valid, latch data into _n
((eq? (car comm) 'recv)
 ...
 "      " port "_ready = 1'b1;" NL
 "      if (" port "_valid) begin" NL
 "        " var "_n = " port "_data;" NL
 "        state_n = " next ";" NL
 "      end" NL)
```

The generated Buffer.sv shows:
```systemverilog
S0: begin
  L_ready = 1'b1;
  if (L_valid) begin
    x_n = L_data;
    state_n = S1;
  end
end
```

**This is actually correct** for the elastic protocol.  `L_ready` is asserted
unconditionally in state S0, and the data is latched when `L_valid` is also
high.  The transfer completes in that cycle and the FSM advances.

However, **there is a subtle issue**: `L_ready` is deasserted in state S1
(because the default is `L_ready = 1'b0`).  If the sender was asserting
`L_valid` with new data in the same cycle that S0→S1 transition happens,
the sender sees `L_ready` go low on the next clock edge, which is correct
(backpressure).  This is fine.

### 5.2 BUG (HARDWARE): Send data is combinational from `_r`, but state advances in same cycle

```systemverilog
S1: begin
  R_valid = 1'b1;
  R_data = x_r;          // ← combinational read of registered value
  if (R_ready) begin
    state_n = S0;         // ← advance to S0
  end
end
```

When `R_ready` is high, the state advances to S0 in the **same cycle**, and
on the next clock edge, S0's logic runs, asserting `L_ready` and deasserting
`R_valid`.  The **send data `x_r` is stable for exactly one cycle** after
`R_valid` goes high.  This is correct for a registered-output elastic
protocol.

**No bug here**, but the timing is tight — there's zero-cycle data setup
before the valid/ready handshake.  In practice, a physical implementation
would need `R_data` to be stable before `R_valid` asserts, which it is
(both are combinational from `state_r` and `x_r`, which are stable from
the previous clock edge).

### 5.3 BUG (HARDWARE): Counter FSM — selection state has no communication

```systemverilog
S1: begin
  if ((n_r < 99)) begin
    n_n = (n_r + 1);
    state_n = S0;
  end
  else if ((n_r == 99)) begin
    n_n = 0;
    state_n = S0;
  end
end
```

State S1 has **no handshake** — it's a pure compute state that advances
immediately (in one clock cycle) back to S0.  But what if `n_r` is neither
`< 99` nor `== 99`?  That shouldn't happen if `n` is properly bounded, but
**the FSM will stall** if it does (state_n defaults to state_r = S1, no
progress).

More importantly, **the selection guard coverage is not verified**.  If the
CHP has non-exhaustive guards, the synthesized FSM will deadlock.  The
synthesis should either:
1. Verify guard exhaustiveness at synthesis time, or
2. Emit a default arm (e.g., `else state_n = S0;`)

**Impact:** Potential deadlock from non-exhaustive guards.

### 5.4 BUG: `type-width` returns `8` as default for unknown types

```scheme
(else 8)))
```

If the type is unrecognized (e.g., a `named-type` that wasn't resolved,
a `record-type`, an `enum-type`), the width defaults to 8.  This silently
produces wrong bit widths for records, enums, sets, and arrays.

**Impact:** High for any non-trivial data type.  Records will be truncated
to 8 bits.

### 5.5 BUG: `type-width` for `nat-type` with `(max 1 ...)`

```scheme
((and (pair? ty) (eq? (car ty) 'nat-type))
 ...
 (max 1 (ceiling-log2 (+ (- hi lo) 1)))
```

`nat[0..0]` has range width 1, `ceiling-log2(1) = 0`, `max(1, 0) = 1`.
So a single-value type gets 1 bit.  This is debatable — `nat[0..0]` needs
0 bits to encode (there's only one value), but 1 bit is the minimum
synthesizable width.  This is correct for hardware synthesis.

### 5.6 MISSING: No `par` support in synthesis

The FSM extraction handles `seq`, `loop`, `sel`, `send`, `recv`, `assign`,
but **not `par` (parallel composition)**.  If a CHP process uses `par`, the
synthesis will silently skip it.

**Impact:** Silent incorrect synthesis for any process using parallel
composition.  Should error instead of silently dropping statements.

### 5.7 MISSING: No support for `probe` (#Chan)

Channel probes (`#L`) are used in guards to test whether a communication is
possible.  The synthesis ignores them.

### 5.8 MISSING: `ghost-assign`, `ghost-var-decl` silently dropped

Ghost variables and assignments are specification-only and should indeed
be dropped during synthesis.  But there's no explicit handling — they fall
through to the `else` branch and are silently skipped.  Would be cleaner
to handle them explicitly (even if the handling is "skip").

### 5.9 CONCERN: `extract-guard-arm` assumes guards contain only assignments

```scheme
;; (For Phase 1, guard arms contain only assigns, no nested comms.)
(define (extract-guard-arm guard-sexp next-name)
  ...
  (let ((actions (flatten-to-assigns body)))
    `(guard-arm ,cond-expr ,actions)))
```

If a guard arm contains a send or recv (which is legal CHP), it will be
silently dropped.  This is documented as a Phase 1 limitation, but it
should at least emit a warning.

### 5.10 CONCERN: `emit-sv-expr` for `hex-lit` uses `integer-length`

```scheme
((hex-lit)
 (let ((v (cadr expr)))
   (string-append (number->string (integer-length v))
                  "'h" (number->string v))))
```

`integer-length` is not a standard R5RS function.  This will crash on
Scheme implementations that don't provide it (though mscheme may have it).
Also, `(number->string v)` produces a decimal representation, not hex.
A hex literal `0xFF` would be emitted as `8'h255` instead of `8'hFF`.

**Impact:** All hex literals are emitted in decimal with an `'h` prefix.
This is a syntax error in SystemVerilog.

---

## 6. Generated SV Review

### Buffer.sv ✓
Correct.  Two-state FSM (S0=recv, S1=send).  Handshake is clean.
Reset to S0 with `x_r <= '0`.

### Counter.sv — Issues

1. `Count_data` width is `[6:0]` (7 bits).  For `nat[0..99]`,
   `ceiling-log2(100) = 7`, so 7 bits.  Correct.

2. **Reset value of `n_r`**: `n_r <= 0` — this comes from `var-decl-init`
   with init `(int-lit 0)`.  Correct.

3. **Guard exhaustiveness**: The selection covers `n < 99` and `n == 99`.
   Since `n` is `nat[0..99]`, these are exhaustive.  But the synthesis
   doesn't verify this — it relies on the source being correct.

### Stage.sv ✓
Correct.  Same structure as Buffer but with `R_data = (x_r + 1)`.

---

## Summary of Findings

### Must Fix (correctness/hardware bugs)

| # | File | Issue | Impact |
|---|------|-------|--------|
| 1.2 | types.scm | `caddar` wrong accessor for explicit encoding | Crash |
| 4.2 | elaborate.scm | `reduce-mul`/`reduce-and` wrong identity | Wrong constant |
| 5.4 | synth-rtl.scm | `type-width` defaults to 8 for unknown types | Silent truncation |
| 5.10| synth-rtl.scm | `hex-lit` emits decimal with `'h` prefix | SV syntax error |

### Should Fix (semantic correctness)

| # | File | Issue | Impact |
|---|------|-------|--------|
| 1.1 | types.scm | `bitsize` for `int-type` wrong for asymmetric ranges | Wrong width |
| 3.1 | generics.scm | Memo key uses raw actuals, not evaluated | Redundant work, branded type issues |
| 3.2 | generics.scm | `sexp-substitute` returns type-def wrappers | Malformed types in generics |
| 4.1 | elaborate.scm | Range inclusive/exclusive unclear | Off-by-one in loops |
| 5.3 | synth-rtl.scm | Non-exhaustive guards can deadlock FSM | Potential deadlock |
| 5.6 | synth-rtl.scm | `par` silently dropped | Incorrect synthesis |

### Should Clarify / Add

| # | File | Issue |
|---|------|-------|
| 1.4 | types.scm | Document branded-type identity semantics |
| 2.2 | env.scm | Warn on missing imports instead of silent skip |
| 4.5 | elaborate.scm | No type checking anywhere |
| 5.7 | synth-rtl.scm | No probe support |
| 5.9 | synth-rtl.scm | Warn when guard arms contain unsupported forms |

---

## Recommendation

The elaboration pipeline is a solid foundation, but it needs:
1. **Fix the four must-fix bugs** before any synthesis output is trusted.
2. **Add type checking** — even a minimal pass that verifies send/recv
   type compatibility and port binding types would catch many errors.
3. **Clarify range semantics** in sexp-schema.md — inclusive vs. exclusive
   upper bound.
4. **Add synthesis warnings** for unsupported constructs (`par`, probes,
   nested comms in guards) instead of silent drops.

The FSM generation pattern is clean and correct for the supported subset.
The `_r`/`_n` register-next coding style is industry-standard and avoids
common pitfalls like latches or combinational loops.  **No combinational
loops detected** in any generated SV.  **Reset handling is correct** (async
active-low reset with proper initialization).
