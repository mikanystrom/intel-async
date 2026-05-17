# Triage: Print Mechanism Investigation

Date: 2026-05-16

## Implementation

`print` is a language intrinsic, not a user-defined procedure.

Pipeline:
1. **Parser** → emits `(eval (apply (id print) <expr>))`
2. **Elaborator** → passes through to CSP codegen
3. **cspc codegen** → recognizes `(call-intrinsic print ...)`, emits
   `EVAL CspIntrinsics.print(frame, <formatted-string>);`
4. **Runtime** (`CspIntrinsics.m3`) → outputs with simulation prefix

## Output Format

Raw: `<simtime>: <process-name>: <value>\n`
Example: `1: p: 42`

Test harness strips prefix: `sed 's/^[0-9]*: [a-zA-Z_]*: //'`
Expected files contain bare values only.

## Printable Types

| Type | Format | Implementation |
|------|--------|---------------|
| Integer (literal/variable) | Decimal | `Fmt.Int()` or `DynamicInt.Format()` |
| Boolean | `0` or `1` | Maps to integer |
| String | Raw text | Direct |

**NOT directly printable:** enums (use `ord()`), records (print fields),
sets (codegen limitation).

## Test Status

| Test | Status | Pattern |
|------|--------|---------|
| seq-print | PASS | Literal integers `print(1); print(2)` |
| seq-assign-print | PASS | Variable after arithmetic |
| while-print-each | PASS | Variable in loop |
| bool-basic | PASS | Boolean via `print(x)` |

Both `seq-print` and `seq-assign-print` compile and run correctly.

## Notes

- CHP-3 mode: decimal output (vs FCSP hex with `0x` prefix)
- Booleans: `1`/`0` in CHP-3 (vs `-1`/`0` in FCSP)
- `Putter` abstraction allows output redirection
- No `println` — each `print` emits one line with prefix
