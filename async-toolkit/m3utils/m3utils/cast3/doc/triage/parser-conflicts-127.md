# Triage: Parser Shift-Reduce Conflicts (Issue #127)

Date: 2026-05-16

## Parser Generator

**kyacc** (Caltech LALR parser generator for Modula-3), invoked via
`ParserLALRShift` Quake macro. The `-shift-default` flag resolves
unresolved S/R conflicts by shifting (standard yacc behavior).

## Conflict Count

**28 total conflicts** (when running kyacc directly):
- 22 shift/reduce (expression precedence — resolved by shift-default)
- 2 shift/reduce (guard structure)
- 4 reduce/reduce (the serious ones)

No conflicts are reported during normal builds because `-shift-default`
suppresses warnings.

## Grammar Size

| Metric | Value |
|--------|-------|
| Nonterminals | 77 |
| Productions | 354 |
| Named terminals | 110 |
| LR(0) states | 995 |

## Precedence Declarations (lines 1-12 of cast3.y)

```
%left T_OR_OR
%left T_AND_AND
%left '|'
%left '^'
%left '&'
%nonassoc '=' '#' T_LEQ T_GEQ T_IN '<' '>'
%left T_LSHIFT T_RSHIFT
%left '+' '-'
%left '*' '/' '%' T_DIV_KW T_MOD_KW
%right T_EXP
%left lvalue_postfix_expr named_type_type_expr
%left '(' '[' '{' '.'
```

No `%expect` directive.

## Reduce/Reduce Conflicts (Serious)

### 1. recv_discard vs recv_expression (state 637)

`lvalue ?` is ambiguous: receive-discard statement suffix vs
receive-expression in postfix position.

### 2. ident as type_name vs lvalue (state 954)

A bare `T_IDENT` can reduce to either `type_name` or `lvalue`.
Fundamental ambiguity between type and value expressions sharing
namespace syntax.

### 3. empty_opt_func_body vs empty_chp_body (state 236)

Empty body between `begin` and `end` — ambiguous whether it's an
empty function body or empty CHP body.

### 4. call as statement vs call as expression (state 754)

`lvalue ( args )` appears both in `chp_lval_suffix` (statement)
and `postfix_expr` (expression).

## Shift/Reduce Conflicts

### Expression precedence (22 conflicts)

Standard operator-precedence ambiguity from the recursive expression
hierarchy. Despite %left/%right declarations, kyacc still reports
them. Resolved correctly by shift-default (left-associative parsing).

### Guard structure (2 conflicts, states 869-870)

After reducing a `guard_element`, seeing `(` is ambiguous — could
start a replicated guard `([] ...` or `(: ...`.

## Dead Rules

4 unreachable rules: `single_port_binding_list`, `cons_port_binding_list`,
`x_port_binding`, `named_port_binding`. These correspond to the
`port_binding` nonterminal (lines 168-174) which is defined but
unreachable from the start symbol.

## Severity Assessment

| Conflict | Severity | Impact |
|----------|----------|--------|
| Expression S/R (22) | Benign | Correctly resolved by shift-default |
| Guard S/R (2) | Low | May cause misparse of replicated guards in edge cases |
| recv R/R | Medium | Could parse `x?` wrong in expression context |
| ident type/lvalue R/R | High | Fundamental ambiguity; could misparse qualified types vs member access |
| empty body R/R | Low | Unlikely to cause real issues |
| call stmt/expr R/R | Medium | Could affect procedure call parsing in CHP blocks |
