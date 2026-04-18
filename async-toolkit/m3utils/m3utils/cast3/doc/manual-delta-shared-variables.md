# Manual Delta: Shared Variables (replacing Straps)

Date: April 17, 2026.

---

## 1. Remove Straps

**CURRENT** (line 1382-1423): Section "Strap Ports" describes
`strap` as a type constructor for pseudo-static input ports,
with restrictions (input-only, constant within a "reset epoch").

**PROPOSED**: Remove the entire strap section.  Replace with
shared variables (below).  Remove `strap` from reserved words.
Add `shared` to reserved words.

---

## 2. Shared Variables

**PROPOSED**: Add a new section "Shared Variables" in the
Process Bodies chapter (replacing the strap section).

A **shared variable** is a variable accessible by multiple
processes without channel protocol.  The keyword `shared`
is a type constructor, like `port`:

```
type T <: process (
  -config : shared nat[0..31];
  -L      : port bits[8];
  +R      : port bits[8]
);
```

### Direction markers

All three directions are legal:

| Direction | Meaning |
|-----------|---------|
| `-`       | Read-only access |
| `+`       | Write-only access |
| `+-`      | Read-write access |

### Elaboration-time checks

The elaborator verifies basic wiring sanity:

- A shared variable with no `+` or `+-` connection has no
  writer.  Elaboration error: "shared variable has no writer."
- A shared variable with no `-` or `+-` connection has no
  reader.  Elaboration error: "shared variable has no reader."
- A shared variable where two `-` connections meet is illegal:
  two read-only ends with no writer.  Elaboration error.
- Multiple writers (`+` or `+-`) are legal but carry a proof
  obligation for race freedom.

### No protocol

Unlike `port`, a `shared` variable has no handshake, no
send/receive, no probe.  The process reads or writes it
like a local variable:

```
reveal T = process
  chp {
    var x : bits[8];
    begin
      *[ L?x; R!(x + config) ]   (* config read directly *)
    end
  }
end;
```

### No stability guarantee

The language does not enforce that a shared variable is
stable.  If the writer changes it while a reader is using
it, the behavior depends on the implementation.  Proving
that shared variables are used correctly (no races, stability
when needed) is the designer's responsibility, discharged
in Lean.

### Synthesis

A shared variable synthesizes as a plain wire or bus —
no handshake logic.  If all connections are read-only
except one constant writer, the synthesizer may optimize
it to a constant.

### Relationship to CSP shared variables

Shared variables are a standard concept in Martin's
concurrent programming framework.  CHP-3 makes them
explicit in the port signature so the type system tracks
who has access.  The proof system (Lean) verifies that
the access pattern is safe.

---

## 3. Array form

```
-lookup : array [0..15] of shared bits[8]
```

Same as port arrays — `shared T` is a type constructor,
`array [...] of shared T` is natural.

---

## 4. Reserved words

- Remove: `strap`
- Add: `shared`

---

## Summary

- Remove `strap` keyword and section
- Remove "reset epoch" concept
- Add `shared` as type constructor with all three directions
- Elaboration checks: must have writer, must have reader,
  no two read-only ends meeting
- No protocol, no stability guarantee from language
- Race freedom is a proof obligation, not a language rule
