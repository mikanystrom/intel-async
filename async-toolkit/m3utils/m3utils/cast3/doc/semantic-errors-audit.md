# Semantic Errors Audit

**Date:** April 26, 2026
**Principle:** Semantic errors are FATAL. A compiler that tolerates semantic
errors is broken. Every warning that says "ignoring X" is telling the user
their program has a bug and then compiling it anyway.

## Summary

| Category | Count | Disposition |
|----------|-------|-------------|
| Warnings promoted to errors | 10 | Changed `elab-warning`/`display` to `elab-error`/`error` |
| Genuine advisories (kept as warnings) | 10 | Documented below with justification |
| Runtime interpreter limits | 2 | Kept as warnings (not semantic errors) |
| Design-lint style checks | ~30 | Separate tool, advisory by design |

---

## Warnings Promoted to Errors

### 1. Enum value in arithmetic (elab-typecheck.scm:417)
- **Was:** `display "WARNING: enum value 'X' used in arithmetic..."`
- **Now:** `elab-error "Enum value 'X' used in arithmetic..."`
- **Rationale:** Enums are not integers. Using them in arithmetic is a type violation.

### 2. Send type mismatch (elab-typecheck.scm:1489)
- **Was:** `elab-warning "Send type mismatch: value type X on port type Y"`
- **Now:** `elab-error "Send type mismatch: value type X on port type Y"`
- **Rationale:** Sending a value whose type doesn't match the port is a static type error.

### 3. Non-injective enum encoding (elab-typecheck.scm:2504)
- **Was:** `elab-warning "Warning: explicit encoding for type 'X' is not injective."`
- **Now:** `elab-error "Explicit encoding for type 'X' is not injective."`
- **Rationale:** Two enum values mapping to the same representation breaks decode. Always wrong.

### 4. Opaque type without revelation (elaborate.scm:741)
- **Was:** `elab-warning "Export completeness: opaque type 'X' has no revelation"`
- **Now:** `elab-error "Export completeness: opaque type 'X' has no revelation"`
- **Rationale:** Interface declares a type, module doesn't implement it. Incomplete program.

### 5. External procedure without body (elaborate.scm:748)
- **Was:** `elab-warning "Export completeness: external procedure 'X' has no body"`
- **Now:** `elab-error "Export completeness: external procedure 'X' has no body"`
- **Rationale:** Interface declares a function, module doesn't provide it. Incomplete program.

### 6. Unrecognized from-import spec (elab-resolve.scm:1146)
- **Was:** `elab-warning "elaborate warning: unrecognized from-import name spec"`
- **Now:** `elab-error "Unrecognized from-import name spec"`
- **Rationale:** Malformed AST. Parser should have rejected this; if it reaches elaboration, it's a bug.

### 7. Unexpected interpreter result status (interp.scm:3585)
- **Was:** `display "WARNING: unexpected result status 'X'"`
- **Now:** `error "Unexpected result status 'X'"`
- **Rationale:** Invalid execution state. Indicates interpreter bug, not user error. Must not continue.

### 8. Unbounded nat in synthesis (synth-rtl.scm:167)
- **Was:** `display "synth-rtl warning: unbounded nat defaults to 32 bits"`
- **Now:** `error "synth-rtl: unbounded nat cannot be synthesized"`
- **Rationale:** Silent default to 32 bits may not match intent. Require explicit bounds.

### 9. Unbounded int in synthesis (synth-rtl.scm:170)
- **Was:** `display "synth-rtl warning: unbounded int defaults to 32 bits"`
- **Now:** `error "synth-rtl: unbounded int cannot be synthesized"`
- **Rationale:** Same as #8 for signed integers.

### 10. Function not found in synthesis (synth-rtl.scm:1667)
- **Was:** Emitted `// WARNING: function X not found` as SV comment
- **Now:** `error "synth-rtl: function 'X' not found during synthesis"`
- **Rationale:** Missing function means generated SV will be wrong. Must fail, not emit broken output.

### 11. Unknown statement in synthesis (synth-rtl.scm:415)
- **Was:** `display "synth-rtl warning: skipping unknown stmt X"`
- **Now:** `error "synth-rtl: unknown statement 'X' during synthesis"`
- **Rationale:** Skipping a statement silently produces incorrect hardware. Must fail.

### 12. Unknown expression node in cast3c (cast3c-adapter.scm:569)
- **Was:** `display "cast3c warning: unknown expression node 'X'"` + pass through
- **Now:** `error "cast3c: unknown expression node 'X'"`
- **Rationale:** Passing through an unknown node produces garbage M3 code. Must fail.

---

## Genuine Advisories (Kept as Warnings)

### A1. String type on port (elab-typecheck.scm:287)
- **Message:** "port 'X' has type 'string' which is not synthesizable"
- **Why advisory:** The port declaration is valid CHP-3. Only synthesis
  rejects it. The elaborator should not block interpretation or formal
  verification.

### A2. Type inference failure on var (elab-typecheck.scm:390)
- **Message:** "Cannot infer type for variable 'X' from initializer"
- **Why advisory:** Type inference is a best-effort service. The programmer
  can add an explicit annotation. The variable declaration itself is not wrong.

### A3. Undeclared identifier in assignment (elab-typecheck.scm:452)
- **Message:** "Undeclared identifier 'X' in assignment (may be a parameter)"
- **Why advisory:** Procedure parameters and type-inferred variables may not be
  in the type environment yet. This is a limitation of the single-pass type
  checker, not a definite error.

### A4. Assignment type mismatch with rep/abstract (elab-typecheck.scm:520)
- **Message:** "Assign type mismatch... (may be valid with rep/abstract)"
- **Why advisory:** The `rep`/`abstract` type system allows controlled type
  punning. The mismatch may be intentional. Full validation requires
  representation type analysis.

### A5. Ring-to-checked assignment (elab-typecheck.scm:530)
- **Message:** "assigning ring type bits[W] to checked type nat[L..H]"
- **Why advisory:** bits and nat are mutual subtypes per the manual.
  Assignment from bits to nat is legal but loses truncation-safety
  guarantees. This is a design-intent question, not a semantic error.

### A6. Bits width narrowing (elab-typecheck.scm:548)
- **Message:** "assignment narrows bits[RW] to bits[LW]; value will be truncated"
- **Why advisory:** Truncation is defined behavior for bits types (manual §3.3).
  Narrowing is intentional in many hardware designs (e.g., extracting a field).

### A7. Undeclared identifier in expression (elab-typecheck.scm:1344)
- **Message:** "Undeclared identifier 'X' in expression (may be a procedure parameter)"
- **Why advisory:** Same rationale as A3.

### A8. Send needs runtime range check (elab-typecheck.scm:1482)
- **Message:** "Send on port 'X': value type Y may not fit in Z (runtime check)"
- **Why advisory:** The value is dynamically checked at runtime. The static
  type system cannot prove it fits, but the program is not necessarily wrong.

### A9. Multiple writers on shared variable (elab-typecheck.scm:1717)
- **Message:** "Shared variable note: 'X' has multiple writers"
- **Why advisory:** Multiple writers are legal in CHP-3 with a proof obligation
  for race freedom. The language permits this pattern for shared resources
  (arbiters, buses).

### A10. Missing port in reveal (elab-typecheck.scm:2391, 2406)
- **Message:** "Revealed process type 'X' is missing port 'Y' (may be delegated)"
- **Why advisory:** Ports can be delegated through subcell bindings. The check
  cannot see through composition boundaries.

---

## Runtime Interpreter Limits (Kept as Warnings)

### R1. Par step limit (interp.scm:2577)
- **Message:** "WARNING: par step limit reached"
- **Why kept:** This is a resource limit in the interpreter, not a semantic
  error in the program. The program may be correct but require more steps.

### R2. Loop iteration limit (interp.scm:2795)
- **Message:** "WARNING: loop iteration limit reached (N)"
- **Why kept:** Same rationale as R1. The interpreter has a configurable
  limit to prevent infinite execution during testing.

---

## Design-Lint (Separate Tool)

The `design-lint.scm` file (30+ warnings) is a style checker, not part of
the compilation pipeline. Its warnings are advisory by design. They flag
style guide violations (naming conventions, documentation gaps, etc.) but
do not affect program correctness. No changes made.

---

## Marked-Graph Warnings (Synthesis Tool)

Three warnings in `marked-graph.scm` (lines 884, 907, 950) flag synthesis
pragma issues (schedule_together cycle budget, missing transitions for
insert_skid/serialize). These are synthesis-tool warnings that indicate
the pragma cannot be applied as requested. They should arguably be errors
in a production synthesizer, but the marked-graph tool is experimental.
No changes made in this audit.

---

## Module Self-Export and Completeness (Kept as Warnings)

### E1. Module does not export like-named interface (elaborate.scm:686)
- **Why kept:** A module may legitimately export only imported types
  without re-exporting its own interface. Unusual but not wrong.

### E2. Interface has no backing module (elaborate.scm:704)
- **Why kept:** In multi-file projects, interfaces may be defined in
  library files with modules in application files. Single-file elaboration
  cannot see across file boundaries.
