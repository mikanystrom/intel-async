# Interpreter vs Compiler Delta Inventory

Comprehensive comparison of what the CHP-3 interpreter (`interp.scm`)
supports vs what the compiler pipeline (`cast3c-adapter.scm` → cspc →
`codegen-m3.scm`) supports.

**Date:** April 26, 2026

## Summary

| Category | Interpreter | Compiler | Delta |
|----------|:-----------:|:--------:|:-----:|
| Expression types | 71 | 65+ | ~equal |
| Statement types | 31 | 23 | interp ahead |
| Built-in functions | 30+ | 12 | interp ahead |
| Types | full | full | equal |
| Multi-process | YES | YES | equal |
| Ghost state | YES | dropped | by design |

## Detailed Delta Table

### Expressions

| Facility | Interp | Compiler | Notes |
|----------|:------:|:--------:|-------|
| int-lit, hex-lit | YES | YES | |
| bool-lit | YES | YES | Compiler converts to 0/1 |
| string-lit | YES | YES | |
| ident | YES | YES | |
| qualified (Mod.name) | YES | YES | |
| field-access (x.f) | YES | YES | |
| array-access (a[i]) | YES | YES | |
| add, sub, mul | YES | YES | |
| div (truncated) | YES | YES | |
| mod (truncated) | YES | YES | |
| exp (**) | YES | YES | |
| floored-div | NO | YES | **Delta:** compiler only. Fix: add to interp eval-expr |
| floored-mod | NO | YES | **Delta:** compiler only. Fix: add to interp eval-expr |
| eq, ne, lt, gt, le, ge | YES | YES | |
| bit-and (&) | YES | YES | |
| bit-or (\|) | YES | YES | |
| bit-xor (^) | YES | YES | |
| bit-not (~) | YES | YES | |
| lshift (<<) | YES | YES | |
| rshift (>>) | YES | YES | |
| && (short-circuit) | YES | YES | |
| \|\| (short-circuit) | YES | YES | |
| not (logical) | YES | YES | |
| neg (unary -) | YES | YES | |
| bit-range {hi:lo} | YES | YES | |
| probe (#chan) | YES | YES | |
| recv-expression (Port?) | YES | YES | |
| peek (#Port?) | YES | YES | Interpreter: limited. Compiler: full |
| cond-expr (? : ) | YES | YES | |
| call (proc call) | YES | YES | |
| call-qualified | YES | YES | |
| pack | YES | YES | Interp: alist→bits. Compiler: call-intrinsic |
| unpack | YES | YES | Interp: bits→alist. Compiler: call-intrinsic |
| bitsize | YES | YES | |
| bytesize | YES | YES | |
| first, last | YES | YES | Interp returns 0. Compiler resolves from type |
| succ, pred | YES | YES | |
| ord, val | YES | YES | Both treat as identity |
| rep, abstract, decode | YES | YES | Both treat as identity |
| reduce-add/mul/and/or/xor | YES | YES | Compiler: loop-expression |
| set-member | YES | YES | Compiler: equality disjunction or bitmask |
| set-literal | YES | YES | |
| nondet | YES | YES | Both default to 0 |
| record-constructor (named) | YES | NO | **Delta:** interp only. Fix: add to adapter |
| record-constructor (positional) | YES | NO | **Delta:** interp only. Fix: add to adapter |
| array-constructor | YES | NO | **Delta:** interp only. Fix: add to adapter |
| post-inc, post-dec | YES | YES | |
| string-conv | NO | YES | **Delta:** compiler only. Acceptable |
| enum-lit | YES | NO | Interp handles; compiler resolves at elaboration |
| none, some | YES | YES | Ghost types; compiler drops |

### Statements

| Facility | Interp | Compiler | Notes |
|----------|:------:|:--------:|-------|
| seq | YES | YES | |
| par | YES | YES | Interp: mini-scheduler. Compiler: parallel keyword |
| skip | YES | YES | |
| send | YES | YES | |
| recv | YES | YES | |
| recv-discard | YES | YES | |
| assign | YES | YES | |
| var-decl | YES | YES | |
| var-decl-init | YES | YES | |
| var-decl-infer | YES | NO | **Delta:** interp only. Acceptable (elaborator resolves) |
| loop (*[]) | YES | YES | |
| sel / det-sel | YES | YES | |
| simple-if | YES | YES | |
| repl-det-sel | YES | YES | Both unroll at compile/interp time |
| repl-nondet-sel | YES | YES | |
| elab-loop | YES | YES | |
| elab-par-loop | YES | YES | |
| counted-loop | YES | YES | Compiler: sequential-loop |
| print | YES | YES | Compiler: CspIntrinsics.print |
| assert | YES | YES | Compiler: CspIntrinsics.assert |
| abort | YES | YES | |
| ghost-assign | YES | dropped | By design: ghost not compiled |
| ghost-var-decl | YES | dropped | By design |
| chp-block | YES | YES | |
| block | YES | YES | |
| chp-proc-def | YES | NO | **Delta:** interp only. Compiler uses inline pass |
| chp-task-def | YES | NO | **Delta:** interp only. Compiler uses inline pass |
| method-call | YES | partial | Interp: dispatches. Compiler: requires explicit resolution |

### Built-in Functions

| Function | Interp | Compiler | Notes |
|----------|:------:|:--------:|-------|
| print(x) | YES | YES | |
| assert(x) | YES | YES | |
| pack(rec) | YES | YES | Different implementation paths |
| unpack(bits, type) | YES | YES | Different implementation paths |
| b2i(bool) | YES | YES | Both identity/conversion |
| i2b(int) | YES | YES | |
| ord(enum) | YES | YES | Identity |
| val(int, type) | YES | YES | Identity |
| min(a,b) | YES | NO | **Delta.** Fix: add to adapter as (choose (< a b) a b) |
| max(a,b) | YES | NO | **Delta.** Fix: add to adapter as (choose (> a b) a b) |
| abs(x) | YES | NO | **Delta.** Fix: add to adapter |
| log2(x) | YES | NO | **Delta.** Fix: evaluate at compile time |
| random(bits) | YES | NO | **Acceptable delta:** simulation-only |
| simtime() | YES | YES | |
| walltime() | YES | YES | |
| time() | YES | NO | **Delta.** Alias for simtime(); trivial to add |
| readHexInts(file) | NO | NO | Neither supports; hex loaded externally |
| append, len, concat | YES | NO | Ghost-only; not compiled by design |
| seq_empty, member, card | YES | NO | Ghost-only |
| map_empty, map_put, map_get | YES | NO | Ghost-only |
| set_empty, set_insert | YES | NO | Ghost-only |
| unwrap, is_some, is_none | YES | NO | Ghost-only |

### Types

| Type | Interp | Compiler | Notes |
|------|:------:|:--------:|-------|
| nat[N] | YES | YES | |
| bits[N] | YES | YES | |
| sbits[N] | YES | YES | |
| bool | YES | YES | |
| nat (unbounded) | YES | YES | Compiler: DynamicInt/Mpz |
| int (unbounded) | YES | YES | Compiler: DynamicInt/Mpz |
| nat[lo..hi] | YES | YES | |
| int[lo..hi] | YES | YES | |
| record | YES | YES | |
| enum | YES | YES | |
| represents | YES | YES | |
| array | YES | YES | |
| set | YES | partial | Compiler: expanded to bitmask or equality |
| string | YES | YES | |
| nil (sync channel) | YES | YES | |
| option/map/seq/set (ghost) | YES | dropped | By design |

### Multi-Process / Topology

| Facility | Interp | Compiler | Notes |
|----------|:------:|:--------:|-------|
| subcells block | YES | YES | |
| channel declarations | YES | YES | |
| process instantiation | YES | YES | |
| port binding | YES | YES | |
| scheduler | YES | YES | Interp: Scheme. Compiler: CspCompiledScheduler |
| deadlock detection | YES | YES | Interp: reports waiting. Compiler: runtime timeout |
| slack (buffered channels) | NO | YES | **Delta.** Interp: all synchronous |

## Critical Deltas

### 1. Record/Array Constructors (interp → compiler)

**Status:** Interpreter supports `record-constructor` and
`array-constructor` expressions. Compiler adapter does NOT.

**Impact:** Designs using constructor expressions (e.g., FP designs
with `ieee_fields { sign := 0, exp := BIAS, mant := 0 }`) can be
interpreted but not compiled.

**Fix:** Add handlers to `cast3c-adapter.scm`:
- `record-constructor` → emit field-by-field assignment to temp var
- `array-constructor` → emit element-by-element assignment to temp array

**Effort:** ~2 hours

### 2. min/max/abs (interp → compiler)

**Status:** Interpreter has built-in min/max/abs. Compiler doesn't.

**Impact:** Designs using these functions fail at compilation.

**Fix:** In the adapter, convert:
- `min(a,b)` → `(choose (< a b) a b)`
- `max(a,b)` → `(choose (> a b) a b)`
- `abs(x)` → `(choose (< x 0) (- 0 x) x)`

**Effort:** ~30 minutes

### 3. Buffered channels / slack (compiler → interp)

**Status:** Compiler supports slack-N channels (buffered). Interpreter
uses synchronous rendezvous only.

**Impact:** The MIPS pipeline requires slack-1 channels for deadlock-free
operation. The interpreter runs single-process fine but multi-process
behavior differs from compiled.

**Fix:** Add a channel buffer to the interpreter's channel model:
- Track pending messages in a queue (length ≤ slack)
- Send succeeds if queue not full
- Recv succeeds if queue not empty

**Effort:** ~4 hours

### 4. floored-div / floored-mod (compiler → interp)

**Status:** Compiler supports `floored-div` and `floored-mod` (Modula-3's
`DIV`/`MOD`). Interpreter only has truncated division.

**Impact:** Designs using `div`/`mod` (floored) keywords would compute
different results in the interpreter.

**Fix:** Add `floored-div` and `floored-mod` handlers to `eval-expr`:
```scheme
((eq? (car expr) 'floored-div)
 (let ((a (eval-expr (cadr expr) ...))
       (b (eval-expr (caddr expr) ...)))
   (floor (/ a b))))
```

**Effort:** ~15 minutes

## Acceptable Deltas

- **Ghost state:** Interpreter supports full ghost state (sequences,
  maps, sets, options). Compiler drops all ghost state by design —
  it's for verification, not synthesis.

- **random():** Interpreter supports `random(N)` for test generation.
  Compiler doesn't — random is simulation-only.

- **chp-proc-def / chp-task-def:** Interpreter supports inline process/
  task definitions. Compiler handles these via the function inlining pass
  (different mechanism, same effect).

- **var-decl-infer:** Interpreter handles type-inferred declarations.
  The elaborator resolves these before they reach the compiler.
