# Critical Review: Cast* .m3 Implementations

Date: April 19, 2026.
Agent: B.

Review of all .m3 files in `cast3/runtime/src/` against
their .i3 interfaces and the DESIGN.md.

Build status: **0 errors, 18 warnings** (all "not used" for
constructors not yet called from within the library).

---

## 1. Does each .m3 correctly implement its .i3?

| Module | i3 declares | m3 implements | Match? |
|--------|------------|---------------|--------|
| CastObject | T concrete with typeName/toText | Empty module body | **OK** — T is concrete in .i3, no reveal needed |
| CastOrdinal | T opaque; Ord/Val/Succ/Pred/Equal/Less/LessEq | All 7 procedures | **OK** |
| CastNumeric | T opaque; 18 procedures | All 18 procedures | **OK** |
| CastInt | T opaque | REVEAL + New/NewI/CheckRange | **OK** via CastIntRep |
| CastNat | T opaque | REVEAL + New/NewI | **OK** — CastNat.T <: CastInt.T |
| CastBits | T opaque | REVEAL + New/NewI/Set | **OK** via CastBitsRep |
| CastSbits | T opaque | REVEAL + New/NewI/Set | **OK** |
| CastBool | T opaque | REVEAL + New/IsTrue | **OK** via CastBoolRep |
| CastString | T opaque | REVEAL + New/GetText | **OK** via CastStringRep |
| CastNil | T opaque | REVEAL + New | **OK** |
| CastEnum | T opaque | REVEAL + NewType/New/NewByName/OrdOf/Count | **OK** |
| CastRecord | T <: Public | REVEAL + all 4 methods + New | **OK** |
| CastArray | T <: Public | REVEAL + all 5 methods + New | **OK** |
| CastSet | T <: Public; Union/Inter/Diff | REVEAL + all 5 methods + 3 procs + New | **OK** |
| CastRepresentation | T <: Public; encode/decode | REVEAL + both methods + New | **ISSUE** — see finding #1 |
| CastSeq | T <: Public | REVEAL + all 3 methods + New | **OK** |
| CastMap | T <: Public | REVEAL + all 3 methods + New | **OK** |
| CastOption | T <: Public; Some/None | REVEAL + all 3 methods + 2 procs | **OK** |
| CastM3 | 9 procedures | All 9 procedures | **OK** |

---

## 2. Range checks (CastNat, CastInt)

### CastInt

| Check | Status |
|-------|--------|
| `CheckRange` exists | Yes (line 35) |
| `New` calls `CheckRange` | **NO** — New creates unbounded, no range check |
| `NewI` calls `CheckRange` | **NO** — NewI creates unbounded |
| Range checking on assignment | **NOT IMPLEMENTED** — there is no `Set` exported for CastInt |
| `hasLo`/`hasHi` respected | Yes, CheckRange checks both |
| `NewRanged` constructor | **MISSING** — no way to create a ranged CastInt |

**Finding #2 (HIGH)**: CastInt has no `NewRanged` constructor
and `CheckRange` is never called. There is no way to create a
range-checked integer or to enforce range on assignment. The
`hasLo`/`hasHi`/`lo`/`hi` fields exist but can never be set
to non-default values from outside CastInt.m3.

### CastNat

| Check | Status |
|-------|--------|
| `New` checks negative | Yes (line 31) |
| `NewI` checks negative | Yes (line 39) |
| `hasLo` set | Yes, always TRUE with lo=0 |
| `NewRanged` constructor | **MISSING** — no way to create nat[0..hi] |
| Upper bound checked | **NO** — `hasHi` never set to TRUE |

**Finding #3 (HIGH)**: CastNat has no `NewRanged` constructor.
The nat always has `hasHi=FALSE`. A `nat[8]` (nat[0..255])
cannot be constructed.

---

## 3. Truncation (CastBits, CastSbits)

### CastBits

| Check | Status |
|-------|--------|
| `New` truncates | Yes — `Mpz.and(r.val, v, r.mask)` (line 41) |
| `Set` truncates | Yes — `Mpz.and(self.val, v, self.mask)` (line 49) |
| `MakeMask` correct | Yes — `2^w - 1` via LeftShift and sub (lines 28-32) |
| Negative input | Mpz.and with positive mask yields non-negative — correct |
| Width 0 | `MakeMask(0)` → `2^0 - 1 = 0`, so all values truncate to 0 — **OK** |

**Correct.**

### CastSbits

| Check | Status |
|-------|--------|
| `Wrap` uses `fdiv_r` | Yes — floored remainder is always non-negative (line 31) |
| `Wrap` subtracts modulus | Yes — when tmp >= half (line 32-33) |
| Width 1 | modulus=2, half=1. `fdiv_r(v,2)` ∈ {0,1}. If >=1, sub 2 → {-1,0}. Correct: sbits[1] range is {-1, 0}. |
| Width 8 | modulus=256, half=128. Range [-128,127]. Correct. |

**Correct.**

---

## 4. CastNumeric arithmetic — unbounded results

All 18 operations create result via `CastIntRep.New(r)` which
constructs an unbounded CastInt.T (no lo/hi set). Confirmed:

- `Add`: Mpz.add → unbounded ✓
- `Sub`: Mpz.sub → unbounded ✓
- `Mul`: Mpz.mul → unbounded ✓
- `Div`: Mpz.tdiv_q (truncated toward zero) → unbounded ✓
- `Mod`: Mpz.tdiv_r (truncated remainder) → unbounded ✓
- `FloorDiv`: Mpz.fdiv_q (floored toward -∞) → unbounded ✓
- `FloorMod`: Mpz.fdiv_r (floored remainder, always ≥ 0) → unbounded ✓
- `Exp`: Mpz.pow_ui → unbounded ✓
- `Neg`, `Abs`: standard → unbounded ✓
- `And`, `Or`, `Xor`, `Not`: GMP bitwise → unbounded ✓
- `Lshift`: Mpz.LeftShift → unbounded ✓
- `Rshift`: Mpz.fdiv_q_2exp (sign-extending) → unbounded ✓

**Finding #4 (MEDIUM)**: `Div(a, 0)` returns 0 silently.
`Mod(a, 0)` also returns 0 silently. The .i3 says "b=0 returns 0"
for Div, but this is unusual — many languages make this an error.
FloorDiv/FloorMod correctly abort on zero. The asymmetry is
intentional per the .i3 comment but should be documented.

**Finding #5 (MEDIUM)**: `Not(a)` uses `Mpz.com` which
computes `-(a+1)` (bitwise complement in two's complement).
For unbounded integers, this produces negative values for positive
inputs. This is mathematically correct for two's complement but
may surprise users expecting finite-width complement. The .i3
does not specify the width — DESIGN.md says "all results are
unbounded" which implies this is correct.

---

## 5. CastArray indexing

CastArray uses CastOrdinal.T for indexing. Confirmed:

- `lo()` returns CastOrdinal.T ✓
- `hi()` returns CastOrdinal.T ✓
- `get(idx: CastOrdinal.T)` ✓
- `set(idx: CastOrdinal.T; val: CastObject.T)` ✓
- `NormIdx` computes `Mpz.sub(off, idx.getMpz(), loVal.getMpz())`
  then `Mpz.ToInteger(off)` for array indexing ✓

**Finding #6 (LOW)**: `Mpz.ToInteger(off)` will crash if the
offset exceeds M3 INTEGER range. For arrays with >2^63 elements,
this would fail. Acceptable since M3 arrays can't be that large
anyway.

---

## 6. CastM3 — the only file using M3 INTEGER for values?

CastM3.m3 is the designated boundary. However:

| File | Uses M3 INTEGER? | Context |
|------|-----------------|---------|
| CastM3.m3 | Yes — ToInteger, ToCardinal, FromInteger, FromCardinal | **OK** — this is the boundary |
| CastInt.m3 | Yes — `NewI(n: INTEGER)` | Internal constructor |
| CastNat.m3 | Yes — `NewI(n: INTEGER)`, `n < 0` check | Internal constructor |
| CastBits.m3 | Yes — `NewI(n: INTEGER; w: INTEGER)`, `width: INTEGER` | Internal constructor + width |
| CastSbits.m3 | Yes — same pattern | Internal constructor |
| CastEnum.m3 | Yes — `ordVal: INTEGER`, `OrdOf → INTEGER` | Internal ordinal position |
| CastArray.m3 | Yes — `NormIdx → INTEGER` | Internal array offset |
| CastSet.m3 | Yes — `GetOrd → INTEGER`, `nwords: INTEGER` | Internal bit operations |
| CastRecord.m3 | Yes — `FindField → INTEGER` | Internal field index |
| CastRepresentation.m3 | Yes — `ordinal: INTEGER`, `width: INTEGER` | Internal encoding map |
| CastSeq.m3 | Yes — `cnt: CARDINAL` (M3 type) | Internal element count |
| CastNumeric.m3 | Yes — `Mpz.ToInteger(b.getMpz())` for shift/exp amounts | Extracting shift count |

**Finding #7 (MEDIUM)**: DESIGN.md says "No M3 INTEGER in the
base layer" but many modules use M3 INTEGER internally for
widths, ordinals, shift amounts, and array indices. The .i3
interfaces correctly avoid INTEGER (only CastM3.i3 exposes it),
but the .m3 implementations use it pervasively. This is
acceptable per "Mpz.T hidden inside implementations" but the
DESIGN.md claim is slightly misleading.

---

## 7. Error paths — abort only?

| Module | Error mechanism | Exceptions used? |
|--------|----------------|-----------------|
| CastInt | Process.Crash | No ✓ |
| CastNat | Process.Crash | No ✓ |
| CastNumeric | Process.Crash | No ✓ |
| CastArray | Process.Crash | No ✓ |
| CastRecord | Process.Crash | No ✓ |
| CastSet | (no error paths) | N/A ✓ |
| CastEnum | Process.Crash | No ✓ |
| CastRepresentation | Process.Crash | No ✓ |
| CastSeq | Process.Crash | No ✓ |
| CastMap | Process.Crash | No ✓ |
| CastOption | Process.Crash | No ✓ |
| CastM3 | Process.Crash | No ✓ |

**All error paths use Process.Crash. No exceptions.** ✓

**Finding #8 (LOW)**: `Mpz.ToInteger` can raise a checked
runtime error (M3 assertion) if the value doesn't fit in INTEGER.
This happens in CastNumeric.Exp, CastNumeric.Lshift,
CastNumeric.Rshift, CastArray.NormIdx, CastM3.ToInteger, and
CastM3.ToCardinal. These would produce a runtime assertion
rather than a Process.Crash with a descriptive message. Consider
wrapping with FitsInteger checks.

---

## 8. toText() quality

| Module | toText() output | Quality |
|--------|----------------|---------|
| CastInt | `Mpz.Format(val)` e.g. "42" | **OK** — decimal |
| CastNat | `Mpz.Format(val)` e.g. "42" | **OK** |
| CastBits | `Mpz.Format(val)` e.g. "255" | **IMPROVEMENT**: Should show hex for hardware types, e.g. "0xFF" |
| CastSbits | `Mpz.Format(val)` e.g. "-1" | **OK** — signed decimal |
| CastBool | "true" / "false" | **OK** |
| CastString | `"\"" & val & "\""` e.g. `"hello"` | **OK** |
| CastNil | "nil" | **OK** |
| CastEnum | `Atom.ToText(desc.values[ordVal])` | **OK** — shows name |
| CastRecord | `name {field=val, ...}` | **OK** |
| CastArray | `array[lo..hi]{elem, ...}` | **OK** |
| CastSet | `{0, 3, 7}` (ordinal numbers) | **IMPROVEMENT**: Should show enum names |
| CastSeq | `seq[elem, ...]` | **OK** |
| CastMap | `map{key => val, ...}` | **OK** |
| CastOption | "some(val)" / "none" | **OK** |
| CastRepresentation | "represents(name, W bits)" | **OK** |

---

## 9. m3makefile completeness

| What | In m3makefile? |
|------|---------------|
| CastObject | Module ✓ |
| CastOrdinalRep | interface ✓ |
| CastOrdinal | Module ✓ |
| CastNumeric | Module ✓ |
| CastIntRep | interface ✓ |
| CastInt | Module ✓ |
| CastNat | Module ✓ |
| CastBitsRep | interface ✓ |
| CastBits | Module ✓ |
| CastSbits | Module ✓ |
| CastBoolRep | interface ✓ |
| CastBool | Module ✓ |
| CastStringRep | interface ✓ |
| CastString | Module ✓ |
| CastNil | Module ✓ |
| CastEnum | Module ✓ |
| CastRecord | Module ✓ |
| CastArray | Module ✓ |
| CastSet | Module ✓ |
| CastRepresentation | Module ✓ |
| CastSeq | Module ✓ |
| CastMap | Module ✓ |
| CastOption | Module ✓ |
| CastM3 | Module ✓ |
| CastPort | interface ✓ |
| AtomCastPort table | Table ✓ |
| CastChannel | interface ✓ |
| CastProcess | Commented out ✓ (requires external deps) |
| CastProcessRep | Commented out ✓ |
| libm3 import | ✓ |
| mpz import | ✓ |

**Finding #9 (LOW)**: CastSbits has no Rep interface. Its
`New`, `NewI`, and `Set` are not exported — nobody outside
CastSbits.m3 can create sbits values. Same issue as CastEnum,
but CastEnum at least exports its constructors via the .m3
module body. CastSbits constructors are completely inaccessible.

---

## 10. Compilation issues

The library **compiles with 0 errors** and 18 warnings.

All warnings are "not used" for local procedures (constructors
like `New`, `NewI`, `Set`, etc.) that are not called from within
the library itself. These are intended to be called by the
compiler/interpreter but have no callers yet.

**Finding #10 (LOW)**: The `<*NOWARN*>IMPORT CastOrdinalRep`
pragma in every .m3 file suppresses the "not used" warning for
the import. The import is needed to bring the REVEAL of
CastOrdinal.T into scope, not to call any CastOrdinalRep
procedure directly. This is correct M3 practice for revelation
imports.

---

## Summary of Findings

| # | Module | Issue | Severity |
|---|--------|-------|----------|
| 1 | CastRepresentation | `Decode` creates `NEW(CastEnum.T)` without setting `desc` or `ordVal` — returned enum is uninitialized | **HIGH** |
| 2 | CastInt | No `NewRanged` constructor; `CheckRange` never called; range fields unused | **HIGH** |
| 3 | CastNat | No `NewRanged` constructor; upper bound can never be set | **HIGH** |
| 4 | CastNumeric | `Div(a, 0)` returns 0 silently; asymmetric with FloorDiv which aborts | **MEDIUM** |
| 5 | CastNumeric | `Not(a)` on unbounded integers produces negative values; semantics may surprise | **MEDIUM** |
| 6 | CastArray | `Mpz.ToInteger` in NormIdx limits array size to INTEGER range | **LOW** |
| 7 | Various | M3 INTEGER used internally despite DESIGN.md claiming "no M3 INTEGER" | **MEDIUM** |
| 8 | Various | `Mpz.ToInteger` can raise M3 assertion instead of Process.Crash | **LOW** |
| 9 | CastSbits | No Rep interface — constructors inaccessible from outside | **HIGH** |
| 10 | Various | `<*NOWARN*>IMPORT` pattern is correct but worth documenting | **LOW** |
| 11 | CastSet.toText | Shows ordinal numbers, not enum names | **LOW** |
| 12 | CastBits.toText | Shows decimal, not hex | **LOW** |
| 13 | CastOrdinal.Val | Ignores `like` parameter — returns `n` unchanged | **MEDIUM** |
| 14 | CastOrdinal.Succ/Pred | Always returns CastInt, loses type (e.g., succ of CastEnum returns CastInt not CastEnum) | **MEDIUM** |
| 15 | CastEnum.GetMpz | `Mpz.NewInt(ordVal)` allocates on every call — no caching | **LOW** |
| 16 | CastMap.FindKey | Uses toText() for key comparison — structural equality not object identity | **LOW** — by design but surprising |
| 17 | CastNat.m3 line 45 | `EVAL CastIntRep.NewI` in module body — evaluates to a procedure value, discarded. Harmless but odd. | **LOW** |
| 18 | CastProcess.m3 | References `CastType` (deleted) and `CspCompiledProcess`, `CspScheduler`, `DynamicInt` (external). Correctly excluded from build. | **INFO** |

### By Severity

| Severity | Count |
|----------|-------|
| HIGH | 4 |
| MEDIUM | 5 |
| LOW | 8 |
| INFO | 1 |
| **Total** | **18** |

### Top Actions

1. Add `NewRanged` to CastIntRep.i3 and wire CheckRange (#2, #3)
2. Fix CastRepresentation.Decode to initialize the returned enum (#1)
3. Add CastSbitsRep.i3 with New/NewI/Set constructors (#9)
4. Make CastOrdinal.Succ/Pred preserve the input type (#14)
5. Make CastOrdinal.Val respect the `like` parameter (#13)
