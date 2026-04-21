# Parser vs Manual Contradictions

Date: April 20, 2026

## 1. `external task` in interface declarations

**Manual**: Section on extern_decl (grammar, line 3300) defines:

    <extern_decl> ::= 'external' 'task' <ident>
      '(' <formal_list> ')' ':' <type_expr> ';'

Section 9.2 (line 1120) lists `external task` as a valid interface declaration.

**Parser**: Rejects `external task` with syntax error near `task`.

**Test file**: `ch10-procs/ExtTask.cast3`

## 2. Parenthesized procedure body `( body )`

**Manual**: Grammar for proc_body defines:

    <proc_body> ::= ... | '(' <chp_body> ')'

**Parser**: Rejects the parenthesized form.

**Test file**: `ch10-procs/ProcParenBody.cast3` (updated to use begin...end)

## 3. `abstraction` keyword

**Manual**: Documented in manual for multi-level refinement.

**Parser**: No `abstraction` production in the grammar.

**Affected files**: bundler/WordChunksAbstraction, counter/CounterAbs, gcd_levels/GcdAbs
