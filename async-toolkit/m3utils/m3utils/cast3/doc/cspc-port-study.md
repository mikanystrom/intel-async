# cspc Compiler Port Study — Phase 0 Analysis

**Author**: Agent A (parser author)
**Date**: 2026-04-08
**Scope**: Feasibility analysis for porting cspc (CSP→M3 compiler) to CHP-3

---

## 1. Executive Summary

**The port is feasible but non-trivial.** The cspc compiler is ~14K lines of
Scheme across 51 source files. Of these, roughly 30% can be reused unchanged,
40% need minor-to-moderate edits, and 30% need significant rework or
replacement. The largest file (codegen-m3.scm, 4241 lines) needs moderate
changes but not a rewrite — the M3 code generation patterns are largely
applicable to CHP-3's M3 target.

**Estimated effort**: 4–6 weeks for a working compiler that handles the core
CHP-3 subset (no generics, no ghost variables); 8–10 weeks for full CAST-3
coverage including the module system and contract extraction.

**Recommended approach**: Write an S-expression adapter (CAST-3 → cspc internal
format), modify the type system and code generator, reuse analysis passes
as-is. This is cheaper than a fork and avoids maintaining two codebases.

---

## 2. Pass Inventory

### 2.1 Core Compiler (14 files, ~8K lines)

| File | Lines | Purpose | CHP-3 Impact | Verdict |
|------|-------|---------|--------------|---------|
| `cspc.scm` | 1663 | Main orchestrator: desugaring, pass ordering, compile! | Input format adapter needed; pass ordering unchanged | **Minor edits** |
| `setup.scm` | 148 | Module loading, path initialization | Path changes only | **Unchanged** |
| `driver.scm` | 45 | High-level pipeline: loaddata!, compile!, do-m3! | Interface change for CAST-3 input | **Minor edits** |
| `convert.scm` | 436 | S-expression → CspAst conversion | **Major**: every node name changes (old: `assign`, `id`, `sequence`; new: `assign`, `ident`, `seq`) | **Major rework** |
| `cspbuild.scm` | 767 | System builder (.sys files, cspfe invocation) | Replace with CAST-3 module system | **Rewrite** (or bypass) |
| `codegen.scm` | 177 | Pre-codegen cleanup (var1 filtering) | Unchanged | **Unchanged** |
| `codegen-m3.scm` | 4241 | M3 code generator | Type mapping changes (bits→CARDINAL, nat→subrange, qualified names), `:=` already used in output | **Moderate edits** |
| `fold-constants.scm` | 668 | Constant folding | New: `**` operator, qualified constants | **Minor edits** |
| `handle-assign.scm` | 460 | Assignment decomposition | CHP-3 uses `::` for field access (vs `.`), `:=` (vs `=`) | **Minor edits** |
| `inline.scm` | 254 | Function inlining (copy-in/copy-out) | CHP-3 formals use `-`/`+`/`+-` direction; add `::` access | **Moderate edits** |
| `selection.scm` | 439 | Selection/guard implementation | CHP-3 uses `sel` (not `if`), `guard` (not bare expression→body); guard syntax `[g : g : g]` vs `[g [] g [] g]` | **Moderate edits** |
| `blocking.scm` | 682 | Block extraction, suspension points | CHP-3 adds `assert`, `print`, `ghost-assign`; no `waitfor`/`peek` | **Minor edits** |
| `simplify.scm` | 110 | Flatten par/seq, remove trivial constructs | CHP-3 uses `seq`/`par` (not `sequence`/`parallel`) | **Minor edits** |
| `dead.scm` | 106 | Dead code elimination | Unchanged — operates on generic assignment/usage patterns | **Unchanged** |

### 2.2 Analysis & Transformation (12 files, ~2K lines)

| File | Lines | Purpose | CHP-3 Impact | Verdict |
|------|-------|---------|--------------|---------|
| `analyze.scm` | 97 | Variable reference analysis | Unchanged | **Unchanged** |
| `vars.scm` | 654 | Variable assignment tracking | CHP-3 adds ghost variables (tracked separately), multi-name `var` decls | **Minor edits** |
| `type.scm` | 171 | Type predicates and constructors | Add: `bits-type`, `nat-type` (with bounds), `enum-type`, `set-type`, `branded-type` | **Moderate edits** |
| `expr.scm` | 140 | Expression type inference | Add: `::` field access, `lshift`/`rshift` (vs `<<`/`>>`), `mod`/`div` keywords | **Minor edits** |
| `integer-types.scm` | 105 | Integer range tracking | CHP-3 has nat[lo..hi], int[lo..hi], bits[W] — richer subrange model | **Moderate edits** |
| `interval.scm` | 453 | Interval arithmetic | Unchanged — pure math on ranges | **Unchanged** |
| `structs.scm` | 120 | Structure field introspection | CHP-3 uses `record` (not `structure`), `::` access (not `.`) | **Minor edits** |
| `functions.scm` | 90 | Function declaration accessors | CHP-3 functions have direction on formals (`-`/`+`/`+-`) | **Minor edits** |
| `loops.scm` | 185 | Loop expression accessors | CHP-3 adds `elab-loop`, `elab-par-loop`, `reduce-add`/`mul`/`and`/`or`/`xor` | **Moderate edits** |
| `symtab.scm` | 53 | Symbol table visitor | Unchanged | **Unchanged** |
| `rename.scm` | 95 | Variable renaming | Unchanged | **Unchanged** |
| `do.scm` | 99 | do/nondet-do removal | CHP-3 uses `loop` (not `do`), no `nondet-do` | **Minor edits** |

### 2.3 Verification (5 files, ~2K lines)

| File | Lines | Purpose | CHP-3 Impact | Verdict |
|------|-------|---------|--------------|---------|
| `lts.scm` | 441 | Labelled transition system extraction | Future work — CHP-3 verification uses Lean, not LTS | **Defer** |
| `product.scm` | 375 | Product composition for deadlock checking | Defer | **Defer** |
| `symbolic.scm` | 441 | BDD-based symbolic deadlock checking | Defer | **Defer** |
| `saturation.scm` | 430 | MDD saturation algorithm | Defer | **Defer** |
| `por.scm` | 362 | Partial-order reduction | Defer | **Defer** |

### 2.4 Utilities (10 files, ~1.3K lines)

| File | Lines | Purpose | CHP-3 Impact | Verdict |
|------|-------|---------|--------------|---------|
| `bigint.scm` | 966 | Arbitrary-precision integer arithmetic | Unchanged | **Unchanged** |
| `visit.scm` | 523 | AST visitor infrastructure | Node name changes propagate here | **Minor edits** |
| `higher-order.scm` | 89 | Scheme utilities | Unchanged | **Unchanged** |
| `fold.scm` | 38 | List fold utilities | Unchanged | **Unchanged** |
| `set-ops.scm` | 36 | Set operations | Unchanged | **Unchanged** |
| `name-generator.scm` | 41 | Temp name generation | Unchanged | **Unchanged** |
| `symbol-append.scm` | 13 | Symbol concatenation | Unchanged | **Unchanged** |
| `pp.scm` | 56 | Pretty printer | Update node names | **Minor edits** |
| `pickle.scm` | 20 | State serialization | Unchanged | **Unchanged** |
| `debug.scm` | 16 | Debugger support | Unchanged | **Unchanged** |

### 2.5 Remaining (5 files)

| File | Lines | Purpose | CHP-3 Impact | Verdict |
|------|-------|---------|--------------|---------|
| `bits.scm` | 11 | Bit-width data structure | Unchanged | **Unchanged** |
| `choose.scm` | 46 | Ternary choose removal | CHP-3 doesn't have ternary choose | **Remove** |
| `comms.scm` | 62 | Struct send conversion | CHP-3 record send may need different packing | **Minor edits** |
| `pack.scm` | 120 | Copy operations for struct args | Same pattern applies | **Minor edits** |
| `ports.scm` | 29 | Port accessors | CHP-3 ports have direction in type decl, not separate | **Minor edits** |
| `sensitivity.scm` | 83 | Expression dependency analysis | Unchanged | **Unchanged** |
| `globals.scm` | 72 | Global symbol table | Add qualified name support | **Minor edits** |

---

## 3. S-Expression Format Gap Analysis

### 3.1 Old Format (cspc input)

```scheme
("procname"
 (csp
  (func1 func2 ...)                     ;; function definitions
  (struct1 struct2 ...)                  ;; structure definitions
  ()                                     ;; ref parents
  ()                                     ;; decl parents
  ()                                     ;; inits
  (sequence stmt1 stmt2 ...))            ;; body
 (cellinfo "name" "type" () ()))
```

Key statement/expression nodes: `sequence`, `parallel`, `assign`, `send`,
`recv`, `id`, `member-access`, `array-access`, `bits`, `apply`, `if`,
`nondet-if`, `do`, `nondet-do`, `loop`, `var1`, `eval`, `probe`,
`recv-expression`, `peek`.

### 3.2 New Format (CAST-3 elaborator output)

```scheme
(flat-design
 (process "ModName" "TypeName"
  (ports (port "L" - (nat-type 0 255)) ...)
  (chp (seq stmt1 stmt2 ...))
  (subcells ...)))
```

Key statement/expression nodes: `seq`, `par`, `assign`, `send`, `recv`,
`ident`, `field-access`, `array-access`, `bit-range`, `call`,
`call-qualified`, `sel`, `loop`, `var-decl`, `var-decl-init`,
`ghost-var-decl`, `ghost-assign`, `assert`, `print`, `skip`,
`elab-loop`, `elab-par-loop`.

### 3.3 Node Name Mapping

| Old (cspc) | New (CHP-3) | Notes |
|------------|-------------|-------|
| `sequence` | `seq` | Direct rename |
| `parallel` | `par` | Direct rename |
| `assign` | `assign` | **Same** |
| `send` | `send` | **Same** |
| `recv` | `recv` | **Same** |
| `id` | `ident` | Rename + wrapping change: old `(id "x")` → new `(ident "x")` |
| `member-access` | `field-access` | Rename; CHP-3 uses `::` in source |
| `array-access` | `array-access` | **Same** |
| `bits` | `bit-range` | Rename |
| `if` | `sel` | Different structure: old has guards as children; new uses `(guard expr body)` |
| `nondet-if` | `sel` | CHP-3 unifies det/nondet selection |
| `do` / `nondet-do` | `loop` | CHP-3 uses `*[body]` uniformly |
| `var1` | `var-decl` / `var-decl-init` | CHP-3 separates decl from init |
| `eval` | (removed) | CHP-3 has no expression-statement form |
| `probe` | `probe` | **Same** |
| `recv-expression` | (removed) | CHP-3 uses `recv` as statement only |
| `peek` | (removed) | Not in CHP-3 |
| `apply` | `call` / `call-qualified` | CHP-3 distinguishes qualified calls |
| (none) | `ghost-var-decl` | New in CHP-3 |
| (none) | `ghost-assign` | New in CHP-3 |
| (none) | `assert` | New in CHP-3 |
| (none) | `print` | New in CHP-3 |
| (none) | `elab-loop` | New in CHP-3 (compile-time loop) |
| (none) | `reduce-add/mul/and/or/xor` | New in CHP-3 (loop expressions) |

### 3.4 Adapter Difficulty

**An S-expression adapter from CAST-3 to cspc internal format is straightforward**: ~300 lines of Scheme for node renaming and structural reshaping. The main non-trivial transforms:

1. `sel` → `if`/`nondet-if`: need to infer determinism from guards
2. `var-decl-init` → `var1` + `assign`: split declaration from initialization
3. `call-qualified` → `apply` with qualified name lookup
4. `(flat-design (process ...))` → `("procname" (csp ...))`  wrapper restructuring
5. Ghost variables: strip for compilation, preserve for verification

---

## 4. CspAst Type Gap Analysis

### 4.1 Types Needing New Constructors

| CHP-3 Type | CspAst Equivalent | Gap |
|------------|-------------------|-----|
| `nat-type lo hi` | `Integer(unsigned, width, interval)` | Exists — use `isSigned=false`, compute `width` from range |
| `nat-sugar-type W` | `Integer(unsigned, W, 0..2^W-1)` | Exists — derive interval |
| `int-type lo hi` | `Integer(signed, width, interval)` | Exists — use `isSigned=true` |
| `bits-type W` | `Integer(unsigned, W, 0..2^W-1)` | Exists — bits is just unsigned int in M3 |
| `bool-type` | `Boolean` | **Exists** |
| `enum-type` | (none) | **New**: needs enum support in CspType |
| `set-type` | (none) | **New**: needs set support |
| `record-type` | `Structure` | **Exists** — rename + field access via `::` |
| `branded-type` | (none) | **New**: needs opaque type support |
| `represents-type` | (none) | **New**: encoding mapping |
| `channel-type` | `Channel` | **Exists** |
| `process-type` | (none) | **New**: CHP-3 processes are types |
| `qualified-type` | (none) | **New**: qualified name resolution |
| `array-type` | `Array` | **Exists** |

### 4.2 Statement Gaps

| CHP-3 | CspAst | Gap |
|--------|--------|-----|
| `ghost-var-decl` | (none) | **New** — ghost variables for verification |
| `ghost-assign` | (none) | **New** — ghost state updates |
| `assert` | (none) | **New** — runtime assertion |
| `print` | (none, but `eval` can wrap) | **Minor** — add print intrinsic |
| `elab-loop` | `SequentialLoop` | **Exists** — semantically similar |
| `elab-par-loop` | `ParallelLoop` | **Exists** — semantically similar |

### 4.3 Expression Gaps

| CHP-3 | CspAst | Gap |
|--------|--------|-----|
| `qualified "Intf" "name"` | (none) | **New** — qualified names |
| `field-access` via `::` | `MemberAccess` | **Exists** — rename |
| `lshift`/`rshift` | `SHL`/`SHR` BinaryOp | **Exists** — just different names |
| `mod`/`div` | `Rem`/`Div` BinaryOp | **Exists** |
| `reduce-add/mul/and/or/xor` | `LoopExpr` | **Exists** — same concept |
| `decode`/`rep`/`abstract` | (none) | **New** — type conversion builtins |

---

## 5. Code Generation Impact

### 5.1 codegen-m3.scm (4241 lines)

The M3 code generator is the largest file. Key areas affected:

| Area | Lines (est.) | CHP-3 Change |
|------|-------------|--------------|
| Type expansion | ~400 | Add nat-type bounds, bits-type, enum support |
| Variable declarations | ~300 | CHP-3 uses `var x : type` (same as M3); add ghost filtering |
| Assignment codegen | ~200 | `:=` already used in output; `::` → M3 field access syntax |
| Selection codegen | ~500 | Rewrite guard structure for CHP-3's `(sel (guard cond body) ...)` |
| Loop codegen | ~300 | Add elab-loop expansion (unroll at compile time) |
| Channel operations | ~400 | send/recv largely unchanged |
| Function calls | ~300 | Add qualified-call support |
| Structure packing | ~200 | Record vs structure naming |
| Remaining | ~1600 | Mostly unchanged (block management, scheduling, M3 boilerplate) |

**Estimate: ~30% of codegen-m3.scm needs modification (1200–1500 lines).**
The remaining ~70% (M3 output formatting, block management, scheduling
infrastructure) is reusable.

### 5.2 Runtime (cspsimlib)

The simulation runtime needs **minimal changes**:

- Channel implementation: **unchanged** (same send/recv/probe semantics)
- Scheduler: **unchanged** (same suspension/resumption model)
- Process model: **unchanged** (Frame/Closure architecture applies)
- New: `assert` intrinsic (trivial — check condition, halt on failure)
- New: `print` intrinsic (already exists as `CspIntrinsics.print`)
- Ghost variables: **no runtime support needed** (ghost state is specification-only)

---

## 6. Recommendation

### 6.1 Approach: Adapter + Targeted Modifications

**Do not fork.** Instead:

1. **Write an S-expression adapter** (~300 lines Scheme) that translates
   CAST-3 elaborator output to cspc's internal format. This is the
   `convert.scm` replacement.

2. **Modify the type system** (type.scm, integer-types.scm, structs.scm)
   to support nat/int/bits subranges, enums, and qualified names (~400 lines
   changed).

3. **Update codegen-m3.scm** for CHP-3 selection syntax, elab-loop
   expansion, and qualified name resolution (~1200 lines changed).

4. **Defer verification passes** (lts.scm, product.scm, symbolic.scm,
   saturation.scm, por.scm — ~2K lines). CHP-3 verification uses Lean
   proofs, not BDD/MDD methods.

### 6.2 Estimated Effort

| Phase | Weeks | Deliverable |
|-------|-------|-------------|
| S-expression adapter | 1 | CAST-3 → cspc input conversion |
| Type system updates | 1 | nat/int/bits/enum support |
| Code generator mods | 2 | Selection, elab-loop, qualified names |
| Integration + testing | 1 | End-to-end on buffer, counter, pipeline |
| Full CAST-3 coverage | 2–3 | Generics, subcells, ghost, contracts |
| **Total** | **7–8 weeks** | |

### 6.3 Suggested Phasing

**Phase 1** (weeks 1–2): Adapter + core CHP-3. Target: buffer.cast3 compiles.
**Phase 2** (weeks 3–4): Full type system + selection + loops. Target: counter.cast3, pipeline.cast3.
**Phase 3** (weeks 5–6): Generics, subcells, qualified names. Target: fp_converter.cast3.
**Phase 4** (weeks 7–8): Ghost variables, contracts, CDB integration. Target: assume_guarantee.cast3.

---

## Appendix: File-by-File Verdict Summary

| Verdict | Count | Files |
|---------|-------|-------|
| **Unchanged** | 18 | analyze, bigint, bits, codegen, dead, debug, fold, globals, higher-order, interval, name-generator, pickle, rename, sensitivity, set-ops, setup, symbol-append, symtab |
| **Minor edits** | 15 | blocking, choose→remove, comms, cspc, do, driver, expr, fold-constants, functions, handle-assign, pack, ports, pp, simplify, structs, visit |
| **Moderate edits** | 6 | codegen-m3, inline, integer-types, loops, selection, type |
| **Major rework** | 1 | convert (→ full replacement with adapter) |
| **Rewrite/bypass** | 1 | cspbuild (→ replaced by CAST-3 module system) |
| **Defer** | 5 | lts, product, symbolic, saturation, por |
| **Remove** | 1 | choose (no ternary choose in CHP-3) |
