# Elaborator Module System Review — April 19, 2026

Source files reviewed:
- `elaborate.scm` (4011 lines) — main pipeline
- `env.scm` (305 lines) — scope/environment model
- `generics.scm` (343 lines) — generic instantiation
- `types.scm` (766 lines) — type representation

## 1. Module Self-Export Enforcement

**Implemented: YES (warning, not error).**

Pass 4.8 (line 2214) checks that each module's own name appears in
its `exports` list.  It uses `qname-base-name` to extract the base
name from potentially qualified export entries.

```scheme
(if (not (member mod-name exported-base-names))
    (elab-warning "Module 'X' does not export its like-named interface."))
```

**Issues:**
- **Warning, not error.**  The manual says "A module always exports
  its like-named interface" (§7.4, line 1283).  This should be a
  hard error, not a warning.  An uncaught self-export violation
  means the module body can reference names from an interface that
  it doesn't own.
- **Only checks the explicit `exports` clause.**  If a module has
  no `exports` clause (parser produces `(exports "ModName")` by
  default), the check trivially passes.  This is correct — the
  parser ensures the implicit self-export.
- **Does not check that the like-named interface EXISTS.**  If
  `module Foo;` is declared but `interface Foo;` is not, the check
  doesn't catch it.  Pass 4.9 partially covers this (see below).

## 2. Completeness Check

**Implemented: YES (warning, not error).**

Pass 4.9 (line 2233) checks that every interface in the current
compilation unit has a backing module:

```scheme
(if (not (member intf-name module-names))
    (elab-warning "Completeness: interface 'X' has no backing module..."))
```

**Issues:**
- **Warning, not error.**  The manual says "If no module exports a
  given interface, elaboration fails" (§7.4, line 1323).  This
  should be a hard error.
- **Local scope only.**  Only checks interfaces declared in the
  CURRENT file (`decls`), not imported interfaces.  An imported
  interface with no backing module anywhere is not caught.
- **Does not account for demand-loaded modules.**  If a module was
  loaded via `resolve-file-import!` into `*elab-module-cache*`, it
  is not checked against the interface list.
- **Generic interfaces excluded.**  `(generic-interface ...)` decls
  are filtered by `(eq? (car d) 'interface)`, so only concrete
  interfaces are checked.  This is correct — a generic is a
  template, not a reachable interface.

Pass 4.95 (line 2251) checks export completeness: every exported
opaque type must have a reveal, every exported external procedure
must have a body.  This is implemented correctly with one issue:

- **Only checks `type-opaque` and `func-external`.**  Procedure
  signatures (`proc-forward`) declared in the interface are NOT
  checked for matching module-level procedure definitions.  A
  `procedure foo(...)` in the interface with no `procedure foo(...) =`
  in the module is not caught.

## 3. Demand-Driven Elaboration

**Implemented: YES, but with significant limitations.**

The demand-driven mechanism (`resolve-import-name!` → `resolve-file-import!`,
lines 189-243) works as follows:

1. When `import X` is encountered and `X` not in env, search for
   `X.cast3` in the search path.
2. Parse with `cast3fe`, cache result.
3. Call `register-file-decls!` to register all declarations.
4. Cycle detection via `*elab-loading-files*` stack.

**Issues:**
- **No module elaboration for imported files.**  `register-file-decls!`
  (line 246) registers interfaces, generics, and interface-insts from
  imported files, but does NOT process modules.  Modules are cached in
  `*elab-module-cache*` (line 309) but their reveals are never
  processed by the main `elaborate` function.  This means imported
  processes have no CHP bodies in the flat-design output.
- **Fallback re-registration is quadratic.**  When an import name is
  not found, the code (lines 1950-1957) re-registers ALL cached
  files:
  ```scheme
  (for-each (lambda (key) (register-file-decls! ...))
            (*elab-parsed-files* 'keys))
  ```
  This is O(n²) in the number of imported files.
- **File search uses `system` calls.**  Subdirectory search
  (line 121) shells out to `ls -d ... 2>/dev/null > /tmp/...`.
  This is fragile and slow.
- **No topo-ordering of imported modules.**  Modules from imported
  files are processed in file order, not dependency order.

## 4. Parameterized Exports

**Partially implemented.**

The export processing (lines 2000-2023) handles parameterized export
entries via `qname-base-name`:

```scheme
(let ((intf-name
       (cond
        ((string? export-entry) export-entry)
        ((and (pair? export-entry)
              (memq (car export-entry)
                    '(qualified instantiated inst-qualified)))
         (cadr export-entry))
        (else export-entry))))
  ...)
```

**Issues:**
- **Only extracts the base name.**  For `(instantiated "Buffer" (actuals (int-lit 32)))`,
  it extracts `"Buffer"` and looks it up in `global-env`.  But the
  generic `Buffer` and the concrete `Buffer(32)` are different
  entities.  If `Buffer(32)` was instantiated as `Buffer32`, the
  lookup for `"Buffer"` finds the generic, not the instantiation.
- **The grammar doesn't allow parameterized exports.**  The
  parser's `export_list` uses `qualified_name`, which is only
  `T_IDENT` or `T_IDENT '.' T_IDENT` — no parenthesized forms.
  So `(instantiated ...)` export entries never actually appear
  from the parser.  The elaborator code handles them, but the
  parser never produces them.  This is dead code.

## 5. Reveal Scope: Non-Transitive

**Not implemented.**

The manual says (§7.3.3, line 1262): "Revelations are not transitive
(following M3): if interface A imports interface B which reveals T,
A sees the revelation only if A imports B directly."

The elaborator does not track reveal scope at all.  Reveals are
processed in Pass 3 (lines 2038-2054) and immediately turned into
`(process ...)` entries in the flat-design output.  There is no
mechanism to restrict the visibility of a reveal to the importing
scope.  All reveals are globally visible.

**Impact:** In a multi-file design, a revelation in module B would
be visible to module A even if A doesn't import B.  This violates
the M3 information-hiding discipline.  In practice, this is not a
correctness issue for the flat-design output (which is a fully
expanded process graph), but it means the elaborator does not detect
certain scope violations.

## 6. Module begin..end Execution

**Not implemented.**

The manual says (§7.1, line 1198): "The `begin`..`end` section
contains elaboration-time initialization code... It is executed
exactly once, before the first access to any name in the module's
exported interfaces."

The elaborator does not process the `begin..end` body of modules at
all.  The parser produces it (visible in the parsed S-expression),
but the elaborator ignores it.  Module-level initialization code
(assigning to module variables, running assertions) is not executed.

**Impact:** Any design that relies on module initialization will
silently produce incorrect results.  Currently no tests exercise
this feature.

## 7. Import Resolution

**Implemented: YES, with multi-strategy file search.**

The file resolution pipeline (`find-source-file`, line 93):

1. `name.cast3` (exact name — most common)
2. `Name.cast3` (PascalCase, same as #1 if name IS PascalCase)
3. `name.cast3` (lowercased)
4. One-level subdirectory search for each variant

**Issues:**
- **`interface-name->filename` is identity.**  Line 76:
  `(string-append name ".cast3")`.  No case conversion.  The
  docstring (line 73) says "No case conversion" which matches the
  manual (§13.1, line 1554: "the file name must match the interface
  or module name exactly").  But `find-source-file` ALSO tries
  lowercased names (line 96: `string-downcase`), which contradicts
  the "exact match" claim.  The lowercased fallback is a silent
  deviation from the spec.
- **Cycle detection uses string comparison.**  `*elab-loading-files*`
  is a list of name strings, and cycle detection uses `member`
  (which uses `equal?` → `string=?`).  This is correct.
- **Cache uses hash table.**  `*elab-parsed-files*` is a
  `string-hash-table`, providing O(1) lookups.  Good.
- **`file-exists?` uses exception handling.**  Line 164: opens the
  file and catches the error if it doesn't exist.  Works in mscheme
  but is not elegant.

## 8. Qualified Name Resolution

**Implemented: YES.**

`env-lookup-qualified` (env.scm, line 151) resolves `Foo.T` by:
1. Looking up `Foo` in the imports alist
2. Looking up `T` in the resulting interface record

Dot disambiguation (line 1798) checks that an import name doesn't
collide with a local binding:

```scheme
(define (check-dot-ambiguity! env name context)
  (let ((binding (env-lookup-local env name))
        (import  (env-lookup-import env name)))
    (if (and binding import)
        (elab-error ...))))
```

**Issues:**
- **Only checked in modules, not interfaces.**  The disambiguation
  check is called after module imports/exports (line 2027) but NOT
  after interface imports (in `build-interface-record`).  An
  interface that imports `Foo` and also declares `type Foo = ...`
  would not be caught.
- **Only checks innermost scope.**  `env-lookup-local` only checks
  the module's own scope, not parent scopes.  If a parent scope has
  a binding and the child imports an interface with the same name,
  no ambiguity is detected.  However, M3's scoping rule says inner
  scope shadows outer scope, so this may be intentional.
- **No check for qualified names in type expressions.**  The
  elaborator resolves `(qualified-type "Foo" "T")` in `resolve-type`
  but does not check for ambiguity at that point.

## 9. Generic Instantiation

**Implemented: YES, with semantic substitution.**

`generics.scm` implements the full generic instantiation pipeline:

1. `prepare-actuals`: normalizes interface/value/function params
2. `env-substitute`: creates child scope with formals bound
3. `sexp-substitute`: walks the body, replacing formal references
4. `instantiate-generic`: orchestrates the pipeline, with memoization

**Issues:**
- **Memoization uses alist, not hash table.**  `*generic-memo*` is
  a plain alist (line 37).  Lookups are O(n) in the number of
  previous instantiations.  For large designs with many generic
  instances this could be slow.
- **`sexp-substitute` only handles four node types.**  Lines 183-210:
  `qualified`, `qualified-type`, `named-type`, `ident`.  Other node
  types that might reference formal parameter names (e.g., `const-def`
  with the formal as a value) are handled by the recursive walk, but
  if a formal name appears as a raw string (not wrapped in `ident`),
  it won't be substituted.
- **Partial application (currying) supported in `process-interface-inst!`.**
  Lines 363-380: if fewer actuals than formals, a new generic with
  the remaining formals is created.  This is a useful extension
  beyond standard M3.  Not documented in the manual.
- **`instantiate-generic` in generics.scm vs `process-interface-inst!`
  in elaborate.scm.**  Two separate instantiation paths exist.  The
  generics.scm path (`instantiate-generic`) uses `sexp-substitute`
  for syntactic replacement.  The elaborate.scm path
  (`process-interface-inst!`, line 343) uses `resolve-generic-body`
  which does semantic resolution (evaluating consts, resolving types).
  The two paths may produce different results for complex generics.
  **This is a latent bug** — the elaborate.scm path is used for
  demand-loaded imports, while generics.scm is used for the batch
  instantiation tests.

## Summary Table

| Feature | Status | Severity |
|---------|--------|----------|
| Self-export enforcement | Warning, not error | Medium |
| Completeness check | Warning, local only | Medium |
| Demand-driven elaboration | Works, no module bodies | High |
| Parameterized exports | Dead code (parser doesn't produce) | Low |
| Reveal non-transitivity | Not implemented | Low |
| Module begin..end | Not implemented | Medium |
| Import resolution | Multi-strategy, mostly correct | Low |
| Dot disambiguation | Modules only, not interfaces | Low |
| Generic instantiation | Semantic, with memo; dual paths | Medium |

## Recommendations (not implemented, report only)

1. **Self-export and completeness: upgrade to errors.**  The manual
   says these are errors, not warnings.
2. **Process imported modules.**  The flat-design is incomplete
   without CHP bodies from imported files.  This is the "biggest
   blocker" noted in CLAUDE.md.
3. **Unify generic instantiation paths.**  The elaborate.scm and
   generics.scm paths should converge to avoid semantic divergence.
4. **Add disambiguation to interfaces.**  Extend `check-dot-ambiguity!`
   to `build-interface-record`.
5. **Remove dead parameterized-export code.**  The parser doesn't
   produce `(instantiated ...)` in export lists, so the handler in
   the elaborator is unreachable.
6. **Implement module begin..end.**  Even a no-op implementation
   that warns on non-empty bodies would catch user errors.
