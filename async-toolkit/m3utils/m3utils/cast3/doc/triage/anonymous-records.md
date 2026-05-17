# Anonymous Record Types

Date: 2026-05-16

## What Are Anonymous Records?

Anonymous records are inline record type expressions used directly in variable
declarations without defining a named type first:

```
var x : record a : bits[8]; b : bool; end;    (* anonymous *)

type R = record a : bits[8]; b : bool; end;   (* named *)
var x : R;                                     (* uses named type *)
```

## Tests

| Test | Status | Error |
|------|--------|-------|
| rec-anon-var | FAIL (build-error) | `expected a string, got: a` |
| rec-anon-multi | FAIL (build-error) | `expected a string, got: a` |

## Syntax in the Grammar

Anonymous records ARE in the grammar and parse correctly:

```yacc
var_decl   T_VAR ident_list ':' type_expr ';'
type_expr  → record_end
record_end → T_RECORD field_list T_END
```

## Parser Output (Correct)

The parser successfully produces:
```scheme
(var1 (decl1 (id x) (record-type (field a (integer #f #f 8 ())) (field b (boolean #f))) none))
```

Field names are emitted as **symbols** (e.g., `a`, `b`).

## Compilation Error

Both tests produce:
```
ERROR: cast3c -c: expected a string, got: a
```

Stack trace:
```
(called from) eval (list 'id (string->symbol (cadr f)))
(called from) eval (convert-type-to-csp ty)
(called from) eval (chp3-lower-stmt ...)
```

## Root Cause

**Location:** `cast3/elaborate/src/cast3-to-csp.scm` line 598

When `convert-type-to-csp` processes a `(record-type ...)` node:

1. It first tries to match the record against `symtab-all-record-types` by field names
2. For anonymous records (never registered as named types), no match is found
3. Falls through to the `else` branch which processes fields manually
4. At line 598: `(list 'id (string->symbol (cadr f)))` — calls `string->symbol` on `(cadr f)`
5. But `(cadr f)` is the field name, which the parser emits as a **symbol** (not string)
6. `string->symbol` expects a string argument → `"expected a string, got: a"`

## Comparison with Named Records

Named records work because:
1. `type R = record ...` goes through the type-def elaboration path
2. Gets registered in the symtab
3. When `convert-type-to-csp` encounters `(named-type R)`, it looks up `R` in
   `symtab-record-fields` and returns `(structure #f R)` directly
4. Never reaches the field-processing code at line 598

## Fix Required

Two issues in `cast3-to-csp.scm`:

1. **Immediate bug:** Line 598 calls `string->symbol` on a value that may be a symbol.
   Fix: `(let ((n (cadr f))) (if (string? n) (string->symbol n) n))`

2. **Deeper issue:** The field-name matching against `symtab-all-record-types` compares
   symtab names (strings) against parser names (symbols). Even if field conversion is
   fixed, the lookup will never match for anonymous records. Anonymous records need
   either:
   - A synthetic name generated and registered in the symtab, OR
   - Direct field-based conversion without symtab lookup

## Impact

2 tests blocked. Low priority compared to the `Not of type Atom.T` bug which blocks
~90 named record tests.
