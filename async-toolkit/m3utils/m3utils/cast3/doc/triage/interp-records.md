# Interpreter Triage: Record Tests

Date: 2026-05-16
Interpreter path: `cast3c-driver --interp`

## Results: Records (0/10 PASS, 10 MISMATCH)

| Test | Expected | Interpreter | Result |
|------|----------|-------------|--------|
| rec-1f-nat8 | 200 | ERROR | MISMATCH |
| rec-1f-bits8 | 200 | ERROR | MISMATCH |
| rec-1f-bool-t | 1 | ERROR | MISMATCH |
| rec-2f-bits8-nat-unb | 200, 999999 | ERROR | MISMATCH |
| rec-copy | 1, 2, 3 | ERROR | MISMATCH |
| rec-nest-2 | 9, 42, 1 | ERROR | MISMATCH |
| rec-nest-3 | 5, -42, 99 | ERROR | MISMATCH |
| rec-array-basic | 3, 300 | ERROR | MISMATCH |
| rec-bits-wrap | 0 | ERROR | MISMATCH |
| rec-enum-field | 1, 42 | ERROR | MISMATCH |

## Failure Analysis

All record tests fail with the same error:
```
Field assign on non-record: <varname>
```

**Root cause:** The interpreter's `var-decl` handler does not
initialize record-typed variables as alist structures. When a
variable is declared with a record type, it is initialized as a
simple 0 (or #f), not as `((field1 . 0) (field2 . 0) ...)`.
When the interpreter then tries to do `r.x := 5`, it calls the
field-assign handler which checks `(pair? rec)` and
`(pair? (car rec))` — both fail on a non-alist value.

One additional error variant for `rec-array-basic`:
```
Complex record base in field assignment
```
This indicates the interpreter doesn't handle array-element
field access (`arr[i].field := val`).

**Fix needed:** The interpreter's variable initialization must
recognize record types (from the type annotation in `var-decl`)
and create an alist with all fields initialized to their default
values. This requires access to the type definition at
interpretation time.
