# LRM Delta: Enumeration Values Scoped to Type

**Date:** 2026-05-01

## Change

Enumeration values are accessed by qualifying with the type name:
`state.idle`, not bare `idle`. Value names are scoped to the type
and not injected into the enclosing scope (following M3,
SRC-RR-52 §2).

```
state.idle                          (* type name *)
MipsTypes.opcode_enum.OP_SPECIAL    (* qualified through interface *)
Fp(32).flag.overflow                (* through generic instantiation *)
```

## Impact Assessment Needed

An agent should inventory ALL places that need to change.
This includes source files, test files, and compiler code.

### 1. Design files (MiniMIPS)

Grep for bare enum value references in all `.cast3` files.
Every bare `OP_SPECIAL`, `FN_ADD`, `EXC_NONE`, `idle`, etc.
must become qualified: `opcode_enum.OP_SPECIAL`,
`funct_enum.FN_ADD`, `exception_enum.EXC_NONE`.

Files to check:
- `cast3/designs/minimips/src/MipsTypes.cast3`
- `cast3/designs/minimips/src/MipsExecute.cast3`
- `cast3/designs/minimips/src/MipsSeq.cast3`
- `cast3/designs/minimips/src/ArithOps.cast3`
- All other `.cast3` design files

### 2. Test files

Grep for bare enum values in all test `.cast3` files:
- `cast3/tests/*.cast3`
- `cast3/cast3c/tests/*.cast3`
- `cast3/tests/types/enum-*/*.cast3`
- `cast3/tests/types/rec-*/*.cast3` (enum fields)

### 3. Parser (cast3fe)

The parser already handles `T.id` as qualified access. But does
it handle `T.value` where T is an enum type and value is an
enum member? Currently `field-access` is for record fields.
Enum value access may use the same syntax or need a new production.

Check: does `state.idle` parse as `(field-access (ident "state") "idle")`
or does it need something else?

### 4. Elaborator

The elaborator currently resolves bare enum values by searching
the type-def table. It needs to:
- Stop injecting enum values into the enclosing scope
- Resolve `T.id` where T is an enum type
- Handle qualified access: `Mod.EnumType.Value`
- Handle generic qualified access: `Gen(N).EnumType.Value`

### 5. Adapter (cast3c-adapter.scm)

`cast3c-substitute-constants` resolves enum names to integer
values. It currently searches `*cast3c-enum-types*` by bare name.
It needs to handle qualified names.

`cast3c-substitute-enum-refs` may also need changes.

### 6. Interpreter

The interpreter resolves enum values in expression evaluation.
Check how it looks up enum names.

### 7. Set literals

Set literals reference enum values:
```
const branch_ops = set of opfield { OP_BEQ, OP_BNE };
```
These become:
```
const branch_ops = set of opfield { opfield.OP_BEQ, opfield.OP_BNE };
```

Or: since the set literal already names the type (`set of opfield`),
the values inside could be implicitly qualified. This is a design
decision: does `set of T { a, b }` require `T.a, T.b` or are bare
names resolved against T?

### 8. Represents declarations

```
type s_cust = represents state as {
  idle = 0, fetch = 1, execute = 3, writeback = 7
};
```

The names inside the encoding map (`idle`, `fetch`, ...) refer to
values of the base enum type. Are these implicitly scoped (since
the declaration names the base type), or do they need qualification?

### 9. Selection guards with enum comparisons

```
[ op = OP_ADDIU -> ...
[] op = OP_SLTI -> ...
]
```

Becomes:
```
[ op = opcode_enum.OP_ADDIU -> ...
[] op = opcode_enum.OP_SLTI -> ...
]
```

Or if `op : opcode_enum`, could the compiler infer the type from
the LHS and allow bare names on the RHS? This is another design
decision.

### 10. Documentation

- cast3-manual.tex: already updated (the change)
- cast3-user-guide.tex: needs examples updated (#15)
- cast3-examples.tex: check for bare enum values
- cast3-tutorial.tex: check for bare enum values
- procedure-compilation.tex: check examples

## Design Decisions (RESOLVED)

**Always require T.value. No implicit scoping. No inference.**

1. **Set literals**: `set of opfield { opfield.OP_BEQ, opfield.OP_BNE }`
2. **Represents declarations**: `represents state as { state.idle = 0, state.fetch = 1 }`
3. **Comparisons**: `op = opcode_enum.OP_ADD` (no inference from LHS)
4. **Const declarations**: `const x = state.idle`

This is the simplest rule. The parser already handles dot access.
No special cases, no context-dependent resolution.

## Agent Task

Inventory every bare enum value reference in the codebase.
For each occurrence, note:
- File and line
- The enum type it belongs to
- The qualified form it should become
- Whether implicit scoping (from context) could apply

Output: a table in this file or a separate inventory file.
Do NOT modify any files. Read-only inventory.
