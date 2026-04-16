# Design Study — Port Arrays

**Date:** April 16, 2026
**Author:** Agent B
**Task:** T6 — analyze port-array support in CHP-3

## Executive Summary

CHP-3's parser, S-expression schema, and a test file already support
port arrays.  The end-to-end compilation path through cast3c is the
only missing piece (cellinfo construction and channel-type resolution).
**Recommendation: ADD support — finish the implementation.**  The
design is fully specified; the remaining work is bounded and
mechanical.

---

## 1. Does FCSP have port arrays?

**Yes.**  The FCSP manual states (csp.tex §3 around lines 825–898):

> **Channel ports.** ... Channel ports may be the elements of an
> array.  (line 856)
>
> **Node ports.** ... Node ports may be the elements of an array.
> (line 878)
>
> Nodes that are members of arrays may be treated by the
> implementation as independent of each other ... (line 894)

### FCSP syntax

In a process declaration, port arrays look the same as scalar ports
but with a range suffix:

```
P (
  L[0..N-1] : -int(32)    -- N input channels
  R[0..N-1] : +int(32)    -- N output channels
)
```

### FCSP semantics

Each `L[i]` is a **distinct channel** with its own sender, receiver,
slack, and width.  Indexing with a runtime expression `L[i]` requires
`i` to be a constant or compile-time-bounded value at each
send/receive.

### FCSP usage in the wild

Inspecting `csp/src/tests/`, port arrays are extremely common:

| Test | Port array |
|---|---|
| `arrays_p0.scm` | `R out (array [0:1] channel bd(32))` |
| `loops_p.scm` | `L in (array [0:3] channel bd(32))` |
| `select_p.scm` | `L in (array [0:1] channel bd(32))` |
| `parallel_loops.scm` | similar `L[0..N-1]` |

cspc's cellinfo represents a port array as a port whose type is
`(array (range lo hi) (channel ...))`:

```scheme
(port-definition L in
  (array (range 0 3)
    (channel standard.channel.bd(32) 1 4294967296 f
      ((port-definition C out ...)
       (port-definition D out (node #t 32))))))
```

---

## 2. Where would CHP-3 use port arrays?

Port arrays are essential for:

### Routers and crossbars
```
type RouterT = process (
  port -In[0..N-1]  : packet;
  port +Out[0..N-1] : packet
);
```
A 4×4 crossbar without port arrays needs 16 distinct port names —
`Out00`, `Out01`, ..., `Out33` — which is impractical and error-prone.

### Multi-bank memory
```
type BankedMemT = process (
  port -ReqAddr[0..N-1]  : nat[32];
  port +RespData[0..N-1] : bits[32]
);
```

### Vector / SIMD ALUs
```
type VecAddT = process (
  port -A[0..LANES-1] : bits[W];
  port -B[0..LANES-1] : bits[W];
  port +R[0..LANES-1] : bits[W]
);
```
Each lane operates independently on its own channel.

### Multi-port register files
```
type RegFileT = process (
  port -ReadIdx[0..R-1]  : regname;
  port +ReadData[0..R-1] : bits[32];
  port -WriteIdx         : regname;
  port -WriteData        : bits[32]
);
```

### Mesh networks
```
type TileT = process (
  port -InN, -InE, -InS, -InW : packet;
  port +OutN, +OutE, +OutS, +OutW : packet;
  port -PE_in[0..NUM_PE-1]  : packet;  -- internal PEs
  port +PE_out[0..NUM_PE-1] : packet
);
```

### Existing CHP-3 designs that worked around the gap

`fcsp-arrays.cast3` (in cast3/cast3c/tests/) explicitly notes:
> "CHP-3 does not yet parse `port +R[2]` array-of-ports; used two
>  separate ports R0, R1 instead."

The workaround scales linearly with size and breaks for any
generically-parameterized count.

---

## 3. CHP-3 status today

| Layer | Status | Evidence |
|---|---|---|
| Parser grammar | **DONE** | `cast3.y:255` `array port_direction T_IDENT '[' range ']'` |
| Sexp schema | **DONE** | `contracts/sexp-schema.md:131` `(port-array "Name" range dir type)` |
| Parser test | **DONE** | `cast3/tests/port_array.cast3` parses and produces correct sexp |
| Manual | **PARTIAL** | Manual references arrays generally; doesn't have a dedicated port-array section |
| Elaborator (flat-design) | **UNKNOWN** | Need to verify; `port-array` is in schema but flat-design construction may need updates |
| cast3c adapter (cellinfo) | **MISSING** | `cast3c-driver.scm:148–186` only handles scalar `(port "X" dir T)` |
| cast3c adapter (body refs) | **PARTIAL** | `(array-access (id L) i)` parses fine but channel-type lookup fails |
| cast3c codegen / cspc runtime | **OK** (presumed) | cspc uses port arrays heavily; the `array` wrapper around `channel` is supported |

### Concrete failure mode

Compiling `cast3/tests/port_array.cast3` through cast3c:

```
EXCEPTION! Attempt to cdr of a non-Pair: *hash-table-search-failed*
(called from) eval (cadddr chan-decl)
(called from) eval (get-channel-type-bit-width (cadddr chan-decl))
(called from) eval (assignment-range ass port-tbl)
...
(called from) eval (close-integer-ranges!)
(called from) eval (compile6!)
```

Translation: `compile6!`'s range analysis tries to look up the
channel type for `L[3]`.  The port table built by
`cast3c-build-cellinfo` only knows about scalar `L`, not the indexed
form.  The lookup returns the not-found sentinel, which subsequent
code attempts to `cdr`.

---

## 4. Interaction with other features

### Generics
```
interface RouterT(N : nat);
  type T <: process (
    port -In[0..N-1]  : packet;
    port +Out[0..N-1] : packet
  );
end RouterT.
```

The range `0..N-1` must be elaboration-time constant after generic
instantiation.  This works naturally if generic instantiation
substitutes `N` before flat-design construction.

CHP-3's generic instantiation is currently incomplete (manual-walk
study showed 3/5 generic features compile-fail), so generic-bounded
port arrays inherit that limitation.  Constant-bounded port arrays
(`port -In[0..3]`) work without generics.

**Recommendation:** support constant-bounded port arrays first;
generic-bounded ports follow once generic instantiation is solid.

### Slack
Each element of a port array is a separate channel with its own
slack.  FCSP allows per-element slack pragmas:
```
pragma slack(L[0], 4);
pragma slack(L[1], 8);
```

CHP-3 should accept the same form.  Default: all elements share the
default slack (1).

A homogeneous override `pragma slack(L, 4)` should set slack for
all elements.

### Types
All elements of a port array share the same:
- direction (`-`, `+`, `+-`)
- type (`bits[W]`, `nat[lo..hi]`, records, etc.)
- width

Heterogeneous port bundles (different type per element) are not
supported — that requires a different feature (record-of-channels
or an interface-of-ports), out of scope for port arrays.

The element type can be ANY type CHP-3 channels support.  In
particular:
- `port -L[0..3] : record_T` — array of channels carrying records
- `port -L[0..3] : array [0..7] of nat[8]` — array of channels each
  carrying an 8-element data array.  cspc supports this; the cellinfo
  has nested `(array ... (array ... channel))`.

### Probes and selection
```
*[
  [ #L[0] -> L[0]?x; R[0]!process(x)
  : #L[1] -> L[1]?x; R[1]!process(x)
  : #L[2] -> L[2]?x; R[2]!process(x)
  : #L[3] -> L[3]?x; R[3]!process(x)
  ]
]
```
This idiom is fundamental to arbiter / merger designs.  Without port
arrays, every selection guard must be hand-enumerated (does not scale
parametrically).

For generic-bounded N, a sequential loop over the guards would be
desirable but requires elaboration-time guard enumeration — a
separate feature.

---

## 5. Implementation cost

### What's already done (~70%)

- Parser: 1 grammar production + 1 sexp output node (done)
- Sexp schema documentation (done)
- Test file (done)

### What's missing

| Task | Estimated lines | File |
|---|---|---|
| Adapter: emit `(port-definition L in (array ...))` cellinfo for `port-array` entries | ~30 | `cast3c-driver.scm:148` |
| Adapter: handle `(array-access (id L) i)` port references — resolve type through array wrapper | ~20 | `cast3c-driver.scm:cast3c-type-bit-width` |
| Range analysis: lookup port array element type | ~10 | `csp/src/symtab.scm` or wherever `get-channel-type-bit-width` lives |
| cspc compatibility check: ensure scheduler treats each `L[i]` as a separate channel | verification only | (cspc) |
| Manual: add §port-arrays subsection citing FCSP §3.x | ~20 lines tex | `cast3-manual.tex` |
| Tests: extend port_array test, add round-trip via cast3c+cm3 | ~50 | `cast3/cast3c/tests/` |

**Total estimate:** ~150 lines of code + 20 lines of doc + tests.
About 1 focused day of work for one agent.

### Risk

- **Low:** the design is already specified by FCSP and CHP-3's
  schema.  cspc's runtime supports port arrays end-to-end.
  The remaining work is mechanical adapter code.
- **Medium:** if cast3c's flat-design construction (in the
  elaborator) doesn't propagate `port-array` into process specs
  correctly, additional elaborator work is needed.  Worth a
  spike test before committing.

---

## 6. Alternatives considered

### A. Defer until generics work end-to-end

Port arrays are most useful with generic counts.  But many
production designs use fixed-size port arrays (4-port crossbar,
8-bank memory).  Constant-bounded port arrays are independently
useful and don't require generics.

**Verdict:** don't defer.  Constant-bounded support unlocks
~80% of the use cases.

### B. Skip — use multiple scalar ports

This is the current workaround.  It does not scale (`port -L0`,
`port -L1`, ..., `port -L31` for a 32-port crossbar) and breaks
parametric design.  Existing CHP-3 designs that hit this gap
(`fcsp-arrays.cast3`) document the workaround as a deficiency.

**Verdict:** skipping permanently is not viable for hardware
design language.

### C. Implement record-of-ports as a more general construct

A "port bundle" of distinct named ports could replace port arrays
for some use cases (e.g., a compass-direction tile would use
`bundle { N : packet; E : packet; S : packet; W : packet }`).
However, this doesn't help the array-indexed case (router with
runtime-indexed `Out[i]`) and isn't in FCSP.

**Verdict:** orthogonal feature.  Don't conflate with port
arrays.

---

## 7. Recommendation: ADD

**Implement port arrays in cast3c.**  The case is strong:

1. **Already 70% done** — parser, schema, test exist.  Only adapter
   and one symbol-table lookup are missing.
2. **High FCSP-porting value** — many FCSP designs use port arrays;
   without support, they cannot be ported.
3. **Multi-port designs are blocked** — routers, crossbars, banked
   memory, mesh networks all need port arrays.
4. **Bounded effort** — ~150 LOC + tests.  No new design decisions
   needed; FCSP's semantics are the spec.
5. **Low risk** — cspc's runtime already supports port arrays; the
   mechanism is well-tested.

### Phased plan

1. **Phase 1: constant-bounded port arrays** (immediate):
   - Update `cast3c-build-cellinfo` to emit array-wrapped channel
     types for `port-array` entries.
   - Update channel-type lookup to resolve `(array-access (id L) i)`
     through the array wrapper.
   - End-to-end: `cast3/tests/port_array.cast3` should compile and
     run.
2. **Phase 2: per-element pragmas** (small follow-up):
   - Allow `pragma slack(L[i], N)` to override per-element slack.
3. **Phase 3: generic-bounded port arrays** (after generic
   instantiation is solid):
   - `port -In[0..N-1]` where N is an interface parameter.
   - Range substitution happens during generic instantiation.

### What NOT to do

- Don't implement record-of-ports / port bundles in the same task
  (orthogonal feature, separate design study warranted).
- Don't change cspc shared code — port arrays already work in
  cspc.  The fix is entirely in `cast3c-driver.scm` and possibly
  `cast3c-adapter.scm`.
- Don't try to support heterogeneous port arrays (different types
  per element) — not in FCSP, not in CHP-3 schema.

---

## 8. Open questions for the next implementer

1. Does the elaborator (when it builds the flat-design from the
   AST) currently propagate `(port-array ...)` through `process`
   nodes correctly, or does it silently drop them?  Needs a
   spike test.

2. For runtime-bounded indexing `L[i]` where `i` is a non-constant
   variable, does cspc's dispatch mechanism handle it efficiently?
   FCSP designs that index runtime-bounded ports exist (e.g.,
   probe-based selection) so the answer is presumably yes, but
   verify before relying on it.

3. Is there a convention for symbolic vs concrete port array bounds
   in the schema?  Currently the schema shows `(range lo-expr hi-expr)`
   which can be either; the adapter needs to handle both.
