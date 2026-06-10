# `symbol->string` Audit Report (Issue #118)

Audit of all `symbol->string` uses in the elaborator and cast3c
compiler that are used for comparison or concatenation rather than
display/error messages.

## Category A — Should use `eq?` instead

These are actual bugs or dead code where symbols are needlessly
converted to strings for comparison.

```
elaborate/src/interp-debug.scm:452 — Category A
  Context: Debug breakpoint on variable write compares converted symbol against string param.
  Current: (equal? (symbol->string (id-name (assign-lhs stmt))) varname)
  Fix: Convert varname to symbol once at registration with string->symbol, then use eq?.

elaborate/src/interp-debug.scm:472 — Category A
  Context: Debug breakpoint on channel send compares converted symbol against string param.
  Current: (equal? (symbol->string (id-name (send-chan stmt))) chan)
  Fix: Same — convert chan param to symbol once, use eq?.

elaborate/src/interp-debug.scm:480 — Category A
  Context: Debug breakpoint on channel receive compares converted symbol against string param.
  Current: (equal? (symbol->string (id-name (recv-chan stmt))) chan)
  Fix: Same — convert chan param to symbol once, use eq?.

elaborate/src/run-harness.scm:164 — Category A
  Context: Tests (string? (symbol->string ...)) which is always true.
  Current: (string? (symbol->string (id-name sexp)))
  Fix: Tautology — symbol->string always returns a string. Remove the check
       or replace with (symbol? (id-name sexp)) if the intent is to validate.
```

## Category B — Building a derived name

These use `string-append` with `symbol->string` to construct composite
names. Legitimate string manipulation, but could benefit from shared
helpers to reduce duplication.

### Composite "var.field" keys (5 sites)

All build `(string->symbol (string-append base "." field))` for
record field tracking in the set-type and range-check registries.

```
cast3c/src/cast3c-lower.scm:210-211 — Category B
  Context: Builds "var.field" symbol for chp3-is-set-expr? lookup (inline record-type path).
  Fix: Extract a shared helper (make-field-key base field).

cast3c/src/cast3c-lower.scm:251-252 — Category B
  Context: Same pattern, structure path for named record types via symtab.
  Fix: Same helper.

cast3c/src/cast3c-lower.scm:581-582 — Category B
  Context: chp3-is-set-expr? builds "var.field" key for member-access lookup.
  Fix: Same helper.

cast3c/src/cast3c-lower.scm:597-598 — Category B
  Context: lower-lookup-repr-type builds "var.field" key for repr-env lookup.
  Fix: Same helper.

cast3c/src/cast3c-lower.scm:1349-1350 — Category B
  Context: Builds "name.field" symbol for range-type registration of record fields.
  Fix: Same helper.
```

### Open-array "__len" suffix (1 site)

```
cast3c/src/cast3c-lower.scm:75 — Category B
  Context: Builds a__len symbol for open-array hidden-length parameter.
  Current: (string->symbol (string-append (symbol->string name) "__len"))
  Fix: Could use a helper (symbol-append name '__len). Low priority — single use.
```

### Enum/repr "_enum"/"_repr" suffix surgery (3 sites)

All convert a type-name symbol to string, check for "_enum" suffix,
and derive the corresponding "_repr" name.

```
elaborate/src/elab-const.scm:277 — Category B
  Context: Converts base-key to string for "_enum" suffix check and "_repr" derivation.
  Fix: Extract a shared helper (enum-name->repr-name type-name).

elaborate/src/elab-resolve.scm:853 — Category B
  Context: Same pattern — "_enum"/"_repr" suffix surgery.
  Fix: Same helper.

cast3c/src/cast3c-driver.scm:815 — Category B
  Context: Same pattern in the compiler driver.
  Fix: Same helper.
```

### Generic interface namespace key (1 site)

```
elaborate/src/elab-resolve.scm:317 — Category B
  Context: Builds "generic-interface:Foo" symbol as a namespace key.
  Current: (string->symbol (string-append "generic-interface:" (symbol->string intf-name)))
  Fix: Could use a helper (make-generic-key intf-name). Low priority.
```

### Anonymous record prefix check (1 site)

```
cast3c/src/cast3c-driver.scm:1737 — Category B
  Context: Checks if a symbol name starts with "anon_rec_" prefix.
  Current: (string=? (substring (symbol->string name) 0 9) "anon_rec_")
  Fix: Extract a predicate (anon-record-name? name).
```

### Symbol sorting (1 site)

```
cast3c/src/cast3c-driver.scm:1153 — Category B
  Context: Sorts symbols by string<? comparison (mscheme lacks symbol<?).
  Current: (string<? (symbol->string x) (symbol->string (car sorted)))
  Fix: Could add symbol<? to mscheme. Low priority — only affects capture ordering.
```

### Generic substitution alists (2 sites)

```
cast3c/src/cast3c-generics.scm:185 — Category B
  Context: Converts id-name to string for assoc lookup in value-subst (string-keyed alist).
  Current: (name (if (symbol? raw) (symbol->string raw) raw)) then (assoc name value-subst)
  Fix: Could refactor value-subst to use symbol keys with assq for O(1) comparison.

elaborate/src/elab-util.scm:574 — Category B
  Context: Builds param-alist with string keys from formal parameter symbols.
  Current: (cons (symbol->string (cadr (car fs))) (car as))
  Fix: Same — could use symbol keys throughout.
```

### Import name matching (1 site)

```
elaborate/src/elab-util.scm:279 — Category B
  Context: Compares declaration name (symbol or string) against import-name (string).
  Current: (string=? (if (symbol? decl-name) (symbol->string decl-name) decl-name) import-name)
  Fix: Convert import-name to symbol once and use eq?.
```

### Formal/process node string names (3 sites)

```
cast3c/src/cast3c-driver.scm:1314 — Category B
  Context: Converts captured variable symbol to string for formal parameter node.
  Current: (list 'formal (symbol->string cap) '+- ty)
  Fix: Formal node format expects string — consistent with parser convention.

elaborate/src/elaborate.scm:497-498 — Category B
  Context: Converts module/type symbols to strings for process descriptor nodes.
  Fix: cspc expects string-named process nodes — consistent with output format.

elaborate/src/elab-util.scm:383 — Category B
  Context: Extracts generic interface base name as string for interface-inst node.
  Fix: Building output data — consistent with node format.
```

### Dotted qualified name splitting (1 site)

```
elaborate/src/cast3-accessors.scm:166 — Category B
  Context: Splits a dotted symbol (e.g., Color.red) by scanning for '.' in string form.
  Current: (let* ((s (symbol->string qname)) ... (scan for #\.))
  Fix: String surgery inherent to the task. Could use a dedicated split-qualified-name helper.
```

### Set member enum lookup (1 site)

```
cast3c/src/cast3c-lower.scm:894 — Category B
  Context: Converts set member name to string for dot-splitting to look up enum ordinals.
  Current: (let ((ms (if (symbol? m) (symbol->string m) m)))
  Fix: String surgery to split "Type.value" — inherently string manipulation.
```

## Category C — Legitimate

~120+ sites across the codebase. All are legitimate uses:

- **Error messages**: ~60 sites across interp.scm, elab-typecheck.scm,
  elab-resolve.scm, elaborate.scm, elab-const.scm, cast3c-error.scm
- **Codegen output** (M3, SystemVerilog, Lean, CSP): synth-rtl.scm,
  extract-lean.scm, extract-sv-lean.scm, cast3c-codegen.scm,
  cast3c-rangecheck.scm, cast3c-topology.scm, marked-graph.scm
- **Display/trace formatting**: interp-debug.scm, interp.scm
- **String hash table keys**: elab-util.scm, elab-typecheck.scm
- **Filesystem paths**: elab-util.scm

No action needed for Category C sites.

## Summary

| Category | Count | Action |
|----------|-------|--------|
| A — Should use eq? | 4 | Fix: convert comparison param to symbol, use eq? |
| B — Derived names | ~20 | Low priority: extract shared helpers |
| C — Legitimate | ~120+ | No action needed |

### Recommended helpers (Category B consolidation)

1. `(make-field-key base field)` — builds `var.field` symbol (5 call sites)
2. `(enum-name->repr-name type-name)` — `_enum` → `_repr` surgery (3 call sites)
3. `(anon-record-name? name)` — checks `anon_rec_` prefix (1 call site)
