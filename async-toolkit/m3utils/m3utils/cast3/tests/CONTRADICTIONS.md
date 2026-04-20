<<<<<<< HEAD
# Contradictions: top-level tests vs parser

Date: April 20, 2026.

## Expression parser bug (same as ch11-process, interactions)

The parser rejects full expressions after `:=`, `!`, in guards,
in assert/print arguments, and in function call arguments.
Only primary/postfix expressions (identifiers, literals) are
accepted.

This blocks the majority of tests that use computed values.

See `ch11-process/CONTRADICTIONS.md` for the full description.

### Impact on D-L files

32 of 55 non-negative tests fail due to this single bug.
14 pass. 14 are expected-fail (negative/extends tests).
=======
# Parser vs Manual Contradictions

Date: April 20, 2026

## 1. `external task` in interface declarations

**Manual**: Section on extern_decl (grammar, line 3300) defines:

    <extern_decl> ::= 'external' 'task' <ident>
      '(' <formal_list> ')' ':' <type_expr> ';'

Section 9.2 (line 1120) lists `external task` as a valid interface declaration.

**Parser**: Rejects `external task` with syntax error near `task`.

**Test file**: `ch10-procs/ExtTask.cast3`

```
interface ExtTask;
  external task dump(-L : port nat[8]) : nat;
end ExtTask.
```

**Parser output**: `ExtTask.cast3:2:12: syntax error near 'task'`

Note: `external procedure` (ExtProc.cast3) parses fine.

## 2. Parenthesized procedure body `( body )`

**Manual**: Grammar for proc_body (line 3296) defines:

    <proc_body> ::= <block_decls> 'begin' <chp_body> 'end' <ident>
    | 'begin' <chp_body> 'end' [ <ident> ]
    | '(' <chp_body> ')'

**Parser**: Rejects the parenthesized form with syntax error near `(`.

**Test file**: `ch10-procs/ProcParenBody.cast3`

```
procedure triple(-x : nat) : nat = ( triple := x * 3 );
```

**Parser output**: `ProcParenBody.cast3:6:38: syntax error near '('`
>>>>>>> origin/csp-decomposition
