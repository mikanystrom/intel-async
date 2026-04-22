# Elaborator Crash Bugs

Three distinct bugs cause Scheme crashes during elaboration.
Found by the compiler stress test (April 21, 2026) — 12 files
affected across 987 tested.

---

## Bug 1: Module cache lookup receives AST node instead of string

**Files affected:** 10
**Error:** `expected a string, got: (ident Source)`
**Stack:** `string->list` ← `hash-index-function` ← `*elab-module-cache* 'retrieve intf-name`

### Root cause

`elaborate.scm` line ~320–327 extracts interface names from the
module's `exports` clause.  Three forms are handled:

```scheme
(cond
  ((string? export-entry) export-entry)           ;; "Foo"
  ((and (pair? export-entry)
        (memq (car export-entry)
              '(qualified instantiated inst-qualified)))
   (cadr export-entry))                            ;; (qualified "M" "T")
  (else export-entry))                             ;; ← BUG: falls through
```

When the parser emits `(ident "Source")` as an export entry (which
happens for subcells instance types), the `else` branch passes the
entire `(ident "Source")` pair to the hash table lookup.  The hash
function calls `string->list` on it and crashes.

### Fix

Add a case for `(ident name)`:

```scheme
((and (pair? export-entry) (eq? (car export-entry) 'ident))
 (cadr export-entry))
```

### Reproducer files

- `cast3/designs/buf_pipeline/BufPipeline.cast3`
- `cast3/designs/minimips/REFERENCE_GENERICS.cast3`
- `cast3/tests/GCDUnit.cast3`
- `cast3/tests/inline_generic_inst.cast3`
- `cast3/tests/Merge.cast3`
- `cast3/tests/MIPSTypes.cast3`
- `cast3/tests/multi_replace.cast3`
- `cast3/tests/nested_generic.cast3`
- `cast3/tests/pipeline.cast3`
- `cast3/tests/port_direction_connect.cast3`
- `cast3/tests/port_type_mismatch.cast3`

---

## Bug 2: `from X import Y` crashes when Y is private

**Files affected:** 1
**Error:** `env-from-import!: name not found in interface "Pub" "Secret"`
**Stack:** `env-from-import!` ← `process-from-import-names!`

### Root cause

`env.scm` line 175–181: `env-from-import!` calls
`interface-record-lookup` for the requested name.  If the name
is not exported by the interface (it's private), the lookup
returns `#f` and the function calls `error` — a hard crash.

This should be a semantic error (reported via `elab-error`), not
an unrecoverable crash.

### Fix

Replace `(error ...)` with `(elab-error ...)` so that elaboration
reports the error and continues rather than crashing:

```scheme
(if value
    (env-bind! env local-name value)
    (elab-error (string-append
      "Semantic error: name '" orig-name
      "' not found in interface '"
      (interface-record-name intf-record) "'.")))
```

### Reproducer

- `cast3/tests/cast_err_from_import_private.cast3`

---

## Bug 3: Generic instantiation with too few actuals crashes

**Files affected:** 1
**Error:** `Attempt to cdr of a non-Pair:()`
**Stack:** `cdr` ← `list-tail` ← generic partial application

### Root cause

`elab-util.scm` line ~429–432: when a generic is instantiated with
fewer actuals than formals (e.g., `Pair(8)` for `Pair(W, D)`), the
code enters the currying path.  This calls `list-tail` to get
remaining formals, then continues processing.  Somewhere downstream
the code does `(cdr ())` on an empty remaining list or processes
a derived interface with no body.

The specific trigger is a derived interface with no declarations:
`interface WrongCount = Pair(8); end WrongCount.` — the elaborator
enters partial application but crashes when processing the empty
derived interface body.

### Fix

Add a bounds check before the `cdr` call, or validate that partial
application of a derived interface with no body produces a valid
result.  If fewer actuals than formals in a non-currying context,
emit `elab-error` with a clear message:

```
Semantic error: generic 'Pair' requires 2 parameters but got 1.
```

### Reproducer

- `cast3/tests/wrong_generic_count.cast3`
