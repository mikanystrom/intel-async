# Contradictions: ch04-types

## abstract() builtin rejected by parser

**File:** `repr_conversion.cast3`

**Manual says (grammar appendix, line 3572):**

    <builtin_expr> ::= ... | 'abstract' '(' <expr> ')'

The manual (section on represents types) also documents `abstract(r)` as the
representation-to-abstract conversion function, alongside `rep(e, T)` and
`decode(bits, T)`.

**Parser does:** rejects `abstract(e)` with syntax error.  `rep()` and
`decode()` are accepted correctly.

**Reproduction:**

```
c := abstract(e);
```

yields:

```
repr_conversion.cast3:17:14: syntax error near 'abstract'
```

**Resolution needed:** either fix the parser to accept `abstract(expr)` per the
grammar, or update the manual if the syntax was renamed.
