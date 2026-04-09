# cspc Compiler Port Study — Phase 0 + Phase 1 Analysis

**Author**: Agent A (parser author)
**Date**: 2026-04-08 (Phase 0), updated 2026-04-08 (Phase 1 mapping)
**Scope**: Feasibility analysis + concrete porting guide for cspc (CSP→M3 compiler) to CHP-3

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

## 2. cspc Architecture Overview

### 2.1 Entry Points

| Entry point | File | Purpose |
|-------------|------|---------|
| `compile-csp! "name1" "name2" ...` | codegen-m3.scm | Top-level: compile list of process files to M3 |
| `drive! "system.sys"` | driver.scm | Full build: system file → M3 + simulation harness |
| `do-compile-m3! name` | codegen-m3.scm | Single process: load → compile → codegen |
| `loaddata! name` | cspc.scm | Load a `.scm` parse tree from disk |
| `compile!` | passes.scm | Run all 9 compilation phases on loaded process |
| `do-m3!` | codegen-m3.scm | Code-generate `text9` → Modula-3 source |

### 2.2 Compilation Pipeline

```
load-csp → switch-proc! → desugar-prog → compile1!..compile9! → do-m3!
```

| Phase | Function | Passes applied | Notes |
|-------|----------|---------------|-------|
| load | `loaddata!` | `load-csp`, `switch-proc!` | Read `.scm` file, extract funcs/structs/inits/body |
| desugar | `desugar-prog` | `convert-stmt` (in convert.scm) | CSP sexp → internal AST (the **adapter target**) |
| compile1 | `compile1!` | `uniquify-loop-dummies` | Rename loop vars to unique names |
| compile2 | `compile2!` | handle-assign, handle-send, inline, remove-do, remove-choose, selection, unfold-loops | Main desugaring: assignments, selections, loops |
| compile3 | `compile3!` | convert-send/recv-struct, fold-constants | Struct packing, constant folding |
| compile4 | `compile4!` | fold-constants, constantify-constant-vars | More constant propagation |
| compile5 | `compile5!` | sequentialize-parallels, dead-code, simplify, unroll-loops | Parallel sequentialization, cleanup |
| compile6 | `compile6!` | simplify, pack/unpack copies, integer-range-analysis, type-proposal | Type inference phase |
| compile7 | `compile7!` | insert-block-labels, simplify | Block structure extraction |
| compile8 | `compile8!` | scan-stmt, simplify | Block scan + final simplification |
| compile9 | `compile9!` | remove-empty-blocks | Final cleanup |
| codegen | `do-m3!` | m3-emit-* procedures | Emit Modula-3 code from `text9` |

### 2.3 Internal Data Structures

The cspc input format (produced by `cspfe` Java parser):

```scheme
("ProcessName"
 (csp
  (func1 func2 ...)                     ;; function definitions
  (struct1 struct2 ...)                  ;; structure definitions
  (ref-parents ...)                      ;; inheritance (ref)
  (decl-parents ...)                     ;; inheritance (decl)
  ((portdecl ...) (portdecl ...) ...)    ;; port declarations (inits)
  (sequence stmt1 stmt2 ...))            ;; body
 (cellinfo "name" "type" () ()))
```

The CAST-3 elaborator output:

```scheme
(flat-design
 (process "ModName" "TypeName"
  (ports (port "L" - (nat-type 0 255)) ...)
  (chp (seq stmt1 stmt2 ...))
  (subcells (chan-decl ...) (instance ...) ...)))
```

---

## 3. Complete S-Expression Node Mapping

### 3.1 Statement Nodes

| cspc internal | CAST-3 / CHP-3 | Structural change | Adapter action |
|---------------|-----------------|-------------------|----------------|
| `(sequence s1 s2 ...)` | `(seq s1 s2 ...)` | Rename only | `sequence` → `seq` |
| `(parallel s1 s2 ...)` | `(par s1 s2 ...)` | Rename only | `parallel` → `par` |
| `(assign lhs rhs)` | `(assign lhs rhs)` | **Same** | No change |
| `(assign-operate op lhs rhs)` | (none — desugared before adapter) | Expand to `(assign lhs (op lhs rhs))` | Pre-expand or handle in adapter |
| `(send chan val)` | `(send chan val)` | **Same** | No change |
| `(recv chan var)` | `(recv chan var)` | **Same** | No change |
| `(var1 (decl1 name type))` | `(var-decl "name" type)` | Different structure | Restructure: extract name string, translate type |
| `(var1 (decl name type init))` | `(var-decl-init "name" type init)` | Different structure | Restructure: extract name, translate type+init |
| `(if (g1 body1) (g2 body2) ...)` | `(sel (guard g1 body1...) (guard g2 body2...) ...)` | New `guard` wrapper, no det/nondet distinction | Wrap each pair in `(guard ...)` |
| `(nondet-if (g1 body1) ...)` | `(sel (guard g1 body1...) ...)` | Unified with `if` | Same as `if` above |
| `(do (g1 body1) ...)` | `(loop (sel (guard g1 body1...) ...))` | `do` = `loop` wrapping `sel` | Wrap in `(loop (sel ...))` |
| `(nondet-do (g1 body1) ...)` | `(loop (sel (guard g1 body1...) ...))` | Same as `do` | Same transform |
| `(loop stmts ...)` | `(loop stmts ...)` | **Same** | No change |
| `(eval expr)` | (removed) | No expression-statement in CHP-3 | Strip — side-effect-free in CHP-3 |
| `(sequential-loop idx range stmt)` | `(elab-loop "idx" (range lo hi) stmt)` | New `(range lo hi)` wrapper | Restructure range, convert body |
| `(parallel-loop idx range stmt)` | `(elab-par-loop "idx" (range lo hi) stmt)` | New `(range lo hi)` wrapper | Restructure range, convert body |
| `(structdecl ...)` | (none — types in interface) | Structures declared in interface, not CHP | Strip from CHP body |
| `(skip)` | `(skip)` | **Same** | No change |
| (none) | `(ghost-var-decl "name" type)` | **New in CHP-3** | Generate for ghost vars |
| (none) | `(ghost-var-decl-init "name" type expr)` | **New in CHP-3** | Generate for ghost vars |
| (none) | `(ghost-assign lval expr)` | **New in CHP-3** | Generate for ghost state |
| (none) | `(assert expr)` | **New in CHP-3** | Generate for assertions |
| (none) | `(print expr)` | **New in CHP-3** | Generate for debug prints |

### 3.2 Expression Nodes

| cspc internal | CAST-3 / CHP-3 | Structural change | Adapter action |
|---------------|-----------------|-------------------|----------------|
| `(id "x")` | `(ident "x")` | Rename only | `id` → `ident` |
| `(+ a b)` | `(add a b)` | Rename only | `+` → `add` |
| `(- a b)` | `(sub a b)` | Rename only | `-` → `sub` |
| `(- a)` (unary) | `(neg a)` | Rename only | `-` unary → `neg` |
| `(* a b)` | `(mul a b)` | Rename only | `*` → `mul` |
| `(/ a b)` | `(div a b)` | Rename only | `/` → `div` |
| `(% a b)` | `(mod a b)` | Rename only | `%` → `mod` |
| `(** a b)` | `(exp a b)` | Rename only | `**` → `exp` |
| `(== a b)` | `(eq a b)` | Rename only | `==` → `eq` |
| `(!= a b)` | `(ne a b)` | Rename only | `!=` → `ne` |
| `(< a b)` | `(lt a b)` | Rename only | `<` → `lt` |
| `(> a b)` | `(gt a b)` | Rename only | `>` → `gt` |
| `(<= a b)` | `(le a b)` | Rename only | `<=` → `le` |
| `(>= a b)` | `(ge a b)` | Rename only | `>=` → `ge` |
| `(& a b)` | `(and a b)` | Rename only | `&` → `and` |
| `(\| a b)` | `(or a b)` | Rename only | `\|` → `or` |
| `(^ a b)` | `(xor a b)` | Rename only | `^` → `xor` |
| `(<< a b)` | `(lshift a b)` | Rename only | `<<` → `lshift` |
| `(>> a b)` | `(rshift a b)` | Rename only | `>>` → `rshift` |
| `(&& a b)` | `(and a b)` | Merge with `&` | Both map to `and` |
| `(\|\| a b)` | `(or a b)` | Merge with `\|` | Both map to `or` |
| `(not a)` | `(not a)` | **Same** | No change |
| `(probe ch)` | `(probe ch)` | **Same** | No change |
| `(array-access arr idx)` | `(array-access arr idx)` | **Same** | No change |
| `(member-access obj fld)` | `(field-access obj "fld")` | Rename; field is string | `member-access` → `field-access` |
| `(structure-access obj fld)` | `(field-access obj "fld")` | Merge with member-access | Same as above |
| `(bits base min max)` | `(bit-range base hi lo)` | Rename + reorder | `bits` → `bit-range`, swap min/max order |
| `(apply func arg ...)` | `(call "func" arg ...)` | Rename, func is string | `apply` → `call` |
| (none) | `(call-qualified "Intf" "func" arg ...)` | **New** | Handle qualified calls |
| `(call-intrinsic func arg ...)` | `(call "func" arg ...)` | Merge with `apply` | Map to `call` |
| `(loop-expression idx range op expr)` | `(reduce-OP "idx" (range lo hi) expr)` | Split by operator | Map op → `reduce-add`/`reduce-mul`/etc. |
| `(recv-expression ch)` | (removed) | CHP-3: recv is statement only | Split into `(recv ch tmp); tmp` |
| `(peek ch)` | (removed) | Not in CHP-3 | Error or desugar |
| Integer literal (raw number) | `(int-lit N)` | Wrap in node | Wrap: `42` → `(int-lit 42)` |
| Boolean literal (`#t`/`#f`) | `(bool-lit true/false)` | Wrap in node | Wrap: `#t` → `(bool-lit true)` |
| String literal | `(string-lit "text")` | Wrap in node | Wrap |
| (none) | `(qualified "Intf" "name")` | **New** | Generate for qualified refs |
| (none) | `(hex-lit N)` | **New** | Generate for hex literals |
| (none) | `(succ expr)` / `(pred expr)` | **New** | Enum successor/predecessor |
| (none) | `(ord expr)` | **New** | Enum ordinal value |
| (none) | `(val expr type)` / `(rep expr type)` | **New** | Type conversion |
| (none) | `(abstract expr)` / `(decode expr type)` | **New** | Encoding ops |
| (none) | `(bitsize type)` / `(bytesize type)` | **New** | Type size queries |
| (none) | `(first type)` / `(last type)` | **New** | Range bound queries |
| (none) | `(anon-array e1 e2 ...)` | **New** | Array literals |

### 3.3 Type Nodes

| cspc internal | CAST-3 / CHP-3 | Structural change | Adapter action |
|---------------|-----------------|-------------------|----------------|
| `(integer const signed width interval)` | `(nat-type lo hi)` or `(int-type lo hi)` or `(bits-type W)` | Split by signed/unsigned | Map: unsigned→`nat-type`, signed→`int-type`; or `bits-type` if pure bitfield |
| `(boolean const?)` | `(bool-type)` | Drop const flag | Simplify |
| `(string const?)` | `(string-lit ...)` | Only used as literals | No type equivalent needed |
| `(array extent elemtype)` | `(array-type lo hi elemtype)` | Range is explicit lo..hi | Extract lo/hi from extent |
| `(structure const? typename)` | `(record-type (field "f1" t1) ...)` | Different structure | Look up fields, build record-type |
| `(channeltype name dir)` | `(channel-type data-type)` | Channel carries data type, not name+dir | Restructure |
| `(node ...)` / `(node-array ...)` | Not in CHP-3 | Internal to cspc | Remove |
| (none) | `(nat-sugar-type W)` | **New** | Generate for `nat[W]` |
| (none) | `(int-sugar-type W)` | **New** | Generate for `int[W]` |
| (none) | `(sbits-type W)` | **New** | Generate for `sbits[W]` |
| (none) | `(enum-type "v1" "v2" ...)` | **New** | Generate for enumerations |
| (none) | `(set-type base)` | **New** | Generate for set types |
| (none) | `(branded-type inner)` | **New** | Generate for branded types |
| (none) | `(represents-type abs enc)` | **New** | Generate for encoding types |
| (none) | `(named-type "Name")` | **New** | Generate for named type refs |
| (none) | `(qualified-type "Intf" "Name")` | **New** | Generate for qualified type refs |
| (none) | `(process-type (port ...) ...)` | **New** | Processes are types in CHP-3 |

### 3.4 Direction Mapping

| cspc internal | CAST-3 / CHP-3 | Notes |
|---------------|-----------------|-------|
| `in` | `-` | Input port |
| `out` | `+` | Output port |
| `inout` | `+-` | Bidirectional |
| `none` | (omitted) | No direction |

### 3.5 Top-Level Structure Mapping

| cspc internal | CAST-3 / CHP-3 | Notes |
|---------------|-----------------|-------|
| `("ProcName" (csp ...) (cellinfo ...))` | `(flat-design (process "Mod" "T" (ports ...) (chp ...) (subcells ...)))` | Complete restructure |
| `(csp funcs structs refs decls inits body)` | `(process ... (chp body) ...)` | Body extraction; funcs/structs move to interface |
| `(cellinfo name type () ())` | `(ports (port "name" dir type) ...)` | Port info restructured |

### 3.6 Intermediate Forms (cspc-internal only)

These are generated during compilation and have **no CHP-3 equivalent**. They remain
internal to the compiler and don't need mapping:

| Node | Purpose | Affected passes |
|------|---------|----------------|
| `local-if` | Selection without event waiting | selection.scm → codegen |
| `waiting-if` | Event-driven selection | selection.scm → codegen |
| `while` | Polling loop for waiting-if | selection.scm → codegen |
| `label` / `goto` | Block structure labels | compile7/8 |
| `lock` / `unlock` | Synchronization | selection.scm |
| `waitfor` | Event wait | selection.scm |
| `increment` / `decrement` | Desugared to assign-operate | compile2 |

---

## 4. Pass-Level Impact Analysis

### 4.1 Which Passes Work As-Is

These passes operate on generic AST patterns (assign/usage analysis, interval
arithmetic, dead code) and are **node-name agnostic** because they use
accessor functions rather than direct pattern matching:

| Pass | File | Reason |
|------|------|--------|
| Dead code elimination | dead.scm | Uses variable reference sets |
| Interval arithmetic | interval.scm | Pure math on ranges |
| Variable rename | rename.scm | Symbol substitution |
| Symbol table visitor | symtab.scm | Generic tree walk |
| Sensitivity analysis | sensitivity.scm | Expression dependency sets |
| Higher-order utils | higher-order.scm | Pure Scheme utilities |
| Bigint arithmetic | bigint.scm | Number manipulation |

### 4.2 Passes Needing Node-Name Updates

These passes pattern-match on node tags (`car` of S-expressions) and need the
rename table from §3.1/§3.2 applied:

| Pass | File | Nodes affected | Effort |
|------|------|---------------|--------|
| AST visitor | visit.scm | All statement/expression tags in `case` dispatches | ~50 renames |
| Simplifier | simplify.scm | `sequence`→`seq`, `parallel`→`par` | ~10 renames |
| Pretty printer | pp.scm | Display names | ~20 renames |
| Loop accessors | loops.scm | `sequential-loop`→`elab-loop`, `loop-expression`→`reduce-*` | ~15 renames |
| Do removal | do.scm | `do`/`nondet-do` → `loop`+`sel` | ~10 renames |
| Expression utils | expr.scm | Operator name predicates (`+`→`add`, etc.) | ~25 renames |

### 4.3 Passes Needing Structural Changes

These passes need more than renaming — the S-expression structure itself changes:

| Pass | File | Change needed | Effort |
|------|------|--------------|--------|
| **S-expr converter** | convert.scm | **Full replacement**: write new `cast3-to-cspc` adapter | ~400 lines |
| Selection handling | selection.scm | Rewrite guard extraction: `(guard expr body)` vs bare `(g b)` pairs | ~100 lines |
| Assignment handling | handle-assign.scm | `field-access` via `::` (vs `.`), new `var-decl`/`var-decl-init` split | ~60 lines |
| Function inlining | inline.scm | Direction on formals (`-`/`+`/`+-`), `field-access` | ~40 lines |
| Constant folding | fold-constants.scm | Add `exp` (`**`), qualified const lookup | ~30 lines |
| Integer types | integer-types.scm | `nat-type`/`int-type`/`bits-type` vs single `integer` | ~80 lines |
| Type predicates | type.scm | Add `nat-type?`, `int-type?`, `bits-type?`, `enum-type?`, etc. | ~60 lines |
| Code generator | codegen-m3.scm | Selection codegen, elab-loop, qualified names, new type mapping | ~1200 lines |
| System builder | cspbuild.scm | **Bypass**: replaced by CAST-3 module system + elaborator | 0 (skip) |

---

## 5. The Adapter: `cast3-to-cspc.scm`

### 5.1 Entry Point

```scheme
;; Convert CAST-3 elaborator output to cspc internal format.
;; Input:  (flat-design (process "Mod" "T" (ports ...) (chp ...) ...))
;; Output: ("Mod" (csp () () () () (inits ...) (seq ...)) (cellinfo ...))
(define (cast3-to-cspc flat-design) ...)
```

### 5.2 Key Transforms

1. **Wrapper restructure**: Extract `(process ...)` from `(flat-design ...)`,
   build `("ProcName" (csp ...) (cellinfo ...))` wrapper.

2. **Port extraction**: `(ports (port "L" - (nat-type 0 255)) ...)` →
   `(cellinfo ...)` format with `(decl "L" "in" (integer #f 8 (0 255)))`.

3. **Statement conversion**: Recursive walk applying rename table (§3.1).
   Key non-trivial transforms:
   - `(sel (guard g body...) ...)` → `(if (g body) ...)` or `(nondet-if ...)`
   - `(var-decl-init "x" type val)` → `(sequence (var1 (decl1 "x" type)) (assign (id "x") val))`
   - `(elab-loop ...)` → `(sequential-loop ...)` with range restructuring

4. **Expression conversion**: Recursive walk applying rename table (§3.2).
   Key non-trivial transforms:
   - `(int-lit N)` → raw integer `N`
   - `(bool-lit true)` → `#t`
   - `(ident "x")` → `(id "x")`
   - `(call-qualified "I" "f" ...)` → `(apply I.f ...)`
   - `(field-access obj "fld")` → `(member-access obj fld)` (string → symbol)

5. **Type conversion**:
   - `(nat-type lo hi)` → `(integer #f W (lo hi))` where W = ceil-log2(hi+1)
   - `(int-type lo hi)` → `(integer #t W (lo hi))` where W = bits needed
   - `(bits-type W)` → `(integer #f W (0 2^W-1))`
   - `(bool-type)` → `(boolean #f)`
   - `(record-type ...)` → `(structure #f "RecName")` + struct table entry
   - `(enum-type ...)` → `(integer #f W (0 N-1))` (encode as integer for now)
   - `(array-type lo hi elem)` → `(array (lo hi) elem-type)`

### 5.3 Estimated Size

~400 lines of Scheme: ~150 for statement conversion, ~120 for expression
conversion, ~80 for type conversion, ~50 for top-level restructuring.

---

## 6. Prioritized Task List

### Phase 1: Core Adapter (week 1) — Target: buffer.cast3 compiles

| # | Task | File(s) | Est. lines | Depends on |
|---|------|---------|-----------|------------|
| 1.1 | Write `cast3-to-cspc.scm` core: top-level wrapper restructure | new file | 50 | — |
| 1.2 | Statement conversion: `seq`, `par`, `assign`, `send`, `recv`, `skip`, `var-decl` | cast3-to-cspc.scm | 80 | 1.1 |
| 1.3 | Expression conversion: `ident`, `int-lit`, `bool-lit`, `add`/`sub`/..., `not` | cast3-to-cspc.scm | 100 | 1.1 |
| 1.4 | Type conversion: `nat-type`, `bits-type`, `bool-type` → `integer`/`boolean` | cast3-to-cspc.scm | 60 | 1.1 |
| 1.5 | Port extraction: `(ports ...)` → cellinfo format | cast3-to-cspc.scm | 40 | 1.4 |
| 1.6 | Integration: hook adapter into `loaddata!` as alternative input path | cspc.scm | 30 | 1.1–1.5 |
| 1.7 | Update `visit.scm` case dispatches for new node names (if not using adapter) | visit.scm | 50 | — |

### Phase 2: Selection + Loops (week 2–3) — Target: counter.cast3, pipeline.cast3

| # | Task | File(s) | Est. lines | Depends on |
|---|------|---------|-----------|------------|
| 2.1 | Selection conversion: `sel`+`guard` → `if`/`nondet-if` | cast3-to-cspc.scm | 40 | 1.2 |
| 2.2 | Loop conversion: `loop` wrapping `sel` for `do`-style | cast3-to-cspc.scm | 30 | 2.1 |
| 2.3 | `elab-loop` → `sequential-loop` conversion | cast3-to-cspc.scm | 30 | 1.2 |
| 2.4 | Adapt `selection.scm` guard extraction for new structure | selection.scm | 100 | 2.1 |
| 2.5 | Adapt `handle-assign.scm` for `field-access` (`::` → `.`) | handle-assign.scm | 60 | 1.3 |
| 2.6 | Update `fold-constants.scm` for new operator names | fold-constants.scm | 30 | 1.3 |

### Phase 3: Rich Types + Qualified Names (weeks 4–5) — Target: fp_converter.cast3

| # | Task | File(s) | Est. lines | Depends on |
|---|------|---------|-----------|------------|
| 3.1 | Add `enum-type?`, `set-type?`, `branded-type?` predicates | type.scm | 40 | — |
| 3.2 | Update `integer-types.scm` for `nat-type`/`int-type`/`bits-type` with bounds | integer-types.scm | 80 | 1.4 |
| 3.3 | Qualified name support in `call-qualified` → M3 qualified call | codegen-m3.scm | 100 | 1.3 |
| 3.4 | Record type (`record-type` → `structure`) with `::` field access | type.scm, structs.scm | 60 | 1.4 |
| 3.5 | Array type: explicit `lo..hi` range in `array-type` | type.scm, codegen-m3.scm | 40 | 1.4 |
| 3.6 | `reduce-add`/`mul`/`and`/`or`/`xor` → `loop-expression` | cast3-to-cspc.scm | 40 | 2.3 |
| 3.7 | `bit-range` handling (hi:lo order vs min:max) | expr.scm, codegen-m3.scm | 30 | 1.3 |

### Phase 4: Code Generator Modernization (weeks 5–6) — Target: gcd.cast3

| # | Task | File(s) | Est. lines | Depends on |
|---|------|---------|-----------|------------|
| 4.1 | Rewrite selection codegen for `(sel (guard ...))` structure | codegen-m3.scm | 500 | 2.4 |
| 4.2 | Add elab-loop expansion (compile-time unrolling) in codegen | codegen-m3.scm | 200 | 2.3 |
| 4.3 | Update type expansion: `nat-type` → M3 subrange, `bits-type` → CARDINAL | codegen-m3.scm | 200 | 3.2 |
| 4.4 | Enum codegen: M3 enumeration types | codegen-m3.scm | 100 | 3.1 |
| 4.5 | `assert` / `print` intrinsics in codegen | codegen-m3.scm | 50 | 1.2 |

### Phase 5: Ghost + Contracts (weeks 7–8) — Target: assume_guarantee.cast3

| # | Task | File(s) | Est. lines | Depends on |
|---|------|---------|-----------|------------|
| 5.1 | Ghost variable stripping (remove from compiled code, preserve for verification) | cast3-to-cspc.scm | 40 | 1.2 |
| 5.2 | Contract extraction (assume/guarantee → CDB-3 metadata) | new file | 100 | — |
| 5.3 | Subcells → M3 process instantiation | codegen-m3.scm | 200 | 3.3 |
| 5.4 | Module extends/replace in code generator | codegen-m3.scm | 150 | 5.3 |

### Deferred (not needed for initial port)

| Task | File(s) | Reason |
|------|---------|--------|
| LTS extraction | lts.scm | CHP-3 uses Lean proofs |
| Product composition | product.scm | CHP-3 uses Lean proofs |
| Symbolic checking | symbolic.scm | CHP-3 uses Lean proofs |
| MDD saturation | saturation.scm | CHP-3 uses Lean proofs |
| Partial-order reduction | por.scm | CHP-3 uses Lean proofs |

---

## 7. Pass Inventory (unchanged from Phase 0)

### 7.1 Core Compiler (14 files, ~8K lines)

| File | Lines | Purpose | CHP-3 Impact | Verdict |
|------|-------|---------|--------------|---------|
| `cspc.scm` | 1663 | Main orchestrator: desugaring, pass ordering, compile! | Input format adapter needed; pass ordering unchanged | **Minor edits** |
| `passes.scm` | 200 | Pass definitions and compile1!–compile9! | Pass list unchanged | **Minor edits** |
| `setup.scm` | 148 | Module loading, path initialization | Path changes only | **Unchanged** |
| `driver.scm` | 45 | High-level pipeline: loaddata!, compile!, do-m3! | Interface change for CAST-3 input | **Minor edits** |
| `convert.scm` | 436 | S-expression → CspAst conversion | **Replaced** by `cast3-to-cspc.scm` | **Replace** |
| `cspbuild.scm` | 767 | System builder (.sys files, cspfe invocation) | Replace with CAST-3 module system | **Bypass** |
| `codegen.scm` | 177 | Pre-codegen cleanup (var1 filtering) | Unchanged | **Unchanged** |
| `codegen-m3.scm` | 4241 | M3 code generator | Type mapping changes, selection codegen, qualified names | **Moderate edits** |
| `fold-constants.scm` | 668 | Constant folding | New: `exp` operator, qualified constants | **Minor edits** |
| `handle-assign.scm` | 460 | Assignment decomposition | `field-access` via `::`, `:=` | **Minor edits** |
| `inline.scm` | 254 | Function inlining (copy-in/copy-out) | Direction on formals, `field-access` | **Moderate edits** |
| `selection.scm` | 439 | Selection/guard implementation | New `(guard ...)` wrapper structure | **Moderate edits** |
| `blocking.scm` | 682 | Block extraction, suspension points | Add `assert`, `print`, `ghost-assign` | **Minor edits** |
| `simplify.scm` | 110 | Flatten par/seq, remove trivial constructs | `seq`/`par` renames | **Minor edits** |
| `dead.scm` | 106 | Dead code elimination | Unchanged | **Unchanged** |

### 7.2 Analysis & Transformation (12 files, ~2K lines)

| File | Lines | Purpose | CHP-3 Impact | Verdict |
|------|-------|---------|--------------|---------|
| `analyze.scm` | 97 | Variable reference analysis | Unchanged | **Unchanged** |
| `vars.scm` | 654 | Variable assignment tracking | Ghost variables, multi-name var decls | **Minor edits** |
| `type.scm` | 171 | Type predicates and constructors | Add `bits-type?`, `nat-type?`, `enum-type?`, etc. | **Moderate edits** |
| `expr.scm` | 140 | Expression type inference | `field-access`, `lshift`/`rshift`, `mod`/`div` | **Minor edits** |
| `integer-types.scm` | 105 | Integer range tracking | `nat-type`/`int-type`/`bits-type` subrange model | **Moderate edits** |
| `interval.scm` | 453 | Interval arithmetic | Unchanged | **Unchanged** |
| `structs.scm` | 120 | Structure field introspection | `record-type` with `::` access | **Minor edits** |
| `functions.scm` | 90 | Function declaration accessors | Direction on formals (`-`/`+`/`+-`) | **Minor edits** |
| `loops.scm` | 185 | Loop expression accessors | `elab-loop`, `reduce-*` | **Moderate edits** |
| `symtab.scm` | 53 | Symbol table visitor | Unchanged | **Unchanged** |
| `rename.scm` | 95 | Variable renaming | Unchanged | **Unchanged** |
| `do.scm` | 99 | do/nondet-do removal | `loop` + `sel` structure | **Minor edits** |

### 7.3 Utilities + Verification + Remaining

(Unchanged from Phase 0 — see Appendix.)

---

## Appendix A: File-by-File Verdict Summary

| Verdict | Count | Files |
|---------|-------|-------|
| **Unchanged** | 18 | analyze, bigint, bits, codegen, dead, debug, fold, globals, higher-order, interval, name-generator, pickle, rename, sensitivity, set-ops, setup, symbol-append, symtab |
| **Minor edits** | 14 | blocking, comms, cspc, do, driver, expr, fold-constants, functions, handle-assign, pack, ports, pp, simplify, structs, vars, visit |
| **Moderate edits** | 6 | codegen-m3, inline, integer-types, loops, selection, type |
| **Replace** | 1 | convert (→ `cast3-to-cspc.scm`) |
| **Bypass** | 1 | cspbuild (→ CAST-3 module system) |
| **Defer** | 5 | lts, product, symbolic, saturation, por |
| **Remove** | 1 | choose (no ternary choose in CHP-3) |

## Appendix B: Quick Reference — Operator Rename Table

For mechanical find-and-replace in the codebase (expression nodes):

```
+   → add         -   → sub (binary), neg (unary)
*   → mul         /   → div
%   → mod         **  → exp
==  → eq          !=  → ne
<   → lt          >   → gt
<=  → le          >=  → ge
&   → and         |   → or
&&  → and         ||  → or
^   → xor         <<  → lshift
>>  → rshift      not → not (unchanged)
```

For structural nodes:

```
sequence        → seq
parallel        → par
id              → ident
member-access   → field-access
structure-access→ field-access
bits            → bit-range
apply           → call
call-intrinsic  → call
if              → sel (with guard wrappers)
nondet-if       → sel (with guard wrappers)
do              → loop wrapping sel
nondet-do       → loop wrapping sel
var1            → var-decl / var-decl-init
eval            → (remove)
recv-expression → (remove: desugar to recv + temp)
peek            → (remove: not in CHP-3)
```
