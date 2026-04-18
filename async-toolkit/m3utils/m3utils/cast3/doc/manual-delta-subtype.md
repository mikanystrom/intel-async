# Manual Delta: The Subtype Relationship

Date: April 17, 2026.

---

## 1. Process Subtype Rule — Tighten to Exact Match

**CURRENT** (line 781-785): "Process type P is subtype of Q
if every port of Q exists in P with compatible direction and
type.  P may have additional ports beyond those in Q.
Subtyping means P can be used wherever Q is expected: the
extra ports of P are simply unconnected in that context."

**PROPOSED**: Process type P is subtype of Q if P has exactly
the same ports as Q, with matching directions and compatible
types.  No extra ports are allowed.  (Unconnected ports are
dangling wires — an error in hardware.)

```
process(P) <: process(Q)   iff ports of P = ports of Q
                            (same names, same directions,
                             compatible types)
```

Port renaming is handled by `reveal T <: Q.T (R => ReadPort)`
— explicit mapping, not implicit structural matching.

Update the summary table (line 797) accordingly:

```
process(P) <: process(Q)   Ports of P = ports of Q (exact match)
```

---

## 2. bits/nat — Clarify "Mutual Subtypes"

**CURRENT** (line 774-776): "bits[W] and nat[W] share the
same value set and are mutual subtypes.  The check/truncate
distinction is a storage annotation, not a type distinction."

**PROPOSED**: Clarify that assignment compatibility is what's
meant, not full semantic equivalence:

`bits[W]` and `nat[0..2^W-1]` contain the same values.
A `bits[W]` value is assignable to a `nat[0..2^W-1]` variable
and vice versa.  The difference is overflow behavior:
- `bits[W]` truncates (wraps) on overflow.
- `nat[0..2^W-1]` checks (runtime error) on overflow.

For subtyping purposes they are compatible: either can appear
where the other is expected.  The overflow semantics depend
on the target variable's type, not the source.

---

## 3. Summary Table Update

**CURRENT**:

| Types | Rule |
|-------|------|
| `nat[a..b] <: nat[c..d]` | Iff c ≤ a and b ≤ d |
| `int[a..b] <: int[c..d]` | Iff c ≤ a and b ≤ d |
| `bits[W] <: nat[W]` | Always (same value set) |
| `process(P) <: process(Q)` | Ports of Q ⊆ ports of P |

**PROPOSED**:

| Types | Rule |
|-------|------|
| `nat[a..b] <: nat[c..d]` | Iff c ≤ a and b ≤ d |
| `int[a..b] <: int[c..d]` | Iff c ≤ a and b ≤ d |
| `bits[W] <: nat[0..2^W-1]` | Always (same value set) |
| `nat[0..2^W-1] <: bits[W]` | Always (same value set) |
| `process(P) <: process(Q)` | Ports match exactly |

Make the bits/nat relationship bidirectional and explicit.
Change process rule to exact match.
