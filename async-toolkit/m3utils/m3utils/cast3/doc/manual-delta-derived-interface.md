# Manual Delta: Derived Interfaces

Date: April 19, 2026.

---

## Add section: Derived Interfaces

A **derived interface** binds a new name to an existing
interface with specific parameter values, and optionally
adds declarations:

```
interface WordFIFO = FIFO(WordData, 4);
end WordFIFO.
```

This defines `WordFIFO` as `FIFO` with `Elem` bound to
`WordData` and `Depth` bound to `4`.  The body of
`WordFIFO` is the body of `FIFO` with those bindings
applied.

### Additional declarations

The body between `;` and `end` may contain additional
declarations, extending the parent:

```
interface WordFIFO = FIFO(WordData, 4);
  const MAX_OCCUPANCY = 3;
  type status = { empty, partial, full };
end WordFIFO.
```

The additional declarations are merged with the parent's
exports.  The derived interface has everything the parent
has, plus the new declarations.

### Scope

The body sees the parent's exports with parameters fully
resolved.  The parent's types, constants, and procedure
signatures are all available.  There is no separate
"short form" — `end Name.` is always required, matching
all other interface declarations.

### Syntax (for BNF chapter)

```
<derived_intf> ::= 'interface' <ident> '=' <qualified_name> ';'
                   { <intf_decl> }
                   'end' <ident> '.'
```

### Terminology

This is called a **derived interface**, not an
instantiation.  It is a name binding with optional
extension, not the creation of a new entity.

### Grammar change

Remove `intf_inst_short` (the form ending with `;` and
no `end Name.`).  Only the long form is valid.

### REFERENCE file update

REFERENCE_GENERICS.cast3 uses the short form in several
places.  Update to long form:

```
(* before *)
interface FastPipe = Pipeline(8, SkidBuffer(8, 2));

(* after *)
interface FastPipe = Pipeline(8, SkidBuffer(8, 2));
end FastPipe.
```
