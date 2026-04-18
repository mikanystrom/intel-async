# Manual Delta: Appendix — Modula-3 Interoperability

Date: April 18, 2026.

---

## Add Appendix: M3 Interop

### Scope

CHP/CAST code can call M3 procedures. M3 code does not
call CHP. The binding is one-way.

### M3 Type Interfaces

Each CHP-3 type has a corresponding M3 interface. All
share a common parent:

```
CastType        — abstract parent (M3 object type)
  CastNat       — checked natural (nat[lo..hi])
  CastInt       — checked integer (int[lo..hi])
  CastBits      — truncating unsigned (bits[W])
  CastSbits     — truncating signed (sbits[W])
  CastBool      — boolean
  CastString    — string
  CastRecord    — record (fields accessible by name)
  CastArray     — array (indexed)
  CastEnum      — enumeration value
  CastRepresentation — represents encoding
  CastSet       — set of enum
  CastProcess   — process handle
  CastChannel   — channel handle
```

Exact M3 interface definitions TBD. Standard M3 OOP:
`CastType` is the root object type; each variant is a
subtype with type-specific methods.

### External Procedure Declaration

The interface declares a normal procedure signature —
it does not know or care that the implementation is in M3:

```
interface CrcUtils;
  procedure crc32(-data : bits[32]; -poly : bits[32]) : bits[32];
end CrcUtils.
```

The module provides the external binding using the
`external` keyword and a qualified M3 procedure name:

```
module CrcUtils;
  external procedure crc32(-data : bits[32]; -poly : bits[32]) : bits[32]
    = Modula3CrcInterface.Crc32;
begin
end CrcUtils.
```

Clients import `CrcUtils` and call `CrcUtils.crc32(...)`
like any other procedure.  The external binding is a
module-level implementation detail, invisible to clients.

### Binding Mechanism

The `= QualifiedM3Name` syntax binds the CHP-3 procedure
to a specific M3 `PROCEDURE`.  The M3 procedure's
parameter and return types use the `Cast*` interfaces:

```modula3
PROCEDURE Crc32(data, poly: CastBits.T): CastBits.T =
BEGIN
  (* ... *)
  RETURN result;
END Crc32;
```

### M3 Library Imports and Build Integration

TBD.  This section will cover:

- How the `m3makefile` imports M3 interfaces and links
  CHP-3 compiled code with M3 libraries (compiled path —
  standard M3 build system, nothing special).
- How the interpreter registers external procedures
  before running a design (interpreted path — the host
  environment must load the M3 library and populate the
  interpreter's external-procedure namespace).

### Elaboration-Time and Execution-Time

External procedures are callable at both elaboration time
(in `const` expressions, module initialization) and
execution time (from CHP process bodies). The M3
implementation must be available at elaboration time if
the procedure is used in constant expressions.

### Restrictions

- External procedures must not access ports (no send,
  receive, or probe). They are pure computations.
- Side effects in M3 (I/O, logging) are permitted but
  invisible to the formal semantics.
- External tasks (with port access) are legal but the
  M3 implementation must interact with the channel
  runtime — rarely needed.
- The elaborator reports an error if an external
  procedure is declared but not found in the registry.

### Ghost Types

Ghost-only types also have M3 representations:

```
CastSeq       — seq of T (ghost sequence)
CastMap       — map from K to V (ghost map)
CastOption    — option T (ghost nullable)
```

These are used when external procedures operate on
ghost state (e.g., trace analysis, specification
checking).

### Example

```
interface CrcUtils;
  external procedure crc32(
    -data : bits[32]; -poly : bits[32]
  ) : bits[32];
end CrcUtils.
```

Used in CHP:

```
import CrcUtils;
...
chp {
  var d : bits[32];
  begin
    L?d;
    R!(CrcUtils.crc32(d, 0x04C11DB7))
  end
}
```

The M3 side:

```modula3
PROCEDURE Crc32(data, poly: CastBits.T): CastBits.T =
VAR result: CastBits.T;
BEGIN
  (* CRC computation using CastBits methods *)
  RETURN result;
END Crc32;
```
