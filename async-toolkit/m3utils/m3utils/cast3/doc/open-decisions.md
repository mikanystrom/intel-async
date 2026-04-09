# Open Decisions — CHP-3 Language Semantics

Decisions made during the Phase 3 rework. These override any
conflicting earlier documentation.

## 1. CHP Sequential Loops — DECIDED

`<i : N : body>` is a **runtime** counted loop:
- N is evaluated once at loop entry
- i is read-only, scoped to the loop body
- N = 0 means zero iterations
- N does NOT have to be a compile-time constant

Only `<,i : N : body>` (with comma prefix) requires N to be an
elaboration-time constant and is unrolled at elaboration time.

**Elaborator implementation**: `(elab-loop ...)` in CHP context is
preserved as `(counted-loop var count body...)` for synthesis/sim.
In subcells context, `(elab-loop ...)` is still unrolled.

## 2. CHP Scoping — DECIDED

Selections `[ ]` and repetitions `*[ ]` introduce new scopes.
Variables declared inside a branch are local to that branch and
do not leak to the enclosing scope.

Each guard branch in a selection has its own scope:
```
[ g1 -> var x : nat[8]; ... x visible here ...
: g2 -> var x : nat[8]; ... separate x ...
]
(* x not visible here *)
```

Counted loops also introduce scope for the loop variable:
```
<i : N : ...> (* i scoped to body *)
```

## 3. Selection Semantics — DECIDED

Two selection forms:
- `[ g1 -> S1 : g2 -> S2 ]` — **nondeterministic** (`:` separator)
- `[ g1 -> S1 [] g2 -> S2 ]` — **deterministic** (`[]` separator)

Both are legal CHP. The elaborator preserves the distinction via
separate S-expression tags: `sel` (deterministic) and `ndet-sel`
(nondeterministic). Synthesis targets may have different requirements.

## 4. Assert — DECIDED

`assert(expr)` — takes a parenthesized expression. The elaborator
passes it through as `(assert expr)` without evaluation.

## 5. Nested Comments — DECIDED

`(* ... (* ... *) ... *)` — comments nest. The parser handles this;
the elaborator does not process comments.

## 6. Reveal Port Mapping — DECIDED

`reveal T <: Supertype (port => local)` — the port mapping is
validated at elaboration time: the mapped ports must exist in the
supertype's process signature and types must be compatible.

## 7. Abort Statement — DECIDED

`abort` is a CHP statement that terminates the process. It is a
runtime error, not an elaboration error. The elaborator passes it
through as `(abort)`.

## 8. Type System — DECIDED

All CHP expressions evaluate as unbounded integers:
- Assignment to `nat[lo..hi]` or `int[lo..hi]`: **checked** (range error if out of bounds)
- Assignment to `bits[W]` or `sbits[W]`: **truncating** (mod 2^W)
- Cross-family (nat↔bits): **coercion** (allowed, tracked by proof system)

The `assignment-compat` function in types.scm implements this.
