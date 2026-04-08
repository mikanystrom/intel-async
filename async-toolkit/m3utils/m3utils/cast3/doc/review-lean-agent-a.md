# Review of Agent D's Lean Formalization

**Reviewer**: Agent A (parser author)
**Date**: 2026-04-08
**Scope**: `cast3/formal/Cast3/` — Basic.lean, Syntax.lean, Examples/*.lean, Proofs/*.lean

---

## 1. Basic.lean — Core Types

**File**: `Cast3/Basic.lean` (26 lines)

**Assessment**: Correct and clean.

- `Direction` has `In | Out | InOut` — matches `sexp-schema.md`'s `-`, `+`, `+-`.
- `EncodingStrategy` has `Ord | OneHot | Gray | Explicit` — matches `(encoding-named "onehot")`, `(encoding-named "ord")`, `(encoding-named "gray")`, `(encoding-explicit ...)`.
- All identifier types (`ChanId`, `VarId`, `TypeId`, `IntfId`, `ModuleId`) are `String` abbreviations — appropriate for AST representation.

**No issues found.**

---

## 2. Syntax.lean — AST Definition

**File**: `Cast3/Syntax.lean` (254 lines)

### 2.1 Coverage Check Against sexp-schema.md

I checked every S-expression node kind against the Lean constructors:

| S-expression | Lean constructor | Status |
|---|---|---|
| `(ident "x")` | `Expr.ident` | OK |
| `(qualified "I" "n")` | `Expr.qualified` | OK |
| `(int-lit v)` | `Expr.intLit` | OK |
| `(hex-lit v)` | `Expr.hexLit` | OK |
| `(bool-lit b)` | `Expr.boolLit` | OK |
| `(string-lit s)` | `Expr.stringLit` | OK |
| `(add/sub/mul/div/mod/exp)` | `Expr.add/sub/mul/div/mod/exp` | OK |
| `(eq/ne/lt/gt/le/ge)` | `Expr.eq/ne/lt/gt/le/ge` | OK |
| `(and/or/xor)` | `Expr.and/or/xor` | OK |
| `(lshift/rshift)` | `Expr.lshift/rshift` | OK |
| `(neg/not/pos)` | `Expr.neg/not/pos` | OK |
| `(field-access)` | `Expr.fieldAccess` | OK |
| `(array-access)` | `Expr.arrayAccess` | OK |
| `(bit-range)` | `Expr.bitRange` | OK |
| `(probe)` | `Expr.probe` | OK |
| `(call/call-qualified)` | `Expr.call/callQualified` | OK |
| `(bitsize/bytesize)` | `Expr.bitsize/bytesize` | OK |
| `(first/last)` | `Expr.first/last` | OK |
| `(succ/pred)` | `Expr.succ/pred` | OK |
| `(ord/val/rep/abstract/decode)` | `Expr.ord/val/rep/abstract/decode` | OK |
| `(anon-array)` | `Expr.anonArray` | OK |
| `(reduce-add/mul/and/or/xor)` | `Expr.reduceAdd/Mul/And/Or/Xor` | OK |
| `(nat-type/nat-sugar/int-type/int-sugar)` | `TypeExpr.natType/natSugar/intType/intSugar` | OK |
| `(bits-type/sbits-type/bool-type)` | `TypeExpr.bitsType/sbitsType/boolType` | OK |
| `(int-unbounded/nat-unbounded)` | `TypeExpr.intUnbounded/natUnbounded` | OK |
| `(named-type/qualified-type)` | `TypeExpr.namedType/qualifiedType` | OK |
| `(process-type/record-type/enum-type)` | `TypeExpr.processType/recordType/enumType` | OK |
| `(set-type/array-type/channel-type)` | `TypeExpr.setType/arrayType/channelType` | OK |
| `(represents-type/branded-type)` | `TypeExpr.representsType/brandedType` | OK |
| `(port/field)` | `PortDecl.port/FieldDecl.field` | OK |
| `(formal)` | `FormalParam.formal` | OK |
| `(var-decl/var-decl-init)` | `Stmt.varDecl/varDeclInit` | OK |
| `(ghost-var-decl/ghost-var-decl-init)` | `Stmt.ghostVarDecl/ghostVarDeclInit` | OK |
| `(assign/ghost-assign)` | `Stmt.assign/ghostAssign` | OK |
| `(send/recv/skip/assert/print)` | `Stmt.send/recv/skip/assert/print` | OK |
| `(seq/par/sel/loop)` | `Stmt.seq/par/sel/loop` | OK |
| `(elab-loop/elab-par-loop)` | `Stmt.elabLoop/elabParLoop` | OK |
| `(guard)` | `Guard.guard` | OK |
| `(chan-decl/instance)` | `SubcellStmt.chanDecl/instance` | OK |
| `(elab-loop [subcell])` | `SubcellStmt.elabLoop` | OK |
| `(elab-if)` | `SubcellStmt.elabIf` | OK |
| `(alias/replace)` | `SubcellStmt.alias/replace` | OK |
| `(chp/subcells/prs/env)` | `ProcessBlock.chp/subcells/prs/env` | OK |
| `(named-env)` | `NamedEnv.namedEnv` | OK |
| `(param-interface/nat/int/bool/function)` | `GenericParam.param*` | OK |
| `(import/import-as/from-import/from-import-as)` | `ImportDecl.*` | OK |
| `(type-def/type-opaque/type-branded)` | `Decl.typeDef/typeOpaque/typeBranded` | OK |
| `(const-def)` | `Decl.constDef` | OK |
| `(func-def/func-external)` | `Decl.funcDef/funcExternal` | OK |
| `(assume/guarantee/invariant)` | `Decl.assume_/guarantee/invariant` | OK |
| `(ghost-var)` | `Decl.ghostVar` | OK |
| `(reveal/reveal-partial)` | `Decl.reveal/revealPartial` | OK |
| `(reveal ... (process ...))` | `Decl.revealProcess` | OK |
| `(interface/module/generic-*/interface-inst/module-extends)` | `TopLevel.*` | OK |
| `(cast3-file)` | `Cast3File` | OK |

**All 85+ S-expression node kinds from sexp-schema.md have corresponding Lean constructors.** No missing nodes found.

### 2.2 Structural Issues

**Issue 1**: `Syntax.lean:187` — `GenericParam.paramFunction` takes `(formals : List FormalParam) (ret : TypeExpr)` but doesn't store the formal parameter names in a way that distinguishes them from the function body's formals. This is correct for the AST but may cause confusion at the proof level. **Severity**: Low (documentation only).

**Issue 2**: `Syntax.lean:248` — `TopLevel.moduleExtends` stores `replacements : List SubcellStmt`. The sexp-schema shows `replace` as a direct child of `module-extends`, not wrapped in `SubcellStmt`. However, `SubcellStmt.replace` does exist (line 161), so using it here is a reasonable encoding. **Severity**: None (design choice).

**Issue 3**: `Syntax.lean:209` — `Decl.funcDef` takes `(body : Stmt)` as a single statement. The sexp-schema shows `(func-def "Name" (formals ...) return-type body-expr)` where body is an expression. Using `Stmt` is slightly more general than `Expr` — the grammar allows CHP statements in function bodies (e.g., selections). This is **correct** given the grammar spec's `func_decl` rule. **Severity**: None.

**No missing constructors or incorrect types found.**

---

## 3. Examples — Spot-Check Against Expected S-expressions

### 3.1 Buffer.lean vs buffer.expected.sexp

**Expected** (key fragment):
```scheme
(interface "Buffer"
  (type-opaque "T" (process-type (port "L" - (nat-sugar-type (int-lit 8))) ...)))
(module "Buffer" (exports "Buffer")
  (reveal "T" (process (chp (loop (seq (var-decl "x" ...) (recv ...) (send ...)))))))
```

**Lean** (Buffer.lean:10-16):
```lean
TopLevel.interface_ "Buffer" [] [Decl.typeOpaque "T" (TypeExpr.processType [PortDecl.port "L" Direction.In ...])]
TopLevel.module_ "Buffer" ["Buffer"] [] [Decl.revealProcess "T" [ProcessBlock.chp [Stmt.loop [Stmt.seq [...]]]]]
```

**Verdict**: Correct. Interface has empty imports `[]`, module has `exports = ["Buffer"]`, the CHP structure matches. Port direction `-` maps to `Direction.In`, `+` to `Direction.Out`. `nat-sugar-type (int-lit 8)` maps to `TypeExpr.natSugar (Expr.intLit 8)`.

### 3.2 Pipeline.lean vs pipeline.expected.sexp

**Expected** (subcells fragment):
```scheme
(subcells
  (chan-decl "mid" (channel-type (bits-type (int-lit 8))))
  (instance "s0" (qualified-type "Stage" "T") (actuals (int-lit 8) (int-lit 1)) (bindings (ident "L") (ident "mid")))
  (instance "s1" ...))
```

**Lean** (Pipeline.lean:24):
```lean
ProcessBlock.subcells [SubcellStmt.chanDecl "mid" (TypeExpr.channelType (TypeExpr.bitsType (Expr.intLit 8))),
  SubcellStmt.instance "s0" (TypeExpr.qualifiedType "Stage" "T") [(Expr.intLit 8), (Expr.intLit 1)] [(Expr.ident "L"), (Expr.ident "mid")],
  SubcellStmt.instance "s1" ...]
```

**Verdict**: Correct. Channel type, qualified type, actuals list, and bindings list all match.

### 3.3 FpConverter.lean vs fp_converter.expected.sexp

**Expected** (key fragment):
```scheme
(const-def "BIAS" (sub (exp (int-lit 2) (sub (ident "ebits") (int-lit 1))) (int-lit 1)))
```

**Lean** (FpConverter.lean:13):
```lean
Decl.constDef "BIAS" (Expr.sub (Expr.exp (Expr.intLit 2) (Expr.sub (Expr.ident "ebits") (Expr.intLit 1))) (Expr.intLit 1))
```

**Verdict**: Correct. The nested `sub(exp(2, sub(ebits, 1)), 1)` structure matches exactly.

---

## 4. Proofs/PipelineRefinement.lean

**File**: 157 lines. **No `sorry` used.**

### 4.1 Theorem Statements

| Theorem | Line | Proved | Assessment |
|---|---|---|---|
| `spec_semantics` | 103 | by rfl | Correct — unfolds definitions |
| `stage0_semantics` | 109 | by rfl | Correct |
| `stage1_semantics` | 115 | by rfl | Correct |
| `pipeline_add_identity` | 122 | by simp | Correct — `(x+1)+0 = x+1` |
| `forward_simulation` | 134 | by rw/cases/exact | **Real proof** |
| `spec_eq_stage0` | 155 | by rfl | Correct — structural equality |

### 4.2 Is the Proof Real?

**Yes.** The proof has three layers:
1. **Interpretation**: `interpretAdderLoop` extracts the addend from AST patterns — proved correct by `rfl` for each concrete term.
2. **Algebra**: `pipeline_add_identity` proves `(x+1)+0 = x+1` using `Int.add_zero`.
3. **Composition**: `forward_simulation` combines the above using `rw` and `cases` on `Option.some` injections.

**The proof is sound** but limited in scope: it only covers the specific pattern `*[L?x; R!(x+K)]` with integer constants. It does not generalize to arbitrary process compositions. This is acknowledged in the file header.

### 4.3 Minor Issue

Line 37: `pipelineFunc` applies `stageFunc k1` to `stageFunc k0 x`, which means `k0` is applied first (input side) and `k1` second (output side). This matches the pipeline topology: stage 0 (K=1) feeds into stage 1 (K=0). **Correct.**

---

## 5. Proofs/ElasticBuffer.lean

**File**: 332 lines. **No `sorry` used.**

### 5.1 Theorem Inventory

| Theorem | Line | Assessment |
|---|---|---|
| `empty_output` | 148 | Correct — rfl |
| `full_output` | 154 | Correct — rfl |
| `empty_recv` | 160 | Correct — simp unfolds FSM transition |
| `full_send` | 168 | Correct — simp |
| `full_blocks_input` | 174 | Correct — L_ready=false when Full |
| `empty_blocks_output` | 180 | Correct — R_valid=false when Empty |
| `recv_then_send_preserves_data` | 226 | **Key**: data integrity |
| `complete_round_trip` | 235 | **Key**: FSM returns to Empty after recv+send |
| `round_trip_trace` | 248 | Correct — concrete trace computation |
| `round_trip_fifo` | 257 | Correct — sent=received after round trip |
| `two_round_trips` | 272 | Correct — two-element trace |
| `two_round_trips_fifo` | 283 | Correct — FIFO for 2 elements |
| `idle_preserves_state` | 297 | Correct — case split on FSM state |
| `idle_no_event` | 302 | Correct |
| `fsm_implements_identity` | 326 | Correct — connects FSM to buffer denotation |

### 5.2 Is the Proof Real?

**Yes.** All proofs use `rfl`, `simp`, or `cases` — no `sorry`, no `native_decide` on opaque terms. The proofs:
1. Verify the FSM transition function matches the expected state machine
2. Prove data integrity (received value = sent value)
3. Prove FIFO ordering for concrete traces of length 1 and 2

### 5.3 Limitation

The proofs verify **specific finite traces** (1 and 2 round trips), not the general inductive FIFO invariant for arbitrary-length traces. The `fifoInvariant` definition (line 213) is stated but **not proved** for the general case. The file proves it holds for specific inputs, which is useful but not a complete inductive proof.

**Recommendation**: Add an inductive proof that `fifoInvariant` is preserved by `bufNext` for arbitrary states and inputs. This would close the gap between the concrete trace proofs and the general FIFO property.

---

## 6. Proofs/SlackElasticity.lean

**File**: 184 lines. **Contains 1 `sorry`.**

### 6.1 The `sorry`

Line 163-164:
```lean
theorem slack_elasticity
    (N : Network) (ch : String) (h_internal : ch ∉ N.externals)
    (inputs : DataTrace) :
    functionallyEquivalent N.externals
      (N.run inputs)
      ((insertBuffer ch N).run inputs) := by
  sorry
```

**This is acknowledged** in the file (line 157: "This is left as sorry"). The `sorry` is the general slack-elasticity theorem for arbitrary CHP networks.

### 6.2 What IS Proved

1. `single_channel_slack_elasticity` (line 93): Trivially true — `directTrace` and `bufferedTrace` are defined identically (`rfl`). This is **not a meaningful proof** because `bufferedTrace` doesn't actually route through the elastic buffer FSM. It's a definitional equality, not a behavioral one.

2. `elastic_buffer_preserves_value` (line 100): Also trivially `rfl` — it asserts a term equals itself. **Not meaningful.**

### 6.3 Assessment

The theorem **statement** at line 158 is well-formulated and documents the synthesis assumption precisely. However:

- The `insertBuffer` function (line 133) is a **no-op**: it returns `N.run` unchanged. This means `slack_elasticity` is trivially true if the implementation were filled in, but the implementation doesn't actually model buffer insertion.
- The single-channel "proof" (line 93-94) proves `rfl` on identical definitions, not a behavioral property.

**This file is a specification stub, not a proof.** The value is in the theorem statement, not the sorry'd proof or the trivial base cases. The file is honest about this (see line 176-181).

**Recommendation**: The `insertBuffer` function needs to actually model routing channel `ch` through the elastic buffer FSM from `ElasticBuffer.lean`. Without this, even removing the `sorry` would not produce a meaningful proof.

---

## 7. Summary

| Component | Assessment | Issues |
|---|---|---|
| Basic.lean | **Complete, correct** | None |
| Syntax.lean | **Complete, correct** | All 85+ sexp nodes covered |
| Examples/*.lean | **Correct** (3 spot-checked) | Match expected sexp output |
| PipelineRefinement.lean | **Real proof, no sorry** | Limited to `*[L?x; R!(x+K)]` pattern |
| ElasticBuffer.lean | **Real proofs, no sorry** | Concrete traces only, not general inductive FIFO |
| SlackElasticity.lean | **1 sorry** (general theorem) | Single-channel "proof" is trivial `rfl` |

### Overall Assessment

Agent D's formalization is **well-structured and largely correct**. The AST definition is complete — every S-expression node has a Lean constructor. The Pipeline and ElasticBuffer proofs are genuine machine-checked results. The main gaps are:

1. **SlackElasticity**: The `insertBuffer` function is a no-op, making the single-channel base case trivially true without actually connecting to the ElasticBuffer FSM. This should be fixed before the general proof is attempted.

2. **ElasticBuffer FIFO**: The general inductive FIFO invariant is stated but only verified for concrete finite traces. An inductive proof would strengthen this significantly.

3. **No sorry in the first two proof files** — this is good. The sorry in SlackElasticity is properly documented.
