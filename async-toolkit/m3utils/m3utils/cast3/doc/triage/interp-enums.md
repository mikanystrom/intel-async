# Interpreter Triage: Enum Tests

Date: 2026-05-16
Interpreter path: `cast3c-driver --interp`

## Results: Enums (9/10 PASS, 1 MISMATCH)

| Test | Expected | Interpreter | Result |
|------|----------|-------------|--------|
| enum-basic | 0, 1, 2 | 0, 1, 2 | PASS |
| enum-compare | 1, 0, 0, 1 | 1, 0, 0, 1 | PASS |
| enum-first-last | 0, 3 | 0, 3 | PASS |
| enum-succ-pred | 1, 2, 1 | 1, 2, 1 | PASS |
| enum-ord-val | 2, 0, 3 | 2, 0, 3 | PASS |
| enum-ordering | 1,0,1,0,1,1,0,1 | 1,0,1,0,1,1,0,1 | PASS |
| enum-loop | 0,1,2,3,4 | 0,1,2,3,4 | PASS |
| enum-guard | 0, 2 | 0, 2 | PASS |
| enum-in-record | 2, 42, 2 | ERROR | MISMATCH |
| enum-proc-param | 1, 2, 0 | 1, 2, 0 | PASS |

## Failure Analysis

`enum-in-record` fails with the same record initialization error
as all other record tests:
```
Field assign on non-record: i
```

This is not an enum-specific failure — the enum type works fine
in all non-record contexts. The failure is purely due to the
record variable not being initialized as an alist structure.
See interp-records.md for root cause.

## Observations

- Enum operations (first, last, succ, pred, ord, val) all work.
- Enum comparison operators work correctly.
- Enum iteration with succ in while-loops works.
- Enum values as procedure parameters work.
