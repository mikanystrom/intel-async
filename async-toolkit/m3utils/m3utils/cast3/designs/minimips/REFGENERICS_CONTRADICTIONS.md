# REFGENERICS_CONTRADICTIONS.md

## Contradiction 1: Derived interfaces with parameterized arguments

**Manual says** (Section 10.4, BNF in Appendix):

```
<derived_intf> ::= 'interface' <ident>
  '=' <qualified_name> '(' <actual_list> ')' ';'
  { <intf_decl> }
  'end' <ident> '.'
```

With examples (manual lines 1459-1463):

```
interface FastPipe    = Pipeline(8, SkidBuffer(8, 2));
interface DeepPipe    = Pipeline(8, FIFOBuffer(8, 16));
interface MinimalPipe = Pipeline(8, WireBuffer(8));
```

**Parser rejects it.** The grammar in `cast3.y` line 26 is:

```
derived_intf   T_INTERFACE T_IDENT '=' lvalue ';' decl_list T_END T_IDENT '.'
```

The RHS of `=` is `lvalue`, which is `T_IDENT` with optional `.field`, `[index]`, or `{bitrange}` postfixes. There is no `'(' actual_list ')'` production. The parser cannot accept any parameterized derived interface.

**Impact:** Six derived-interface declarations in REFERENCE_GENERICS.cast3 had to be commented out (lines 182-184 for Pipeline variants, lines 270-276 for TypedBuffer variants).

## Contradiction 2: Subcells channel declaration syntax

**Manual says** (Section "Channel Creation", BNF line 3343-3344):

```
<subcells_stmt> ::= 'var' <ident> ':=' 'new' '(' 'channel' ')' [ 'slack' <expr> ] ';'
```

With example:

```
var c := new(channel);
```

**Parser accepts** (grammar line 143):

```
chan_decl   T_VAR T_IDENT ':' type_expr ';'
```

That is, `var c : channel(bits[W]);` -- using `:` and a `type_expr`, not `:= new(channel)`.

**Impact:** The REFERENCE file originally used `var c1 : channel(bits[W])` which the parser accepts. No change was needed, but the manual's documented syntax (`var c := new(channel)`) would be rejected by the parser.
