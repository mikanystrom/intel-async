# Study — MIPS Coprocessor 1 (FPU) Implementation Plan

**Date:** April 16, 2026
**Author:** Agent B
**Task:** T7 — what would it take to integrate the existing CHP-3 FP
framework as MIPS CP1 (the floating-point coprocessor)?

## Executive Summary

The CHP-3 FP framework is far more mature than the MIPS implementation
needs.  We have parameterized, pipelined adders, multipliers, and FMAs
across SP/DP/HP/BF16, plus IEEE 754 conversion.  The existing minimips
already has CP0 wiring, channel-based decode dispatch, and pipeline
stages — adding CP1 is mostly **integration glue**, not new arithmetic.

Recommendation: pursue in **three tiers** spanning ~2–4 weeks total:
- **Tier 1** (1–2 days): MFC1/MTC1/LWC1/SWC1 — FPR file only
- **Tier 2** (3–5 days): SP add/sub/mul/abs/neg/mov, FCSR, RNE
- **Tier 3** (1–2 weeks): FP div, sqrt, compare/branch (BC1T/BC1F),
  cvt.s.w / cvt.w.s, all four rounding modes
- **Tier 4** (optional, ~1 week): double-precision (mostly reuses
  existing DP variants + FPR pairing)

The biggest design gaps are **fp_div**, **fp_sqrt**, and
**fp_compare** — none currently exist in the framework.

---

## 1. CP1 architecture summary

### Register file
- **32 single-precision FPRs** `$f0..$f31`, each 32 bits.
- Or **16 double-precision** pairs `$f0/$f1`, `$f2/$f3`, ...
  `$f30/$f31`, each 64 bits.  The R3000 model uses pairing; the
  R4000+ allows direct 32×64.
- For minimips, **single-precision 32×32** is the natural fit
  (matches the existing GPR file's shape and the 32-bit channel
  width).

### FCSR (Floating-Point Control/Status Register)
A 32-bit control register at index 31.  Field layout (R3000-style):

| Bits | Field | Purpose |
|---|---|---|
| 1:0 | RM | Rounding mode: 00=RNE, 01=RTZ, 10=RUP, 11=RDN |
| 6:2 | Flags (sticky) | V/Z/O/U/I — raised by any op since last write |
| 11:7 | Enable | V/Z/O/U/I — trap if both Cause and Enable set |
| 17:12 | Cause | V/Z/O/U/I/E — raised by THIS op |
| 22:18 | reserved | |
| 23 | FCC | Floating-point condition code (R3000: single bit) |
| 31:24 | reserved | |

The R4000+ extends FCC to 8 bits ([31:25, 23]); minimips can stay
with the single-FCC R3000 model.

### Instruction encoding

All CP1 instructions use **opcode 17 (010001)**.  The `rs` field
disambiguates the family:

| rs | Mnemonic | Notes |
|---|---|---|
| 00000 (0) | MFC1 | move FPR → GPR |
| 00010 (2) | CFC1 | move FCSR → GPR |
| 00100 (4) | MTC1 | move GPR → FPR |
| 00110 (6) | CTC1 | move GPR → FCSR |
| 01000 (8) | BC | branch on FCC; rt=0=F, rt=1=T |
| 10000 (16) | S | single-precision arith; `funct` selects op |
| 10001 (17) | D | double-precision arith |
| 10100 (20) | W | fixed-point (cvt.s.w, cvt.d.w) |

For `rs=S` (single), the `funct` field selects:

| funct | Op | Reuses |
|---|---|---|
| 000000 (0) | ADD.S | fp_add (single-precision) |
| 000001 (1) | SUB.S | fp_add (sign-flip B) |
| 000010 (2) | MUL.S | fp_mul |
| 000011 (3) | DIV.S | **needs fp_div (to be written)** |
| 000100 (4) | SQRT.S | **needs fp_sqrt (to be written)** |
| 000101 (5) | ABS.S | sign-bit clear |
| 000110 (6) | MOV.S | bypass (no compute) |
| 000111 (7) | NEG.S | sign-bit flip |
| 100000 (32) | CVT.S | source format → SP, via fp_convert |
| 100001 (33) | CVT.D | source format → DP, via fp_convert |
| 100100 (36) | CVT.W | SP/DP → integer (truncate or round per RM) |
| 110000–110111 (48–55) | C.cond.S | compare; condition in funct[2:0] |

Compare conditions (funct[2:0]):
- 010 EQ, 100 OLT (less-than ordered), 110 OLE, 111 ULE, etc.

### Load / store
- **LWC1** rt, off(rs) — opcode 49 (110001); load word into FPR.
- **SWC1** rt, off(rs) — opcode 57 (111001); store word from FPR.
- **LDC1** opcode 53; **SDC1** opcode 61 — double-precision; pair access.

### Branch
- **BC1F off** — branch if FCC=0; opcode 17 + rs=BC + rt=0.
- **BC1T off** — branch if FCC=1; opcode 17 + rs=BC + rt=1.
- **Delay slot** like other MIPS branches.

---

## 2. Existing CHP-3 inventory (what's already done)

### Floating-point modules (`cast3/designs/fp/`, 21 + 23 pipeline files)

| Module | Status | Reuse for CP1 |
|---|---|---|
| `fp_add.cast3` (SP) | DONE | ADD.S, SUB.S |
| `fp_add_dp.cast3` (DP) | DONE | ADD.D, SUB.D |
| `fp_add_hp.cast3` (HP) | DONE | not in CP1 |
| `fp_add_bf16.cast3` (BF16) | DONE | not in CP1 |
| `fp_add_generic.cast3` (E,M) | DONE | base for any future precision |
| `fp_add_intf.cast3` (Types) | DONE | preferred parameterization |
| `fp_mul.cast3` (SP) | DONE | MUL.S |
| `fp_mul_intf.cast3` | DONE | MUL.D, MUL.S via interface |
| `fp_fma.cast3` | DONE | not directly needed; useful for fused MADD if added |
| `fp_convert.cast3` | DONE | CVT.S.D, CVT.D.S, CVT.S.W (with int→float wrap) |
| `fp_types.cast3` | DONE | constants, FPTypes(E, M) |
| `fp_div` | **MISSING** | DIV.S, DIV.D — must be designed |
| `fp_sqrt` | **MISSING** | SQRT.S, SQRT.D — must be designed |
| `fp_compare` | **MISSING** | C.cond.S — small (compare exp+mant) |
| `fp_int_to_float` (CVT.S.W) | partially via fp_convert | needs INT→FP wrapper |
| `fp_float_to_int` (CVT.W.S) | **MISSING** | truncate or round-per-RM |

### Pipeline stages (`cast3/designs/fp/pipeline/`)

| Pipeline | Stages | Reuse |
|---|---|---|
| `fp_add_pipeline.cast3` | 6 | for performance variant |
| `fp_mul_pipeline.cast3` | 5 | for performance variant |
| `fp_fma_pipeline.cast3` | 7 | optional MADD support |

### MIPS integer (`cast3/designs/minimips/`, 11 files + pipeline/ 8 files)

| Component | Status |
|---|---|
| `mips_seq.cast3` (sequential R3000) | DONE — 21KB, full MIPS I |
| `minimips_pipeline_top.cast3` | DONE — 5-stage |
| Fetch / Decode / Execute / MemStage / Writeback | DONE |
| RegFile (32×32 GPR) | DONE — `minimips_regfile.cast3` |
| DataMem (64KB) | DONE — `minimips_datamem.cast3` |
| **CP0 wiring** (Status, Cause, EPC, MFC0, MTC0, RFE) | DONE |
| **CP1 wiring** | **MISSING** |
| FP opcodes (COP1=17, LWC1=49, SWC1=57) | **MISSING** |
| FPR file | **MISSING** |
| FCSR | **MISSING** |

The decode/execute infrastructure is well-shaped to add CP1 — the
existing CP0 path is the template.

---

## 3. Architecture: where does CP1 live?

Two options:

### A. Coupled CP1 (in-Execute)
Add an FP "compute lane" inside the existing Execute stage.  Decode
dispatches FP ops to a sub-channel; Execute waits for the FP result.

**Pros:** Simple wiring; no extra process.
**Cons:** Stalls the integer pipeline on multi-cycle FP ops.  Fights
against the existing fp pipeline modules (which assume their own
process).  Not how real CP1 works.

### B. Decoupled CP1 (parallel process) — RECOMMENDED

A separate `MipsCP1` process runs in parallel with the integer
pipeline.  Decode dispatches FP ops to CP1 via channel; CP1 reads
operands from FPR file, computes, writes back.

```
            ┌───────────┐
            │  Decode   │
            └─┬─────┬─┬─┘
              │     │ │
       int op │  fp │ │ branch-on-FCC
              │     │ │
              ▼     ▼ ▼
          ┌────────┐ ┌─────┐
          │Execute │ │ CP1 │   ◄── reads/writes FPR file
          └────┬───┘ └──┬──┘
               │        │
               ▼        ▼
            (integer  (FP writeback,
             pipeline) FCSR update)
```

**Pros:**
- Matches CHP idiom (concurrent processes connected by channels).
- Reuses the existing fp pipeline modules unmodified.
- Integer pipeline doesn't stall on FP ops.
- FCSR access is naturally serialized within the CP1 process.

**Cons:**
- More processes to manage in subcells.
- Branch-on-FCC requires CP1 → Fetch feedback channel.
- Out-of-order completion if integer and FP run truly in parallel
  — requires care in the verification model.

### C. Hybrid
CP1 lives inside Execute as a sub-process for simple ops (MFC1, MTC1,
ABS, NEG, MOV), with longer ops (ADD, MUL, DIV) dispatched to a
parallel FP unit.  Probably over-engineered for minimips.

**Recommendation:** Option B (decoupled CP1).  Aligns with CHP
philosophy and existing fp pipeline architecture.

---

## 4. Wiring sketch (Tier 2 example: SP add/sub/mul)

### New processes

1. **`minimips_fpr.cast3`** — 32×32 floating-point register file
   server.  Same shape as `minimips_regfile.cast3` but separate
   storage.

2. **`minimips_cp1.cast3`** — CP1 process.  Receives dispatched FP
   ops from Decode, reads operands from FPR file, routes to
   fp_add/fp_mul, writes back, updates FCSR.

### Modified processes

3. **`minimips_decode.cast3`** — recognize:
   - `op = OP_COP1 (17)` — extract `rs`/`rt`/`rd`/`funct`, send to CP1
   - `op = OP_LWC1 (49)` — load word, but writeback target is FPR
   - `op = OP_SWC1 (57)` — store word, but source is FPR
   - For COP1 + rs=BC: send "branch wait" to Fetch with FCC channel

4. **`minimips_writeback.cast3`** — recognize FPR-targeted writebacks
   (LWC1, MFC1) and route to FPR file instead of GPR.

5. **`minimips_fetch.cast3`** — accept BC1T/BC1F resolution via new
   FCC channel from CP1.

### New types

```cast3
type fpr_idx     = bits[5];
type fp_word     = bits[32];
type fcsr_word   = bits[32];
type rounding_mode = nat[0..3];   (* RNE/RTZ/RUP/RDN *)
type fp_flags    = bits[5];        (* V/Z/O/U/I *)

type cp1_op_enum = {
  CP1_MFC1, CP1_CFC1, CP1_MTC1, CP1_CTC1,
  CP1_BC,
  CP1_S_ADD, CP1_S_SUB, CP1_S_MUL, CP1_S_DIV,
  CP1_S_SQRT, CP1_S_ABS, CP1_S_MOV, CP1_S_NEG,
  CP1_W_CVT_S, CP1_S_CVT_W,
  CP1_C_EQ, CP1_C_LT, CP1_C_LE
};
```

### Sketch of `minimips_cp1.cast3`

```cast3
interface MinimipsCP1;
  type T <: process (
    port -DispatchOp   : cp1_op_enum;
    port -DispatchRS   : fpr_idx;       (* source 1 *)
    port -DispatchRT   : fpr_idx;       (* source 2 *)
    port -DispatchRD   : fpr_idx;       (* dest *)
    port -DispatchData : fp_word;       (* for MTC1, store ops *)
    port +ResultData   : fp_word;       (* for MFC1, load ops *)
    port +FCC          : bits[1];       (* for BC1T/BC1F *)

    (* FPR file access *)
    port +FPR_ReadIdx  : fpr_idx;
    port -FPR_ReadData : fp_word;
    port +FPR_WriteIdx : fpr_idx;
    port +FPR_WriteData: fp_word
  );
end MinimipsCP1.

module MinimipsCP1;
  reveal T = process
    chp {
      var fcsr  : fcsr_word;
      var op    : cp1_op_enum;
      var rs, rt, rd : fpr_idx;
      var a, b, result : fp_word;

      fcsr := 0;

      *[
        DispatchOp?op;
        DispatchRS?rs; DispatchRT?rt; DispatchRD?rd;

        [ op = CP1_S_ADD ->
            FPR_ReadIdx!rs; FPR_ReadData?a;
            FPR_ReadIdx!rt; FPR_ReadData?b;
            (* delegate to fp_add via subcell channel *)
            FPAdd_A!a; FPAdd_B!b; FPAdd_Mode!(fcsr & 3);
            FPAdd_Result?result; FPAdd_Flags?flags;
            FPR_WriteIdx!rd; FPR_WriteData!result;
            fcsr := update_fcsr(fcsr, flags)

        [] op = CP1_S_MUL ->
            (* analogous via FPMul subcell *)

        [] op = CP1_C_EQ ->
            FPR_ReadIdx!rs; FPR_ReadData?a;
            FPR_ReadIdx!rt; FPR_ReadData?b;
            FPCompare_Op!CMP_EQ; FPCompare_A!a; FPCompare_B!b;
            FPCompare_Result?cc;
            fcsr := set_fcc(fcsr, cc)

        [] op = CP1_BC ->
            FCC!fcc_of(fcsr)

        [] op = CP1_MFC1 ->
            FPR_ReadIdx!rs; FPR_ReadData?a; ResultData!a

        [] op = CP1_MTC1 ->
            DispatchData?a; FPR_WriteIdx!rd; FPR_WriteData!a

        (* ... etc ... *)
        ]
      ]
    }
    subcells {
      var fpadd : FPAdd.T(false)(FPAdd_A, FPAdd_B, FPAdd_Mode,
                                  FPAdd_Result, FPAdd_Flags);
      var fpmul : FPMul.T(false)(FPMul_A, FPMul_B, FPMul_Mode,
                                  FPMul_Result, FPMul_Flags);
      (* fp_compare, fp_convert as needed *)
    }
  end;
begin
end MinimipsCP1.
```

This is sketch — actual implementation needs to match the
existing minimips channel naming conventions and respect the
CHP-3 syntax exactly.

---

## 5. Effort tiers

### Tier 1 — MFC1/MTC1/LWC1/SWC1 (FPR file only)

**Goal:** Programs can move data between GPRs, FPRs, and memory but
no FP arithmetic.

**Tasks:**
- New process `minimips_fpr.cast3` (~50 lines, mostly copy of GPR
  regfile).
- Decode: add OP_COP1 with rs=MFC1/MTC1; add OP_LWC1, OP_SWC1.
- Writeback: route to FPR file when destination is FPR.
- New decoded-op type `cp1_op_enum` (small subset).
- Tests: small program that loads, moves, stores FP values.

**Effort:** 1–2 days.

**Deliverable:** mips-fp-tier1.hex test passes.

### Tier 2 — Single-precision arithmetic (ADD, SUB, MUL, ABS, NEG, MOV)

**Goal:** Run Hello-World style FP programs that compute basic
arithmetic.

**Tasks:**
- `minimips_cp1.cast3` process with dispatch logic for arithmetic
  ops above.
- Subcell `fpadd : FPAdd.T(false)` and `fpmul : FPMul.T(false)`.
- FCSR register (held inside CP1).
- Mode wiring: pass `(fcsr & 3)` to fp_add/fp_mul Mode port.
- Flags update: OR-in the per-op flags into FCSR.Flags (sticky).
- ABS, NEG, MOV: implemented inline inside CP1 (no compute unit
  needed — just bit ops).
- Tests: programs computing `f4 := f1 + f2 * f3`, abs, neg.

**Effort:** 3–5 days.

**Deliverable:** mips-fp-tier2.hex tests for SP arithmetic pass.

### Tier 3 — Full SP (DIV, SQRT, COMPARE/BRANCH, CVT, all rounding)

**Goal:** Full IEEE 754 single-precision MIPS CP1.

**Tasks:**
- **Design fp_div** — most significant new module.  Algorithms:
  - SRT division (radix-4 most common) — N/4 iterations for
    N-bit mantissa.
  - Reciprocal approximation + Newton-Raphson — fewer iterations,
    needs initial table.
  - Restoring division — simplest, slowest.
  - For minimips, 25-bit mantissa division → ~7 SRT-r4 cycles.
  - Estimate: 200–400 LOC + tests.
- **Design fp_sqrt** — second new module.
  - SRT square root (similar structure to division).
  - Or non-restoring iterative.
  - Estimate: 200–400 LOC + tests.
- **Design fp_compare** — small.  Special-case NaNs, then compare
  exponent + mantissa.  Set FCC.  Estimate: 50–100 LOC.
- **Design fp_float_to_int (CVT.W.S)** — truncate or round per RM.
  Estimate: 100–200 LOC.
- BC1T/BC1F wiring: CP1 → Fetch FCC channel; Fetch enters
  branch-resolve mode for COP1 BC.
- All four rounding modes (already supported by fp_add/fp_mul,
  just need to pass `Mode` correctly from FCSR).

**Effort:** 1–2 weeks.  Critical path: fp_div and fp_sqrt design.

**Deliverable:** Full SP MIPS CP1 ISA passes a benchmark suite
(e.g., Whetstone, Linpack-Sx).

### Tier 4 — Double precision (optional)

**Goal:** DP floating point (ADD.D, MUL.D, etc.).

**Tasks:**
- Use `FPAdd_DP`, `FPMul_DP` subcells (already exist).
- FPR pairing: rd refers to two consecutive 32-bit FPRs forming a
  64-bit value.  Read/write protocol must atomically transfer
  pairs.
- New encoding: rs=D (17) for double-precision arithmetic.
- LDC1 / SDC1 load/store.
- fp_div_dp, fp_sqrt_dp (parameterize the SP versions).
- fp_fma_dp (currently only SP exists).

**Effort:** ~1 week (much of it is parameterizing existing modules).

**Deliverable:** Programs using `double` compile and execute
correctly.

### Tier 5 — Performance / pipelined CP1 (future)

Use `fp_add_pipeline.cast3` (6-stage), `fp_mul_pipeline.cast3`
(5-stage) instead of monolithic units.  Allow back-to-back FP ops.
Add bypass network within CP1.  This is a substantial extra effort
and probably not needed for educational / verification purposes.

---

## 6. Integration with verification

CHP-3 has a Lean extraction infrastructure (`cast3/formal/`).  CP1
integration touches it as follows:

- **Procedures must be pure.**  Existing fp_add, fp_mul, fp_convert
  are pure procedures (no port access in their helper functions),
  so they extract cleanly.  fp_div and fp_sqrt should follow the
  same discipline.
- **Tasks (CP1 process) extract as CSP processes.**  The CP1
  process body is a CHP loop with channel ops; extracts as a
  trace-equivalent CSP process.
- **FCSR semantics need spec.**  IEEE 754 5.7 specifies FCSR
  behavior; the spec should be in `fp_types.cast3` or a new
  `fcsr_spec.cast3`.

---

## 7. Risks and unknowns

1. **Decode dispatch fan-out.**  Adding CP1 dispatch to Decode
   means Decode now sends to *three* possible execution units
   (Execute, MemStage, CP1) plus CP0.  The selection logic grows.
   Risk: Decode becomes the critical path.  Mitigation: pre-decode
   classification.

2. **FPR ↔ GPR data movement.**  MFC1/MTC1 moves a 32-bit value
   between register files.  Both files must have a channel for
   the cross-write; integration with Writeback's existing protocol
   needs care.

3. **Branch-on-FCC delay slot.**  BC1T/BC1F has the same delay
   slot as integer branches.  The CP1→Fetch FCC channel must be
   resolved before the delay-slot instruction executes, OR the
   delay-slot instruction must be allowed to commit speculatively.
   Easier path: stall Fetch until FCC arrives.

4. **fp_div implementation choice.**  SRT vs reciprocal vs
   restoring affects area, latency, and critical path.  No prior
   art in the project.  Recommend SRT-r4 for predictable latency
   and simple correctness proof.

5. **NaN canonicalization.**  IEEE 754 says implementations may
   canonicalize NaNs differently.  fp_add already canonicalizes;
   fp_div/sqrt/compare must follow the same convention to avoid
   propagation surprises.

6. **Generic/parametric support gap.**  fp_add and fp_mul exist
   in both monolithic (FPAdd) and parameterized
   (FPAddIntf(Types)) forms.  CP1 should use the
   interface-parameterized form to allow future precision changes
   without rewiring.  Requires CHP-3 generic instantiation to be
   solid, which the manual-walk study showed is partial.

7. **Sequential-vs-pipelined dispatch.**  minimips has a
   sequential model AND a 5-stage pipeline.  CP1 wiring differs
   between them.  Plan: implement against the sequential model
   first (simpler), then port to the pipeline.

---

## 8. Reuse summary

| What CP1 needs | Existing CHP-3 module | Reuse % |
|---|---|---|
| ADD.S, SUB.S | `fp_add.cast3` | 100% (SUB.S = ADD.S with sign flip) |
| MUL.S | `fp_mul.cast3` | 100% |
| DIV.S | (none) | needs new module |
| SQRT.S | (none) | needs new module |
| ABS.S, NEG.S, MOV.S | n/a (bit ops) | inline in CP1 |
| CVT.S.W (int→fp) | partial — needs wrapper around fp_convert | 50% |
| CVT.W.S (fp→int) | (none) | needs new module |
| C.cond.S | (none) | needs new (small) module |
| Rounding modes | already supported by fp_add/fp_mul Mode port | 100% |
| Exception flags | already supported by Flags port | 100% |
| All DP variants | `fp_add_dp.cast3`, `fp_mul_dp.cast3` | 100% (for those ops) |
| FCSR register | (none) | new state in CP1 process |
| FPR file | (none — but mirrors `minimips_regfile.cast3`) | 80% (clone + retype) |

**Gross effort estimate by tier (cumulative):**

| Tier | Scope | Cum. effort | Cum. LOC (rough) |
|---|---|---|---|
| 1 | MFC1/MTC1/LWC1/SWC1 | 1–2 days | ~150 |
| 2 | + SP ADD/SUB/MUL/ABS/NEG/MOV | 1 week | ~500 |
| 3 | + DIV/SQRT/CMP/BC/CVT, all rounding | 2–3 weeks | ~1500 |
| 4 | + DP everything | 3–4 weeks | ~2200 |

Most of the LOC is in design (fp_div, fp_sqrt) plus tests, not
boilerplate.  The CP1 dispatch process itself is ~300 LOC.

---

## 9. Recommended phased plan

1. **Phase A (Tier 1):** prove the dispatch and FPR file work end-
   to-end with a hand-assembled program that does loads, MFC1,
   MTC1, stores.  No arithmetic.

2. **Phase B (Tier 2):** wire fp_add and fp_mul subcells.  Run
   `f4 := f1 + f2 * f3` programs.  FCSR Flags accumulate.  This
   makes CP1 *useful* even if incomplete.

3. **Phase C (Tier 3a):** add fp_compare and BC1T/BC1F.
   Sufficient for predicated FP code (most benchmarks).

4. **Phase D (Tier 3b):** design fp_div and fp_sqrt as separate
   tasks with their own studies.  These are non-trivial new
   modules; treat each as a 3–5-day sub-project.

5. **Phase E (Tier 3c):** CVT.S.W, CVT.W.S, all rounding modes.

6. **Phase F (Tier 4, optional):** double precision, FPR pairing.

---

## 10. Out of scope

- Coprocessor 2 (CP2) — MIPS allows up to four coprocessors;
  minimips only needs CP0+CP1.
- 64-bit integer extensions (MIPS III/IV).
- SIMD / vector extensions (MDMX, MIPS-3D).
- TLB/MMU (CP0 in real R3000 has a TLB; minimips currently
  omits it).
- FPR file contention with MIPS R4000+ split int/fp pipeline —
  minimips uses the simpler R3000 model.
- Synthesis to RTL — this study is at the CHP architecture level
  only.

---

## 11. Conclusion

CP1 integration into minimips is **largely a wiring exercise**.  The
heavy lifting (parameterized FP arithmetic, IEEE 754 corners, all
rounding modes, all exception flags) is already done in
`cast3/designs/fp/`.  The two genuine design gaps are **fp_div** and
**fp_sqrt**, each warranting its own 3–5 day study + implementation.

A pragmatic Tier 1+2 effort (5–7 days) yields a working CP1 that
runs a meaningful subset of FP MIPS programs.  Tier 3 (an
additional 1–2 weeks) yields a complete single-precision CP1.
Double precision (Tier 4) is a follow-on that mostly reuses
existing DP variants.

This is a high-leverage project: the FP framework was built
generically partly in anticipation of exactly this integration.
