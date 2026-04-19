# Manual Delta: Terminology, Combined Forms, BNF Gaps

Date: April 19, 2026.
For: doc agent.

---

## 1. Terminology: "derived interface" throughout

Replace "instantiation" with "derived interface" where it
refers to `interface X = Y(args);`.  Leave "process
instantiation" (subcells `new`) alone — different concept.

Specific lines to fix:

- ~178: "All call sites (instantiation, procedure, task)"
  → "All call sites (derived interfaces, procedure calls,
  task calls)"
- ~330: "resolves imports, instantiates generics"
  → "resolves imports, derives interfaces"
- ~351: "Generic parameters and instantiation."
  → "Generic parameters and derived interfaces."
- ~755: "produced by different generic instantiations"
  → "produced by different derived interfaces"
- ~1362: `\index[general]{instantiation}`
  → `\index[general]{derived interface}`
- ~1470: "instantiation produces a concrete interface"
  → "a derived interface is a concrete interface"
- ~1582: "Instantiating an interface causes"
  → "Deriving an interface causes"

Search for all other "instantiat" — fix if it refers to
interface derivation, leave if it refers to process `new`.

---

## 2. Combined type/reveal forms

The REFERENCE files use these forms which the manual does
not document.  Add a brief note in the Modules chapter.

### Concrete type with inline body

```
type T = process (-L : port bits[W]; +R : port bits[W]) =
  chp {
    var x : bits[W];
    begin *[ L?x; R!x ] end
  }
end;
```

This is a concrete type definition (not opaque) with the
process body inline.  No separate `reveal` needed.

### Reveal with inline port list

```
reveal T = process (-L : port bits[W]; +R : port bits[W]) =
  chp { ... }
end;
```

The ports can be restated at the reveal site.  The
elaborator verifies they match the opaque declaration.

Both are convenience forms — the ports and body can be
stated together at the definition/reveal site rather than
split across interface and module.

---

## 3. BNF gaps

The BNF chapter (Grammar) is missing several productions
that exist in the actual grammar.  Add:

### Missing production groups

- `<process_block_list>`, `<process_block>` — chp, subcells,
  prs, env blocks inside a process reveal
- `<subcells_stmt>` — channel decl, instance, elab loop/if
- `<prs_items>` — opaque brace-matched PRS content
- `<named_env>` — named environment block

### Missing statement forms

- Compound assignments: `<lvalue> '+=' <expr>` (and -=, *=,
  /=, %=, &=, |=, ^=, <<=, >>=)
- Postfix increment/decrement: `<lvalue> '++'`, `<lvalue> '--'`

### Missing built-in function productions

- `'min' '(' <expr> ',' <expr> ')'`
- `'max' '(' <expr> ',' <expr> ')'`
- `'abs' '(' <expr> ')'`
- `'b2i' '(' <expr> ')'`
- `'i2b' '(' <expr> ')'`

### Missing external binding syntax

```
<ext_proc_bind> ::= 'external' 'procedure' <ident>
  '(' <formal_list> ')' ':' <type_expr>
  '=' <ident> <string_lit> ';'
```

Where the first `<ident>` after `=` is the language tag
(m3, scheme, c, python) and `<string_lit>` is the foreign
procedure name.

Also `reveal ... = external process = <ident> <string_lit>`
for foreign process binding.

### Undefined non-terminals

These are referenced in the BNF but never defined:

- `<var_decl>` — variable declaration
- `<assign_stmt>` — assignment statement
- `<field_list>` — record field declarations
- `<enum_list>` — enumeration value list
- `<encoding>` — represents encoding (onehot/ord/gray/explicit)
- `<expr_list>` — comma-separated expression list
- `<send_stmt>` — send statement
- `<recv_stmt>` — receive statement
- `<var_block_items>` — declarations in a var...begin...end block
- `<pragma_arg_list>` — pragma arguments
- `<range>` — loop range (expr or expr..expr)

Define each.
