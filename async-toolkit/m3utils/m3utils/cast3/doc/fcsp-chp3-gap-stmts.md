# FCSP vs CHP-3 Gap Analysis: Statements, Expressions, Channels

Date: April 15, 2026.
Agent: A.

Sources:
- FCSP: `csp/doc/csp/csp.tex` (2,778 lines)
- CHP-3: `cast3/doc/cast3-manual.tex` (1,864 lines)

## 1. Statements

### 1.1 Send

| | FCSP | CHP-3 |
|---|------|-------|
| Syntax | `OPort ! e` | `R!x` |
| Reference | csp.tex §Rendezvous, line 1422 | cast3-manual.tex §Send and Receive, line 1025 |
| Semantics | Blocks until channel ready; increments cS | Blocks until other end ready (rendezvous) |
| Multi-value | Single value per send | Single value per send |

**VERDICT: IDENTICAL** — same syntax, same blocking rendezvous semantics.

### 1.2 Receive

| | FCSP | CHP-3 |
|---|------|-------|
| Syntax | `IPort ? v` | `L?y` |
| Reference | csp.tex §Receive, line 1440 | cast3-manual.tex §Send and Receive, line 1026 |
| Semantics | Blocks until value sent; increments cR | Blocks until other end ready |
| Multi-value | Single value per receive | Single value per receive |

**VERDICT: IDENTICAL** — same syntax, same semantics.

### 1.3 Receive Expression

| | FCSP | CHP-3 |
|---|------|-------|
| Syntax | `IPort?` (no variable) | NOT FOUND IN MANUAL |
| Reference | csp.tex §Receive expression, line 1905 | — |
| Semantics | Returns received value without naming a variable; e.g., `C!(A? * B?)` | — |

**VERDICT: FCSP ONLY** — Receive as an expression (not just a statement).

**Recommendation: SHOULD ADD** — syntactic convenience for pipeline stages. Can be desugared to `var tmp; A?tmp; use tmp`.

### 1.4 Assignment

| | FCSP | CHP-3 |
|---|------|-------|
| Syntax | `v = e` | `v := e` |
| Reference | csp.tex §Assignment, line 1074 | cast3-manual.tex §Assignment, line 1013 |
| Bool shorthands | `v+` (true), `v-` (false) | NOT FOUND IN MANUAL |
| Compound assign | `+=`, `-=`, `*=`, `/=`, `%=`, `&=`, `\|=`, `^=`, `<<=`, `>>=` | NOT FOUND IN MANUAL |
| Postfix inc/dec | `x++`, `x--` | `x++`, `x--` (in precedence table) |
| Integer-to-string | Implicit conversion | NOT FOUND IN MANUAL |

**VERDICT: SYNTACTIC DIFFERENCE** — `:=` vs `=`. CHP-3 uses Modula-3/Pascal convention; FCSP uses C convention.

**FCSP ONLY sub-items:**
- `v+`/`v-` boolean shorthands: **SKIP** — trivial, `v := true` is clear enough.
- Compound assignment operators (`+=` etc.): **SHOULD ADD** — very common in pipeline code, reduces repetition.
- Integer-to-string implicit conversion: **SKIP** — CHP-3 has no string type in CHP bodies.

### 1.5 Selection (Deterministic)

| | FCSP | CHP-3 |
|---|------|-------|
| Syntax | `[ g0 -> S0 [] g1 -> S1 ]` | `[ g0 -> S0 [] g1 -> S1 ]` |
| Reference | csp.tex §Guarded commands, line 1341 | cast3-manual.tex §Selection (Deterministic), line 1084 |
| Semantics | Guards must be mutually exclusive; `[]` separator | Guards must be mutually exclusive; `[]` separator |
| Else | `else -> S` allowed | `else -> S` allowed |

**VERDICT: IDENTICAL**

### 1.6 Selection (Nondeterministic)

| | FCSP | CHP-3 |
|---|------|-------|
| Syntax | `[ g0 -> S0 : g1 -> S1 ]` | `[ g0 -> S0 : g1 -> S1 ]` |
| Reference | csp.tex §Guarded commands, line 1341 | cast3-manual.tex §Selection (Nondeterministic), line 1067 |
| Semantics | `:` separator; multiple guards may be true | `:` separator; one chosen nondeterministically |
| Else | `else -> S` allowed | `else -> S` allowed |

**VERDICT: IDENTICAL**

### 1.7 Simple If (`#[...]`)

| | FCSP | CHP-3 |
|---|------|-------|
| Syntax | `#[ g0 -> S0 [] g1 -> S1 ]` | NOT FOUND IN MANUAL |
| Reference | csp.tex §Simple if statement, line 1310 | — |
| Semantics | If no guard true, equivalent to skip. No else. | — |

**VERDICT: FCSP ONLY**

**Recommendation: SKIP** — equivalent to `[ g0 -> S0 [] g1 -> S1 [] else -> skip ]`, which CHP-3 already supports. Syntactic sugar only.

### 1.8 Repetition

| | FCSP | CHP-3 |
|---|------|-------|
| Syntax | `*[ body ]`, `*[ g -> S ]` | `*[ body ]`, `*[ g -> S ]` |
| Reference | csp.tex §Repetition statement, line 1328 | cast3-manual.tex §Repetition, line 1097 |
| Termination | Terminates when no guard is true | Terminates when no guard is true |

**VERDICT: IDENTICAL**

### 1.9 Sequential Composition

| | FCSP | CHP-3 |
|---|------|-------|
| Syntax | `S1; S2` | `S1; S2` |
| Reference | csp.tex line 1231 | cast3-manual.tex line 1048 |
| Binding | `;` binds looser than `,` | Same |

**VERDICT: IDENTICAL**

### 1.10 Parallel Composition

| | FCSP | CHP-3 |
|---|------|-------|
| Syntax | `S1, S2` | `S1, S2` |
| Reference | csp.tex line 1240 | cast3-manual.tex line 1056 |
| Binding | `,` binds tighter than `;` | Same |

**VERDICT: IDENTICAL**

### 1.11 Skip

| | FCSP | CHP-3 |
|---|------|-------|
| Syntax | `skip` | `skip` |
| Reference | csp.tex line 1010 | cast3-manual.tex line 1031 |

**VERDICT: IDENTICAL**

### 1.12 Error / Abort

| | FCSP | CHP-3 |
|---|------|-------|
| FCSP keyword | `error` | — |
| CHP-3 keyword | — | `abort` |
| Reference | csp.tex §Error, line 1018 | cast3-manual.tex §Abort, line 1039 |
| Semantics | Checked runtime error, does not terminate | Abnormal termination, process stops immediately |

**VERDICT: SYNTACTIC DIFFERENCE** — `error` vs `abort`. Semantics slightly different: FCSP says "does not terminate" (hangs), CHP-3 says "stops immediately." The practical effect is the same: both signal unreachable/error states.

### 1.13 Variable Declaration

| | FCSP | CHP-3 |
|---|------|-------|
| Syntax | `int(8) x;` (implicit type declaration) | `var x : nat[8];` |
| Reference | csp.tex §Initialization, line 963 | cast3-manual.tex §Variable Declaration, line 993 |
| Point-of-use | Yes (FCSP allows implicit declaration) | Yes (explicit `var` keyword required) |
| Default init | 0 for int, false for bool | First value of type (0 for nat) |
| Scope | Guards create scopes | Guards/loops/parens create scopes |

**VERDICT: SYNTACTIC DIFFERENCE** — CHP-3 requires explicit `var` keyword with `:` type annotation (M3 style). FCSP uses C-like `type name;` declarations and even allows undeclared variables (implicitly `int`).

### 1.14 Counted Loops (Sequential)

| | FCSP | CHP-3 |
|---|------|-------|
| Syntax | `< ; i : Range : S >` or `< i : Range : S >` | `<i : N : body>` |
| Reference | csp.tex §Loop statement, line 1361 | cast3-manual.tex §Counted Loops, line 1136 |
| Range | `Lo .. Hi` or `N` (= `0..N-1`) | `N` (= `0..N-1`) |
| Default Op | `;` (sequential) | Sequential |
| Variable | Readonly | Readonly |

**VERDICT: SYNTACTIC DIFFERENCE** — FCSP supports `Lo..Hi` ranges directly; CHP-3 uses only `N` (count from 0). CHP-3 can simulate `Lo..Hi` via `<i : Hi-Lo+1 : ...use i+Lo...>`.

### 1.15 Counted Loops (Parallel)

| | FCSP | CHP-3 |
|---|------|-------|
| Syntax | `< , i : Range : S >` | `<,i : N : body>` |
| Reference | csp.tex §Loop statement, line 1369 | cast3-manual.tex §Parallel Replication, line 1147 |
| Constraint | Implementation may require compile-time N | N must be elaboration-time constant |

**VERDICT: IDENTICAL** (minus the range syntax difference from 1.14)

### 1.16 Probe

| | FCSP | CHP-3 |
|---|------|-------|
| Syntax | `#X` | `#Chan` |
| Reference | csp.tex §Probe, line 1894 | cast3-manual.tex §Probe, line 1264 |
| Semantics | True if send/recv would not block | True if receive would not block |
| On output ports | Yes (true if send would not block) | NOT FOUND IN MANUAL (likely input only) |

**VERDICT: SEMANTIC DIFFERENCE** — FCSP defines probe on both input and output ports. CHP-3 manual only describes probe on input ports ("a receive on Chan would proceed without blocking"). Check implementation for output probe support.

### 1.17 Print

| | FCSP | CHP-3 |
|---|------|-------|
| Syntax | `print(x)` | `print(x)` |
| Reference | csp.tex §Printing, line 1954 | cast3-manual.tex §Print, line 1124 |
| FCSP detail | Prints hex for integers, localized for strings | Debug output, no effect on behavior |

**VERDICT: SYNTACTIC DIFFERENCE** — Same syntax. FCSP specifies hex output format for integers; CHP-3 leaves format unspecified ("debug output").

### 1.18 Assert

| | FCSP | CHP-3 |
|---|------|-------|
| Syntax | `assert(x)` or `assert(x, "msg")` | `assert(expr)` |
| Reference | csp.tex §Assertions, line 2048 | cast3-manual.tex §Assert, line 1116 |
| Two-arg form | Yes (bool, string) | NOT FOUND IN MANUAL |

**VERDICT: SYNTACTIC DIFFERENCE** — Same basic form. FCSP adds optional string message argument. CHP-3 has only the single-argument form.

### 1.19 Functions / Procedures / Tasks

| | FCSP | CHP-3 |
|---|------|-------|
| FCSP | `function F(sig) = (body);` | — |
| CHP-3 procedures | — | `procedure min(a:-nat; b:-nat):nat = begin...end;` |
| CHP-3 tasks | — | `task drain(L:-nat[8]; count:+nat) = begin...end;` |
| Reference | csp.tex §Functions, line 905 | cast3-manual.tex §Procedures and Tasks, line 767 |
| Calling convention | Value-result (copy in/copy out) for `-`/`+` | `-` = by value, `+` = by reference, `+-` = by reference |
| Port access | Functions can access ports (send/recv/probe) | Procedures: no port access. Tasks: yes (send/recv/probe) |
| Recursion | Functions may recurse | Procedures: may recurse. Tasks: may not recurse |
| Return value | Assign to function name (like CHP-3) | Assign to procedure name (Pascal/M3 convention) |

**VERDICT: SEMANTIC DIFFERENCE** — CHP-3 splits FCSP's `function` into two kinds:
1. **Procedures** (pure computation, no channels, can recurse)
2. **Tasks** (can use channels, cannot recurse)

FCSP has a single `function` that can do both. CHP-3's split enables static enforcement: procedures are guaranteed side-effect-free, enabling elaboration-time evaluation and Lean extraction.

FCSP's value-result calling convention for `+` parameters differs from CHP-3's by-reference semantics.

### 1.20 Scheduling Pragmas

| | FCSP | CHP-3 |
|---|------|-------|
| Syntax | NOT FOUND IN MANUAL | `pragma schedule_together(L, M);` etc. |
| Reference | — | cast3-manual.tex §Scheduling Pragmas, line 1163 |

**VERDICT: CHP-3 ONLY** — Pragmas for synthesis scheduling (schedule_together, insert_skid, max_cycles, serialize). FCSP has no equivalent in the manual.

### 1.21 Ghost Assignments

| | FCSP | CHP-3 |
|---|------|-------|
| Syntax | NOT FOUND IN MANUAL | `ghost total := total + x;` |
| Reference | — | cast3-manual.tex §Ghost State, line 1293 |

**VERDICT: CHP-3 ONLY** — Ghost state for verification. FCSP has no equivalent in the manual.

## 2. Expressions

### 2.1 Arithmetic

| Operator | FCSP | CHP-3 | Verdict |
|----------|------|-------|---------|
| Addition `+` | `+` (csp.tex line 1712) | `+` (cast3-manual.tex line 1241) | IDENTICAL |
| Subtraction `-` | `-` | `-` | IDENTICAL |
| Multiplication `*` | `*` | `*` | IDENTICAL |
| Division | `/` (truncate toward zero) | `/` (integer quotient) | IDENTICAL syntax; verify division semantics match |
| Modulo | `%` | `%` | IDENTICAL syntax; CHP-3 notes "`/` and `%` replace old `div`/`mod`" |
| Exponentiation | `**` (right-assoc) | `**` (right-assoc) | IDENTICAL |
| Unary negation | `-x` (prefix) | `-x` (prefix) | IDENTICAL |
| String `+` | `+` on strings concatenates | NOT FOUND IN MANUAL | FCSP ONLY (SKIP — CHP-3 has no string type in CHP) |

### 2.2 Comparison

| Operator | FCSP | CHP-3 | Verdict |
|----------|------|-------|---------|
| Equal | `==` | `=` | **SYNTACTIC DIFFERENCE** |
| Not equal | `!=` | `#` | **SYNTACTIC DIFFERENCE** |
| Less than | `<` | `<` | IDENTICAL |
| Greater than | `>` | `>` | IDENTICAL |
| Less-equal | `<=` | `<=` | IDENTICAL |
| Greater-equal | `>=` | `>=` | IDENTICAL |

FCSP uses `==`/`!=` (C convention). CHP-3 uses `=`/`#` (Modula-3/Dijkstra convention). This is a deliberate CHP-3 design choice documented in the manual (line 1225).

### 2.3 Bitwise

| Operator | FCSP | CHP-3 | Verdict |
|----------|------|-------|---------|
| AND | `&` (bitwise), `&&` (short-circuit logical) | `&` (bitwise), `&&` (short-circuit logical) | IDENTICAL |
| OR | `\|` (bitwise), `\|\|` (short-circuit logical) | `\|` (bitwise), `\|\|` (short-circuit logical) | IDENTICAL |
| XOR | `^` | `^` | IDENTICAL |
| NOT | `~` (prefix) | `~` (prefix) | IDENTICAL |

### 2.4 Shifts

| Operator | FCSP | CHP-3 | Verdict |
|----------|------|-------|---------|
| Left shift | `<<` | `<<` | IDENTICAL |
| Right shift | `>>` (sign-extending) | `>>` | IDENTICAL syntax. FCSP explicitly specifies sign extension for negative values. CHP-3 manual does not specify. |

### 2.5 Bit Extraction

| | FCSP | CHP-3 |
|---|------|-------|
| Syntax | `e{hi:lo}` | `x{hi:lo}` |
| Reference | csp.tex §Bit access, line 1646 | cast3-manual.tex §Postfix Operators, line 1261 |
| Result type | `uint(hi-lo+1)` | Not specified in manual |
| Designator | Yes (writable if e is writable) | Not specified |

**VERDICT: IDENTICAL** — same `{hi:lo}` syntax.

### 2.6 Field Access

| | FCSP | CHP-3 |
|---|------|-------|
| Syntax | `e::Field` | `x.field` |
| Reference | csp.tex §Struct field access, line 1696 | cast3-manual.tex §Postfix Operators, line 1259 |

**VERDICT: SYNTACTIC DIFFERENCE** — FCSP uses `::` (double colon); CHP-3 uses `.` (dot, Modula-3 convention). CHP-3 uses `::` for nothing; `.` is also used for qualified names (`Mod.Name`).

### 2.7 Array Access

| | FCSP | CHP-3 |
|---|------|-------|
| Syntax | `a[i]` | `x[i]` |
| Reference | csp.tex §Array access, line 1665 | cast3-manual.tex §Postfix Operators, line 1260 |
| Multi-dim | `a[i, j]` (comma-separated) | NOT FOUND IN MANUAL |
| Bounds check | Checked runtime error | Not specified |

**VERDICT: IDENTICAL** for single-dimension. FCSP specifies multi-dimensional comma-separated indexing; CHP-3 manual does not mention it.

### 2.8 Type Operations

| Operation | FCSP | CHP-3 | Verdict |
|-----------|------|-------|---------|
| `bitsize(T)` | NOT FOUND IN MANUAL | `bitsize(T)` (cast3-manual.tex line 1277) | CHP-3 ONLY |
| `bytesize(T)` | NOT FOUND IN MANUAL | `bytesize(T)` (line 1278) | CHP-3 ONLY |
| `first(T)` | NOT FOUND IN MANUAL | `first(T)` (line 1279) | CHP-3 ONLY |
| `last(T)` | NOT FOUND IN MANUAL | `last(T)` (line 1280) | CHP-3 ONLY |
| `succ(e)` | NOT FOUND IN MANUAL | `succ(e)` (line 1281) | CHP-3 ONLY |
| `pred(e)` | NOT FOUND IN MANUAL | `pred(e)` (line 1282) | CHP-3 ONLY |
| `ord(e)` | NOT FOUND IN MANUAL | `ord(e)` (line 1283) | CHP-3 ONLY |
| `val(n,T)` | NOT FOUND IN MANUAL | `val(n,T)` (line 1284) | CHP-3 ONLY |
| `rep(e,T)` | NOT FOUND IN MANUAL | `rep(e,T)` (line 1285) | CHP-3 ONLY |
| `abstract(e)` | NOT FOUND IN MANUAL | `abstract(e)` (line 1286) | CHP-3 ONLY |
| `decode(e,T)` | NOT FOUND IN MANUAL | `decode(e,T)` (line 1287) | CHP-3 ONLY |

All Modula-3-derived type intrinsics. FCSP has no equivalents in the manual.

### 2.9 Conditional Expression

| | FCSP | CHP-3 |
|---|------|-------|
| FCSP form | `choose(cond, then, else)` (function, always evaluates both) | — |
| CHP-3 form | — | `(cond) ? then : else` (ternary, C-style) |
| Reference | csp.tex §choose, line 2172 | cast3-manual.tex §Ternary Conditional, line 1247 |
| Short-circuit | No (choose evaluates all args) | Not specified in manual |

**VERDICT: SYNTACTIC DIFFERENCE** — FCSP uses `choose(c,y,z)` function call. CHP-3 uses C-style `c ? y : z` ternary operator. CHP-3's ternary is more concise. FCSP's `choose` always evaluates both branches (documented).

### 2.10 Loop / Reduce Expressions

| | FCSP | CHP-3 |
|---|------|-------|
| Syntax | `< Op i : Range : Expr >` | `<Op i : N : Expr>` |
| Reference | csp.tex §Loop expressions, line 1858 | cast3-manual.tex §Reduce Expressions, line 1152 |
| Operators | `+`, `*`, `&`, `\|`, `^` | `+`, `*`, `&`, `\|`, `^` |

**VERDICT: IDENTICAL** (minus the range syntax difference — FCSP allows `Lo..Hi`, CHP-3 uses `N`).

### 2.11 Peek

| | FCSP | CHP-3 |
|---|------|-------|
| Syntax | `#IPort?` | NOT FOUND IN MANUAL |
| Reference | csp.tex §Peek, line 1934 | — |
| Semantics | Like receive but does not consume the value (cR not incremented) | — |

**VERDICT: FCSP ONLY**

**Recommendation: SHOULD ADD** — peek is useful for multi-way arbiters and speculative reads. Important for async circuit patterns.

### 2.12 FCSP-Only Special Functions

| Function | FCSP ref | CHP-3 | Recommendation |
|----------|----------|-------|----------------|
| `pack(struct)` → int | csp.tex line 1976 | NOT FOUND | SHOULD ADD (CHP-3 has record types but no pack intrinsic) |
| `unpack(int, type)` → struct | csp.tex line 2018 | NOT FOUND | SHOULD ADD (inverse of pack) |
| `random(n)` | csp.tex line 2075 | NOT FOUND | SKIP (simulation-only) |
| `simtime()` | csp.tex line 2086 | NOT FOUND | SKIP (simulation-only) |
| `walltime()` | csp.tex line 2100 | NOT FOUND | SKIP (simulation-only) |
| `wait(n)` | csp.tex line 2115 | NOT FOUND | SKIP (simulation-only) |
| `readHexInts(path,n,data)` | csp.tex line 2126 | NOT FOUND | SKIP (simulation-only) |
| `min(x,y)` | csp.tex line 2152 | NOT FOUND | SHOULD ADD (trivial but convenient) |
| `max(x,y)` | csp.tex line 2153 | NOT FOUND | SHOULD ADD |
| `abs(x)` | csp.tex line 2165 | NOT FOUND | SHOULD ADD |
| `b2i(x)` (bool→int) | csp.tex line 2159 | NOT FOUND | SKIP (CHP-3 can use `ord()`) |
| `log2(x)` | csp.tex line 2181 | NOT FOUND | SHOULD ADD (used in bitwidth calculations) |
| `log4(x)` | csp.tex line 2190 | NOT FOUND | SKIP (rarely needed) |
| `string(x,base)` | csp.tex line 2065 | NOT FOUND | SKIP (debug-only) |
| `resetNodes()` | csp.tex line 2196 | NOT FOUND | SKIP (node-specific) |

## 3. Channels

### 3.1 Slack

| | FCSP | CHP-3 |
|---|------|-------|
| Specification | Slack Σ defined in channel 6-tuple (csp.tex §Slack, line 1401) | NOT FOUND IN MANUAL |
| Syntax | Declared externally to CSP language | `channel(T)` — no slack annotation |
| Default | Σ constrains cS-cR ≤ Σ | Implicit (rendezvous) |

**VERDICT: SEMANTIC DIFFERENCE** — FCSP has a formal slack model (cS - cR ≤ Σ). CHP-3 channels are rendezvous (effectively Σ=0) with no slack annotation. The `insert_skid` pragma (CHP-3 only) provides a synthesis-level mechanism for adding slack, but it is not part of the channel type system.

**Recommendation: SHOULD ADD** — slack is fundamental for performance. Consider `channel(T, slack N)` syntax.

### 3.2 Channel Types

| | FCSP | CHP-3 |
|---|------|-------|
| Data type | `int(W)` — channels carry fixed-width integers | `channel(T)` — channels carry any type T |
| Reference | csp.tex §Channels, line 836 | cast3-manual.tex §Channel Types, line 490 |
| Declaration | External to CSP (in CAST environment) | In `subcells {}` blocks |

**VERDICT: SEMANTIC DIFFERENCE** — FCSP channels carry only `int(W)` (fixed-width integers). CHP-3 channels carry any type (`bits[N]`, `nat[N]`, records, enums). CHP-3 is strictly more general.

### 3.3 Peek

See §2.11 above. FCSP has `#IPort?` (read value without consuming); CHP-3 does not.

### 3.4 Nodes (Shared Variables)

| | FCSP | CHP-3 |
|---|------|-------|
| Feature | `node` ports — shared boolean variables between processes | NOT FOUND IN MANUAL |
| Reference | csp.tex §Nodes, line 858 | — |
| Semantics | Shared booleans with eventual consistency | — |

**VERDICT: FCSP ONLY**

**Recommendation: SKIP** — Nodes are a hardware-level feature for shared signals (e.g., reset, clock enables). CHP-3's channel-based communication is the correct abstraction for CHP designs. Nodes can be added later if PRS-level modeling is needed.

### 3.5 Multi-port Channels

Neither FCSP nor CHP-3 supports multi-port (multi-reader or multi-writer) channels. Both are strictly point-to-point: one sender, one receiver.

**VERDICT: IDENTICAL** — both point-to-point only.

## 4. Summary

### Counts

| Category | Identical | Syntactic Diff | Semantic Diff | FCSP Only | CHP-3 Only |
|----------|-----------|---------------|---------------|-----------|------------|
| Statements | 8 | 5 | 2 | 3 | 2 |
| Expressions | 11 | 3 | 1 | 2 | 11 |
| Channels | 1 | 0 | 2 | 2 | 0 |
| **Total** | **20** | **8** | **5** | **7** | **13** |

### FCSP ONLY Items — Recommendations

| Item | Recommendation | Rationale |
|------|---------------|-----------|
| Receive expression (`A?`) | SHOULD ADD | Pipeline convenience |
| Simple if (`#[...]`) | SKIP | Equivalent to `[...[] else -> skip]` |
| Peek (`#IPort?`) | SHOULD ADD | Async arbiter patterns |
| `pack`/`unpack` | SHOULD ADD | Record ↔ integer conversion |
| `min`/`max`/`abs`/`log2` | SHOULD ADD | Common utility functions |
| Nodes | SKIP | Hardware-level, not CHP abstraction |
| Simulation functions (random, wait, simtime) | SKIP | Simulation-only |

### Key Syntactic Differences (adapter must handle)

1. Assignment: `:=` (CHP-3) vs `=` (FCSP)
2. Equality: `=` (CHP-3) vs `==` (FCSP)
3. Not-equal: `#` (CHP-3) vs `!=` (FCSP)
4. Field access: `.` (CHP-3) vs `::` (FCSP)
5. Error/abort: `abort` (CHP-3) vs `error` (FCSP)
6. Variable decl: `var x : T` (CHP-3) vs `T x` (FCSP)
7. Ternary: `c ? y : z` (CHP-3) vs `choose(c,y,z)` (FCSP)
8. Counted loop range: `N` only (CHP-3) vs `Lo..Hi` (FCSP)

### CHP-3 ONLY Items (advantages over FCSP)

1. Procedure/task split (static no-channel enforcement)
2. Scheduling pragmas (synthesis hints)
3. Ghost state (verification support)
4. 11 type intrinsics (bitsize, first, last, succ, pred, ord, val, rep, abstract, decode, bytesize)
5. Ternary conditional operator (more concise than `choose`)
6. Richer channel types (any type, not just int(W))
7. Module system (interfaces, generics, imports)
