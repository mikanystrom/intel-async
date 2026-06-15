# Interpreter Baseline Report — 2026-06-15

Commit: `6778131bb` (after merging `origin/csp-decomposition`)
Branch: `cast3-agent-a`

## Summary

| Metric | Count |
|--------|-------|
| Total  | 178   |
| Pass   | 145   |
| Fail   | 33    |
| Skip   | 0     |

**Pass rate: 81.5%**

## Failure Categories

### A. Enum qualified names — `Undefined variable: color.red` (5 tests)

The interpreter does not resolve qualified enum member references
like `color.red`. The elaborator emits `(id color.red)` but the
interpreter environment binds enum members without the type prefix.

| Test | Error |
|------|-------|
| InterpSetDiff | `Undefined variable: color.red` |
| InterpSetEmpty | `Undefined variable: color.red` |
| InterpSetIntersect | `Undefined variable: color.red` |
| InterpSetSubset | `Undefined variable: color.red` |
| InterpSetUnion | `Undefined variable: color.red` |

### B. Out-param return-value-consumed check (6 tests)

The elaborator now enforces that functions with out parameters
must have their return values consumed (or explicitly discarded
with `_ := f(...)`). These tests call out-param procedures as
bare statements without consuming the return.

| Test | Function rejected |
|------|-------------------|
| ParamInOut | `double` |
| ParamMultiOut | `divmod` |
| ParamNestedOut | `inner` |
| ParamOut | `set_val` |
| ParamOutArray | `fill` |
| ParamOutRecord | `set_point` |

### C. `sequential-loop` vs `elab-loop` mismatch (3 tests)

The parser emits `sequential-loop` for counted `for` loops, but
the elaborator's `resolve-chp-item` calls `elab-loop-var` which
expects an `elab-loop` node. The elaborator does not recognize
`sequential-loop` as a loop form.

| Test | Loop form |
|------|-----------|
| InterpCountedLoop | `(sequential-loop i (range 0 (- 5 1)) ...)` |
| InterpScopeLoop | `(sequential-loop i (range 0 (- 3 1)) ...)` |
| PingPong | `(sequential-loop i (range 0 (- (id ROUNDS) 1)) ...)` |

### D. Multi-process / topology errors (4 tests)

Tests requiring multi-process simulation with subcell topology.
Two fail because `find-tagged-child proc 'ports` returns `#f`
(process node has no `ports` child). Two fail because the
interpreter cannot supply input data to processes expecting
channel input.

| Test | Error | Detail |
|------|-------|--------|
| Counter | no output produced | Single-process with channel output; produces empty output |
| Pipeline3 | `cdr of non-Pair:#f` | `find-tagged-child proc 'ports` returns #f |
| InterpReduce | `cdr of non-Pair:#f` | Same: no `ports` in process node |
| InterpRecvDiscard | `L? — no more input data` | Input channel has no data source |

### E. `pack`/`unpack` bit-width computation (4 tests)

Pack/unpack operations produce wrong numeric values. The computed
bit-widths or field offsets are incorrect, producing shifted or
truncated results.

| Test | Expected | Got |
|------|----------|-----|
| PackUnpackIdentity | 4660, 22136 | 18, 30328 |
| PackUnpackIEEE | 1065353216, 3221225472 | 32512, 98304 |
| PackUnpackOdd | 34684961 | 69005213729 |
| PackUnpackRoundTrip | 3735928559 | 2080751 |

### F. Boolean printing as `#t`/`#f` vs `0`/`1` (2 tests)

The interpreter prints boolean values as Scheme `#t`/`#f` but
the expected output uses `0`/`1`. Either the interpreter should
print `0`/`1` for bools, or the expected output needs updating.

| Test | Lines affected |
|------|----------------|
| param_debug_mix | 3 lines: `#f`→`0`, `#t`→`1` |
| param_multi_inout_scalar | 1 line: `#t`→`1` |

### G. Elaboration semantic errors (2 tests)

The elaborator rejects these programs with semantic errors that
did not previously trigger.

| Test | Error |
|------|-------|
| InterpBitwise | `undeclared identifier 'r' in assignment` |
| InterpReprConv | `cannot assign represents {...} to bits[8]` |

### H. One-off interpreter bugs (7 tests)

| Test | Category | Error |
|------|----------|-------|
| decode-basic | Wrong output | Expected `5,10,15` got `1,2,3` — decode multiplier not applied |
| decode-invalid | Wrong output | Stack trace accessor changed (`cadr stmt` → `print-expr stmt`) |
| debug_trace_buffer | Multi-process | `L? — no more input data` — no data source for input channel |
| recv-discard-basic | Multi-process | `L? — no more input data` — same |
| LoopDesugar | Missing feature | `expected a number, got: #f` — guard evaluates to bool not number |
| InterpFFIScheme | Missing feature | `apply: callee must be (id name)` — FFI call form not recognized |
| InterpEnumArray | Wrong output | `vec-array-set!: index 1 out of range` — enum-indexed array bounds |

## Summary by Category

| Category | Count | Fix approach |
|----------|-------|--------------|
| A. Enum qualified names | 5 | Interpreter: resolve `Type.member` in env |
| B. Out-param return consumed | 6 | Update tests to use `_ := f(...)` discard |
| C. sequential-loop not recognized | 3 | Elaborator: handle `sequential-loop` in resolve-chp-item |
| D. Multi-process / topology | 4 | Interpreter: fix process/ports lookup |
| E. pack/unpack bit math | 4 | Interpreter: fix field offset/width computation |
| F. Bool print format | 2 | Decide convention, update interp or expected output |
| G. Elaboration rejects | 2 | Fix test source or elaborator type rules |
| H. One-off bugs | 7 | Individual fixes |
| **Total** | **33** | |
