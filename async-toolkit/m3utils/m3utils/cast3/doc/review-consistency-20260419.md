# Manual Internal Consistency Review -- April 19, 2026

Reviewed file: `cast3/doc/cast3-manual.tex` (3689 lines)

## Summary

- 7 contradictions found
- 3 stale references to removed features
- 0 broken cross-references
- 3 undefined terms
- 5 syntax inconsistencies
- 5 example errors

---

## 1. Internal Contradictions

**1.1. Conditional expression separator: `[]` vs. `:`**

- Lines 201-203 (Chapter 1, Key Design Decisions, item 9): The conditional expression is shown as `<? cond -> then [] else -> else >`, using `[]` as the separator between the then-branch and the else-branch.
- Lines 2455-2458 (Chapter 11, Bracketed Conditional Expression): Shows `<? a > b -> a : else -> b >`, using `:` as separator.
- Line 3411 (Chapter 16, Grammar): `'<?' expr '->' expr ':' 'else' '->' expr '>'`, using `:` as separator.

The grammar and the expression chapter agree (`:` separator). The introduction disagrees (`[]` separator). The introduction is wrong.

**1.2. Repetition statement: guarded vs. unguarded grammar**

- Lines 2085-2098 (Chapter 10, Guarded Commands): States that `Start` can be `*[`, and that guarded commands use the general form `Start G0 -> S0 Sep ... End`. The example at lines 2159-2163 shows `*[ a > b -> a := a - b : b > a -> b := b - a ]` with guards and `:` separators directly inside `*[...]`.
- Line 3323 (Chapter 16, Grammar): Defines `<repetition> ::= '*' '[' <chp_body> ']'` -- no guards, just an arbitrary CHP body.

The grammar forces `*[...]` to contain a `<chp_body>`, which would mean the guarded example `*[ a > b -> a := a - b : ...]` must parse as a nested selection `[ ... ]` inside `*[ ]`. But the example has no inner `[` `]` brackets. Either the grammar is incomplete (needs guard alternatives for repetition) or the examples are wrong (should show `*[ [ a > b -> ... : b > a -> ... ] ]`).

**1.3. `elab_loop` naming contradicts "runtime" semantics**

- Lines 2259-2268 (Chapter 10, Sequential Counted Loop): States that `<i : N : body>` is a "Runtime counted loop" and "Bounds need not be elaboration-time constants."
- Lines 3325-3326 (Chapter 16, Grammar): The production is named `<elab_loop>`, suggesting elaboration-time semantics.

The non-terminal name contradicts the described runtime semantics. Rename to `<counted_loop>` or `<runtime_loop>`.

**1.4. Duplicate subsection: "Deterministic vs. Nondeterministic"**

- Line 2170: `\subsection{Deterministic vs.\ Nondeterministic}` with label `sec:det-sel` but NO content.
- Line 2185: `\subsection{Deterministic vs.\ Nondeterministic}` with the actual content.

Two consecutive subsections with identical titles in the same chapter. The first is an empty shell with a label; the second has the text. This produces a duplicate TOC entry and a potentially confusing label target.

**1.5. Instance declarations: `new` keyword required vs. not shown**

- Line 2957 (Chapter 13, Subcells): "Instance declarations require the `new` keyword."
- Lines 2930-2931, 2948, 2963 (Chapter 13, examples): Show process instances as `var s0 : Stage(8).T(L, mid);` and `var inst : Module(generic_args).T(port_bindings);` -- none use `new`.

Either the examples are wrong (should show `var s0 := new Stage(8).T(L, mid)`) or the prose claim is wrong.

**1.6. Procedure name repetition: required vs. optional**

- Line 1624 (Chapter 9, Procedures): "The procedure's name is repeated after `end` (Modula-3 convention)." Stated as a requirement.
- Line 3208 (Chapter 16, Grammar, proc_body alternative 2): `'begin' <chp_body> 'end' [ <ident> ]` -- the name after `end` is optional (bracketed in `[ ]`).

The prose says required; the grammar says optional.

**1.7. `#[` (simple if) permits both `:` and `[]` separators**

- Lines 2128-2144 (Chapter 10, Simple If): All examples use `[]` separator. No mention of `:` (nondeterministic) being valid inside `#[...]`.
- Lines 3317-3318 (Chapter 16, Grammar): Shows both `'#[' <guard> { ':' <guard> } ']'` and `'#[' <guard> { '[]' <guard> } ']'`.

The grammar allows nondeterministic simple-if (`#[ G1 : G2 ]`), but the prose never mentions or defines its semantics. Is a nondeterministic simple-if meaningful?

---

## 2. Stale References to Removed Features

**2.1. `CastType.T` reference (line 3655)**

Line 3655: "Port values are `CastType.T` at the foreign function boundary."

`CastType` is not defined anywhere in the manual. The type hierarchy in Section 16.3 (lines 3504-3524) is rooted at `CastObject`, not `CastType`. This appears to be a stale reference from an earlier draft. Should be `CastObject.T` or the specific appropriate type.

**2.2. `override` reserved word (lines 439, 3101)**

`override` appears in both reserved word listings but is never used or explained anywhere in the manual. No syntax production, no prose description, no example. Either it should be removed from the reserved word list, or its purpose should be documented.

**2.3. `by` reserved word (lines 432, 3094)**

`by` appears in both reserved word listings and has an index entry (line 424) but is never used in any language construct. It has no syntax production, no prose description, and no example. Same issue as `override`.

---

## 3. Broken Cross-References

No broken `\ref` or `\label` references were found. All `\ref{}` targets have corresponding `\label{}` definitions. The `\phantomsection\label{ch:static}` at line 3064 preserves backward compatibility for a removed chapter.

---

## 4. Undefined Terms

**4.1. `<intf_decl>` (grammar, line 3137)**

Used in the interface grammar production but never defined. What declarations are legal inside an interface?

**4.2. `to` as syntax index entry (line 2603)**

`\index[syntax]{to@\texttt{to}}` appears in the type operations table, but `to` is not a reserved word and is not listed in either reserved word section. It is used only in ghost type syntax (`map from K to V`). The index entry is misplaced (it's inside the type operations table, not near the `map` type definition).

**4.3. `Integer` type in print signature (line 2240)**

Line 2240: `print(Integer -x)` uses capitalized `Integer`, which is not a CHP-3 type name. CHP-3 has `nat`, `int`, `bits`, `sbits`. This appears to be an informal grouping term but looks like a type name in context.

---

## 5. Syntax Inconsistencies

**5.1. Grammar has 11 undefined non-terminals**

The following non-terminals appear in grammar productions but are never defined:

| Non-terminal | Used at line(s) |
|---|---|
| `<var_decl>` | 3297 |
| `<var_block>` | 3207, 3311 |
| `<ghost_var_chp>` | 3298 |
| `<ghost_assign>` | 3300 |
| `<assign_stmt>` | 3299 |
| `<field_list>` | 3250 |
| `<enum_list>` | 3251 |
| `<ident_list>` | 3283 |
| `<encoding>` | 3257 |
| `<expr_list>` | 3307, 3370, 3382, 3384, 3409 |
| `<intf_decl>` | 3137 |

This makes the grammar incomplete and not self-contained.

**5.2. `proc_body` alternative 3: parenthesized form undocumented**

Line 3209: `<proc_body> ::= ... | '(' <chp_body> ')'`

This allows a procedure body to be just a parenthesized CHP body, with no `var`/`begin`/`end`. This form is never mentioned in the prose (Chapter 9), never shown in any example, and is not explained. Is it intentional?

**5.3. Variable initializer syntax: `=` vs. `:=`**

Examples use `=` for variable initializers with types:
- Line 1920: `var i : nat[8] = 0;`
- Line 1965: `var count : nat[0..99] = 0;`

But use `:=` for channel creation (type inferred):
- Line 950: `var c := new(channel);`

The grammar does not define `<var_decl>` at all, so it's unclear which operator is correct for initializers. The project CLAUDE.md says assignment is `:=` and `=` is equality, which would make `var i : nat[8] = 0` a comparison, not an initialization. This needs clarification.

**5.4. `param_list` uses commas but `formal_list` and `port_list` use semicolons**

- Line 3165: `<param_list> ::= <param> { ',' <param> }` -- comma-separated
- Line 3271: `<port_list> ::= [ <port_decl> { ';' <port_decl> } ]` -- semicolon-separated
- Line 3281: `<formal_list> ::= [ <formal> { ';' <formal> } ]` -- semicolon-separated

This is internally consistent (parameters use commas, formals/ports use semicolons), but it is never explicitly stated in the prose. The difference matters because both commas and semicolons have other meanings (parallel composition and sequential composition respectively).

**5.5. Module grammar missing `begin ... end` body content**

Line 3148: The module grammar shows `'begin' 'end' <ident> '.'` with nothing between `begin` and `end`. But Section 7.1 (lines 1198-1203) says the `begin...end` section "contains elaboration-time initialization code" including procedure calls, assignments, and assertions. The grammar should show `'begin' [ <stmt_seq> ] 'end' <ident> '.'` or similar.

---

## 6. Example Errors

**6.1. `print` signature uses direction markers (lines 2239-2241)**

```
print(string  -x)     (* prints the string *)
print(Integer -x)     (* prints hex: 0x... or -0x... *)
print(bool    -x)     (* prints 0x0 or 0x1 *)
```

`print` is a statement, not a procedure (line 2244 says so explicitly). Showing direction markers (`-x`) on its arguments is misleading -- it suggests `print` is a procedure with formal parameters. The signatures should either drop the direction markers or not use pseudo-procedure notation.

**6.2. Environment block example uses `=` initializer (line 1920)**

```
var i : nat[8] = 0;
```

Per the project CLAUDE.md key syntax table, `=` is equality and `:=` is assignment. If variable initializers use `=` (as this example and line 1965 show), it conflicts with the "= is equality" rule. The grammar doesn't define `<var_decl>`, so this ambiguity is unresolved.

**6.3. Closure example mixing scopes (lines 1705-1717)**

```
reveal T = process
  procedure double(-x : nat) : nat =
  begin
    double := (x + bias) & MASK   (* bias from enclosing scope *)
  end double;

  var bias : nat;

  begin
    bias := 3;
    *[ var x : nat; begin L?x; R!(double(x)) end ]
  end;
```

`MASK` is referenced in `double` but never declared anywhere in the example. The text only explains `bias` as the closure variable; `MASK` is unexplained.

**6.4. `is_even`/`is_odd` example uses `:` separator in conditional (lines 1685-1694)**

```
is_even := <? n = 0 -> true : else -> is_odd(n - 1) >
```

This uses `:` as the separator inside `<? ... >`, which is consistent with the grammar (line 3411) but inconsistent with the introduction's `[]` description (line 201-203). The example itself is correct per the grammar; the issue is the contradiction noted in 1.1.

**6.5. `by` indexed at line 424 but context is wrong**

Line 424: `\index[syntax]{by@\texttt{by}}` appears after the identifier definition and before the reserved word list. There's no explanation of what `by` does. The index entry creates a dangling reference in the syntax index.

---

## Recommendations

Prioritized by severity:

1. **[HIGH] Complete the grammar** (Issue 5.1). Define all 11 missing non-terminals. This is the most impactful gap -- the grammar cannot be implemented without `<var_decl>`, `<assign_stmt>`, `<expr_list>`, `<field_list>`, `<enum_list>`, `<encoding>`, and others.

2. **[HIGH] Fix the repetition grammar** (Issue 1.2). Either add guarded-command alternatives to `<repetition>` (matching the prose), or change all `*[G -> S]` examples to `*[ [G -> S] ]` (matching the current grammar). The former is more natural and matches FCSP.

3. **[HIGH] Resolve `=` vs. `:=` for variable initializers** (Issues 5.3, 6.2). Decide whether `var x : T = expr` or `var x : T := expr` is the initializer syntax and update all examples and grammar consistently.

4. **[HIGH] Fix conditional expression separator in introduction** (Issue 1.1). Change line 201 from `[]` to `:` to match the grammar and expression chapter.

5. **[MEDIUM] Fix the `CastType.T` stale reference** (Issue 2.1). Replace with `CastObject.T` on line 3655.

6. **[MEDIUM] Merge duplicate "Deterministic vs. Nondeterministic" subsections** (Issue 1.4). Delete the empty subsection at line 2170 and move the `sec:det-sel` label to line 2185.

7. **[MEDIUM] Clarify `new` keyword for process instances** (Issue 1.5). Either add `new` to all subcells examples or remove the prose claim.

8. **[MEDIUM] Rename `elab_loop` to `counted_loop`** (Issue 1.3). The current name is misleading since the construct is runtime.

9. **[LOW] Decide on `override` and `by` reserved words** (Issues 2.2, 2.3). Either document their purpose or remove them from the reserved word listings.

10. **[LOW] Add `MASK` definition to closure example** (Issue 6.3). Either define `const MASK = ...` in the example or remove the reference.

11. **[LOW] Fix `print` pseudo-signatures** (Issue 6.1). Remove direction markers or rephrase as prose, not function signatures.

12. **[LOW] Clarify nondeterministic simple-if semantics** (Issue 1.7). Either remove `:` alternatives from `#[...]` grammar or define the semantics.

13. **[LOW] Document the parenthesized proc_body form** (Issue 5.2). Either explain when `(chp_body)` is used as a procedure body or remove it from the grammar.

14. **[LOW] Move or correct the `to` index entry** (Issue 4.2). Move it to the ghost types section where `map from K to V` is defined.
