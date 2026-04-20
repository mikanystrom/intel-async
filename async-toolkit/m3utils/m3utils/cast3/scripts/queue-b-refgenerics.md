# Agent B Task: Update REFERENCE_GENERICS.cast3

## Objective

Update `cast3/designs/minimips/REFERENCE_GENERICS.cast3` so that it
parses cleanly with the current `cast3fe` parser binary at
`cast3/parse/ARM64_DARWIN/cast3fe`.

## Rules

1. **The Language Reference Manual is LAW.**  Read
   `cast3/doc/cast3-manual.tex` (the PDF was just committed).
   Every syntax construct you write must conform to the manual.
   If something in the REFERENCE file contradicts the manual,
   fix the REFERENCE file, not the manual.

2. **STOP ON CONTRADICTIONS.**  If you find that the manual says
   one thing but the parser rejects it, STOP.  Do not work around
   the parser.  Report the contradiction in a file called
   `cast3/designs/minimips/REFGENERICS_CONTRADICTIONS.md`.

3. **Do NOT edit the manual, the grammar (.y), the semantic
   actions (.e), or any parser source.**

4. **Do NOT invent new syntax.**  Only use constructs documented
   in the manual.

## Specific syntax changes required

### 1. Parenthesized replication (was angle-bracket)

All `<...>` loop/reduce/conditional forms are now `(...)`:

| Old | New |
|-----|-----|
| `<i : N : body>` | `(; i : N : body)` |
| `<,i : N : body>` | `(, i : N : body)` |
| `<+ i : N : expr>` | `(+ i : N : expr)` |
| `<* i : N : expr>` | `(* i : N : expr)` |
| `<& i : N : expr>` | `(& i : N : expr)` |
| `<\| i : N : expr>` | `(\| i : N : expr)` |
| `<^ i : N : expr>` | `(^ i : N : expr)` |
| `<? e -> e1 : e2>` | `(? e -> e1 : e2)` |

This file has `<i : ...>` elab loops on lines 43 and 228.
These become `(; i : ...)`.

### 2. Variable declarations use var...begin...end blocks

Per manual Section 13.16 (Blocks), variables must be declared
in a block with `begin...end`:

```
var
  x : nat[8];
  y : nat[8];
begin
  (* statements here *)
end
```

There is NO inline `var x : T;` as a standalone CHP statement.
Semicolons terminate each declaration.  `begin` follows the
last declaration.

### 3. `reveal T <: U` in interfaces

`reveal T <: Buffer(W).T;` is valid syntax.  The LHS and RHS
of `reveal ... <: ...` are both type expressions.  Make sure
the instantiated form `Buffer(W).T` is used correctly.

### 4. `reveal` uses type expressions

`reveal T = process ...` — `T` on the LHS of reveal is a
type expression, not just an identifier.

## Workflow

1. Read the manual (`cast3/doc/cast3-manual.tex`).
2. Read `cast3/doc/manual-delta-paren-replication.md` for the
   full syntax change table.
3. Read the REFERENCE file.
4. Make corrections.
5. Run `cast3/parse/ARM64_DARWIN/cast3fe` on the file.
6. If it parses, you're done.
7. If it fails, read the error, check the manual, fix the file.
   If the manual says it should work but the parser rejects it,
   STOP and report the contradiction.

## File to edit

`cast3/designs/minimips/REFERENCE_GENERICS.cast3`

## Parser binary

`cast3/parse/ARM64_DARWIN/cast3fe <file>`

Successful parse prints an S-expression to stdout.
Parse error prints `file:line:col: syntax error near 'token'`
to stderr and exits with code 2.
