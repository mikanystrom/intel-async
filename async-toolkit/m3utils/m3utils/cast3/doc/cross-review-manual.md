# Cross-Review: Manual vs Open Decisions

**Date**: 2026-04-09
**Reviewer**: Agent D
**Files reviewed**: doc/cast3-manual.tex, doc/open-decisions.md

## Checklist: open-decisions.md items → manual coverage

### OPEN-1: bits/nat type distinction — RESOLVED

| Decision | Manual? | Status |
|----------|---------|--------|
| Four storage types (nat, int, bits, sbits) | ✓ Yes | Covered in Types chapter |
| Two assignment rules (checked vs truncating) | ✓ Yes | `bits[W]` truncates, `nat` checks |
| Expressions compute in unbounded int | ✓ Yes | "All expressions compute in unbounded int" |
| Type distinction only at assignment | ✓ Yes | Explicit in assignment section |
| bits[W] same values as nat[0..2^W-1] | ✓ Yes | Stated explicitly |
| Freely convertible between bits/nat | ✓ Yes | "freely convertible" stated |
| No branding needed to distinguish | ✓ Yes | `branded` keyword dropped |
| Procedure params: call-by-reference for + | ✓ Yes | VAR parameter rule |
| Types must match exactly in params | ✓ Yes | Same as M3 VAR params |
| Ports NOT passable to procedures | ✓ Yes | Explicit prohibition |
| Tasks CAN access ports | ✓ Yes | task vs procedure distinction |

**Verdict: FULLY COVERED**

### OPEN-2: Module parameters from interface parameters — IN PROGRESS

| Decision | Manual? | Status |
|----------|---------|--------|
| Modules inherit interface parameters | ✓ Yes | Stated in Modules chapter |
| Modules may have own additional params | ✓ Yes | Syntax shown |
| Name collisions are errors | ✓ Yes | Mentioned |
| Named parameters at instantiation | ✓ Yes | Covered |
| Positional order: intf params first, then module | Partial | Order mentioned but not explicit |
| Exact syntax for module's own params | ⚠ TBD | Still marked as open in decisions |

**Verdict: MOSTLY COVERED** (syntax TBD acknowledged)

### OPEN-3: Named parameters and currying — RESOLVED

| Decision | Manual? | Status |
|----------|---------|--------|
| Named params supported throughout | ✓ Yes | "All call sites accept named parameters" |
| Positional + named mixing freely | ✓ Yes | Examples shown |
| Each param bound exactly once | ✓ Yes | Rule stated |
| Currying = partial instantiation | ✓ Yes | Examples in Generics chapter |
| Currying is syntactic sugar | ✓ Yes | Produces new parameterized entity |

**Verdict: FULLY COVERED**

### OPEN-4: Branded types — RESOLVED (dropped)

| Decision | Manual? | Status |
|----------|---------|--------|
| Branding dropped from language | ✓ Yes | "No branding" in rework items |
| `branded` keyword removed from grammar | ✓ Yes | Not in reserved words |
| Future: units-of-measure in mscheme | ✗ No | Not mentioned in manual |

**Verdict: COVERED** (future mscheme tool is a note, not a language feature)

### OPEN-5: Dot vs double-colon — RESOLVED

| Decision | Manual? | Status |
|----------|---------|--------|
| Drop `::`, use `.` for everything | ✓ Yes | Record field syntax uses `.` |
| Elaborator resolves ambiguity from symbol table | ✓ Yes | Qualified vs field |
| Single-namespace-per-scope rule | ✓ Yes | M3 rule |

**Verdict: FULLY COVERED**

### OPEN-6: Multiple inheritance — RESOLVED

| Decision | Manual? | Status |
|----------|---------|--------|
| Multiple `<:` relationships allowed | ✓ Yes | reveal T <: examples |
| Port mapping in reveal statements | ✓ Yes | `(R => ReadPort)` syntax |
| Explicit, not structural subtyping | ✓ Yes | Stated |
| Multiple inheritance of impls NOT allowed | ✓ Yes | One chp block per module |

**Verdict: FULLY COVERED**

### NOTE: CHP scoping rules

| Item | Manual? | Status |
|------|---------|--------|
| Selections introduce new scopes | ✓ Yes | Implicit in selection chapter |
| Repetitions introduce new scopes | ✓ Yes | Loop chapter |
| Variables die at branch boundary | ⚠ Partial | Not explicitly stated as a rule |
| Example with different `x` per branch | ✗ No | No explicit scoping example |

**Verdict: PARTIALLY COVERED** — the scoping rule should be stated explicitly

### NOTE: CHP loop semantics

| Item | Manual? | Status |
|------|---------|--------|
| `<i:N:body>` runtime counted loop | ✓ Yes | In loops section |
| N evaluated once at entry | ⚠ Partial | Not explicitly stated |
| i is read-only in body | ⚠ Partial | Not explicitly stated |
| N=0 → zero iterations | ⚠ Partial | Not explicitly stated |
| N can be runtime value | ✓ Yes | Implied by runtime loop |
| `<,i:N:body>` requires const N | ✓ Yes | Parallel replication |

**Verdict: PARTIALLY COVERED** — edge cases should be documented

### NOTE: Procedures and tasks

| Item | Manual? | Status |
|------|---------|--------|
| Return via procedure-name assignment | ✓ Yes | Pascal convention |
| `procedure` keyword for pure computations | ✓ Yes | Defined |
| `task` keyword for port-accessing functions | ✓ Yes | Defined |
| `begin..end` body alternative to `= (...)` | ✓ Yes | Mentioned in rework |
| Forward declarations | ✓ Yes | Covered |
| Recursive procedures allowed | ✓ Yes | Implied by forward decls |

**Verdict: FULLY COVERED**

### NOTE: Foreign language interfaces

| Item | Manual? | Status |
|------|---------|--------|
| M3 external declarations | ✓ Yes | `external procedure` |
| Scheme interface at elaboration | ✗ No | Not documented |

**Verdict: PARTIALLY COVERED** (Scheme interface is a future item)

## Interpreter status checklist

| Feature | Interpreter | Status |
|---------|------------|--------|
| Blocking rendezvous channels | ✓ | Working |
| Send/Receive | ✓ | Working |
| Nondeterministic selection (`:`) | ✓ | First-match |
| Deterministic selection (`[]`) | ✓ | Error on >1 true guard |
| else-guard | ✓ | Added |
| simple-if `#[G->S]` | ✓ | Added |
| Repetition `*[]` | ✓ | Working |
| Counted loop `<i:N:body>` | ✓ | Working |
| Parallel composition | ✓ | Sequential for now |
| Probe `#ch` | ✓ | Implemented |
| Abort | ✓ | Immediate error |
| Assert | ✓ | Error if false |
| Print with escapes | ✓ | \n \t \\ \" |
| Scoping in selections | ✓ | Push/pop env |
| Scoping in loops | ✓ | Push/pop env |
| Variable default = first(T) | ✓ | For ranges excluding 0 |
| bits/nat free conversion | ✓ | Unbounded int model |
| Nondet expression | ✓ | Random for bounded types |
| Procedure call | ✓ | Via proc-table |
| Task call (with ports) | ⚠ | Not yet distinct from proc |
| VAR (+- mode) params | ⚠ | Not yet call-by-reference |
| Open arrays | ✗ | Not implemented |
| Multi-process simulation | ✗ | Single process only |

## Recommendations

1. **Manual**: Add explicit scoping rules section — "variables declared
   inside a selection branch or loop body are local to that branch/body."

2. **Manual**: Document counted-loop edge cases — N evaluated once,
   i read-only, N=0 skips.

3. **Interpreter**: Implement call-by-reference for +/+- parameters
   (currently all parameters are pass-by-value).

4. **Interpreter**: Multi-process simulation is the next major milestone.

5. **End-to-end**: Rebuild cast3fe and run full regression to validate
   parser+elaborator+interpreter chain.
