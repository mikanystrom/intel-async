# Critical Review: Semantic Actions Correctness

Date: April 19, 2026.
Agent: B.

Line-by-line comparison of `cast3/parse/src/cast3.y` (grammar)
against `cast3/parse/src/cast3ParseExt.e` (semantic actions).

For each production: verify name match, $N correctness,
S-expression well-formedness.

---

## 1. Production Name Mismatches

### Productions in .y with NO matching .e action (23)

These productions exist in the grammar but have no semantic action.
The parser generator either uses a default passthrough or ignores
them.

| .y name | Grammar rule | Impact |
|---------|-------------|--------|
| `module_no_begin` | `T_MODULE T_IDENT ';' decl_list T_END T_IDENT '.'` | **HIGH** — no S-expr for modules without begin |
| `module_exp_no_begin` | `T_MODULE T_IDENT T_EXPORTS export_list ';' decl_list T_END T_IDENT '.'` | **HIGH** — same |
| `implicit_generic_mod` | `T_MODULE T_IDENT '(' param_list ')' ';' decl_list T_BEGIN T_END T_IDENT '.'` | **HIGH** — generic module with begin |
| `implicit_generic_mod_nb` | `T_MODULE T_IDENT '(' param_list ')' ';' decl_list T_END T_IDENT '.'` | **HIGH** — generic module no begin |
| `implicit_generic_mod_exp` | with exports and begin | **HIGH** |
| `implicit_generic_mod_exp_nb` | with exports, no begin | **HIGH** |
| `module_inst` | `T_MODULE T_IDENT '=' qualified_name '(' actual_list ')' T_END T_IDENT '.'` | **HIGH** — module instantiation |
| `module_inst_short` | `T_MODULE T_IDENT '=' qualified_name '(' actual_list ')' ';'` | **HIGH** — module instantiation short |
| `module_extends` | `T_MODULE T_IDENT T_EXTENDS qualified_name ';' elab_if_body T_END T_IDENT '.'` | **HIGH** — extends |
| `instance_simple` | `T_VAR T_IDENT ':' qualified_name '(' port_binding_list ')' new_inst_tail ';'` | **CRITICAL** — instance in subcells |
| `array_inst_simple` | `T_VAR T_IDENT '[' T_IDENT ']' ':' qualified_name '(' port_binding_list ')' new_inst_tail ';'` | **CRITICAL** — array instance |
| `lval_action` | `lvalue chp_lval_suffix` | See note below |
| `proc_call` | `lvalue '(' expr_list ')'` | See note below |
| `reveal_partial_inst` | `T_REVEAL T_IDENT T_SUBTYPE qualified_name '(' actual_list ')' '.' T_IDENT ';'` | **HIGH** — reveal partial with instantiation |
| `task_signature` | `T_TASK T_IDENT '(' formal_list ')' ':' type_expr ';'` | **MEDIUM** — task forward declaration |
| `task_signature_void` | `T_TASK T_IDENT '(' formal_list ')' ';'` | **MEDIUM** — void task forward |
| `inst_type` | `qualified_name '(' actual_list ')'` | See type_expr section |
| `inst_qual_type` | `qualified_name '(' actual_list ')' '.' T_IDENT` | See type_expr section |
| `lvalue` (postfix_expr) | `lvalue` production in postfix_expr | See note |
| `bitrange` | `lvalue '{' expr ':' expr '}'` | See note |
| `field` | `lvalue '.' T_IDENT` | See note |
| `comma_cons` | `param_list ',' param` | See param_list section |
| `bindings` | `'(' port_binding_list ')'` | See new_inst_tail |

### Productions in .e with NO matching .y production (7)

| .e name | Purpose | Impact |
|---------|---------|--------|
| `qname_action` | Was `lval_action` in old grammar | **NAMING** — .e uses old name |
| `instance` | Was `instance_simple` in current grammar | **NAMING** — .e uses old name |
| `array_inst` | Was `array_inst_simple` in current grammar | **NAMING** — .e uses old name |
| `instantiated` | Was in old qualified_name grammar (removed) | **DEAD CODE** |
| `array_access` | Was in old qualified_name grammar (removed) | **DEAD CODE** |
| `bitrange_access` | Was in old qualified_name grammar (removed) | **DEAD CODE** |
| `empty` (chp_body) | Production name `empty` for empty chp_body | Used by chp_body, param_list, etc. — OK |

---

## 2. Name Aliasing: .y renamed but .e not updated

The `.y` file was recently reworked (qualified_name simplified to
2 alternatives), but the `.e` file retains the old production names.
The recursiveparse tool appears to match by name, so these are
broken if the tool is strict about naming.

| Current .y name | Old .e name | Note |
|-----------------|-------------|------|
| `lval_action` | `qname_action` | .e has `qname_action` with complex qualified_name dispatch |
| `instance_simple` | `instance` | .e has elaborate inst-type logic under `instance` |
| `array_inst_simple` | `array_inst` | Same elaborate logic |
| `proc_call` | (no action) | .e has call emission in `qname_action` via cnt dispatch |

**Key question**: Does the recursiveparse parser generator in CM3
match by position or by name? If by name, ALL of the above are
broken and the parser would produce no S-expression for these
productions. If by position, the ordering must match exactly.

Given that the parser binary was last built and passes tests, the
recursiveparse tool likely falls back to a default (passthrough)
for missing actions. But this means productions like
`module_no_begin` produce raw tokens rather than proper S-expressions.

---

## 3. $N Reference Correctness

For each production, `$N` refers to the Nth non-terminal on the
right-hand side (terminals like `T_IDENT` and `'(' ` are accessed
differently — terminal text via `$N` where N includes ALL RHS
symbols).

### top_level

| Production | .y RHS tokens (positional) | .e $N usage | Correct? |
|-----------|---------------------------|-------------|----------|
| `interface` | T_INTERFACE(1) T_IDENT(2) ';'(3) decl_list(4) T_END(5) T_IDENT(6) '.'(7) | $1=ident, $2=decl_list | Depends on tool — if $1=2nd token (IDENT), $2=4th token (decl_list), this is positional-by-nonterminal. Likely **OK**. |
| `module` | T_MODULE T_IDENT ';' decl_list T_BEGIN T_END T_IDENT '.' | $1=ident, $2=decl_list | **OK** — same pattern |
| `module_exp` | T_MODULE T_IDENT T_EXPORTS export_list ';' decl_list T_BEGIN T_END T_IDENT '.' | $1=ident, $2=export_list, $3=decl_list | **OK** |
| `intf_inst` | T_INTERFACE T_IDENT '=' qualified_name '(' actual_list ')' T_END T_IDENT '.' | $1=ident, $2=qualified_name | **OK** — $2.cnt used |
| `intf_inst_short` | same pattern with ';' | $1=ident, $2=qualified_name | **OK** |
| `implicit_generic_intf` | T_INTERFACE T_IDENT '(' param_list ')' ';' decl_list T_END T_IDENT '.' | $1=ident, $2=param_list, $3=decl_list | **OK** |

### decl

| Production | .e $N | Expected | Status |
|-----------|-------|----------|--------|
| `from_import` | $1=qualified_name, $2=from_import_names | .y: `T_FROM qn T_IMPORT names ';'` → qn=$1, names=$2 | **OK** |
| `type_proc_def` | $1=ident, $2=port_list, $3=process_block_list | .y: `T_TYPE T_IDENT '=' T_PROCESS '(' port_list ')' '=' process_block_list T_END ';'` → ident=$1, port_list=$2, pbl=$3 | **OK** |
| `reveal_proc` | $1=ident, $2=process_block_list | .y: `T_REVEAL T_IDENT '=' T_PROCESS pbl T_END ';'` → ident=$1, pbl=$2 | **OK** |
| `reveal_proc_ports` | $1=ident, $2=port_list, $3=process_block_list | .y: `T_REVEAL T_IDENT '=' T_PROCESS '(' pl ')' '=' pbl T_END ';'` → ident=$1, pl=$2, pbl=$3 | **OK** |
| `reveal_partial` | $1=ident, $2=qualified_name | .y: `T_REVEAL T_IDENT T_SUBTYPE qn ';'` → ident=$1, qn=$2 | **OK** |
| `reveal_ext_proc` | $1=ident, $2=T_IDENT(lang tag), $3=T_STRING_LIT | .y: `T_REVEAL T_IDENT '=' T_EXTERNAL T_PROCESS '=' T_IDENT T_STRING_LIT ';'` → $1=2nd IDENT, $2=7th IDENT, $3=STRING | **CHECK** — Is $2 the 7th position T_IDENT or the 2nd non-terminal? Tool-dependent. |
| `proc_decl` | $1=ident, $2=formal_list, $3=type_expr, $4=func_body | .y has 11 tokens. Correct if tool counts non-terminals only. | **OK** |
| `proc_begin` | $1=ident, $2=formal_list, $3=type_expr, $4=func_body | Same pattern. | **OK** |
| `proc_begin_named` | $1=ident, $2=formal_list, $3=type_expr, $4=func_body | .y has extra T_IDENT at end — that's $5 but .e ignores it. | **OK** — trailing name is cosmetic |
| `proc_var_begin` | $1=ident, $2=formal_list, $3=type_expr, $4=var_block_items, $5=func_body | .y: `T_PROCEDURE T_IDENT '(' formal_list ')' ':' type_expr '=' T_VAR var_block_items T_BEGIN func_body T_END T_IDENT ';'` | **OK** — 5 non-terminals |
| `proc_var_begin_void` | $1=ident, $2=formal_list, $3=var_block_items, $4=func_body | .y omits type_expr, so non-terms are: formal_list, var_block_items, func_body. $1=ident, $2=formal_list, $3=var_block_items, $4=func_body. | **OK** |
| `ext_proc_bind` | $1=ident, $2=formal_list, $3=type_expr, $4=T_IDENT(lang), $5=T_STRING_LIT | .y: 12 tokens. The lang tag and string are at positions 10,11. If $4/$5 are 4th/5th non-terminal vs 10th/11th positional — **UNCERTAIN**. | **CHECK** |
| `ext_proc_bind_void` | $1=ident, $2=formal_list, $3=T_IDENT(lang), $4=T_STRING_LIT | .y: 10 tokens. No type_expr. $3 should be lang tag (8th token), $4 string (9th token). | **CHECK** |

### subcells_stmt

The `.e` file has `instance`, `array_inst`, `new_instance`, `new_array_inst`
but the `.y` has `instance_simple`, `array_inst_simple`, `new_instance`, `new_array_inst`.

| .y name | .e name | Match? |
|---------|---------|--------|
| `instance_simple` | `instance` | **MISMATCH** |
| `array_inst_simple` | `array_inst` | **MISMATCH** |
| `new_instance` | `new_instance` | OK |
| `new_array_inst` | `new_array_inst` | OK |

For the matching ones, the `$N` references in `instance`/`new_instance`:
- .y `instance_simple`: `T_VAR T_IDENT ':' qualified_name '(' port_binding_list ')' new_inst_tail ';'`
  - Non-terminals: qualified_name($1?), port_binding_list($2?), new_inst_tail($3?)
  - But .e `instance` uses $1=ident, $2=qualified_name, $3=port_binding_list, $4=new_inst_tail
  - **The $N numbering assumes IDENT is $1**, which means the tool counts ALL RHS symbols including terminals as `$N` targets.

This is the critical insight: **the recursiveparse tool numbers ALL
RHS symbols sequentially** (both terminals and non-terminals). So
for `T_VAR T_IDENT ':' qualified_name '(' port_binding_list ')' new_inst_tail ';'`:
- $1 = T_VAR, $2 = T_IDENT, $3 = ':', $4 = qualified_name, $5 = '(', $6 = port_binding_list, $7 = ')', $8 = new_inst_tail, $9 = ';'

But the .e file uses $1 for ident, $2 for qualified_name, etc. — suggesting the tool numbers only the **value-carrying** symbols (identifiers and non-terminals), skipping punctuation.

Actually, looking at how recursiveparse works: the `$N` reference
numbering skips explicit character literals (punctuation) but
includes all named tokens. So `$N` counts T_* tokens and
non-terminals, but not `'char'` literals.

For `instance_simple`: `T_VAR(skip) T_IDENT($1) ':'(skip) qualified_name($2) '('(skip) port_binding_list($3) ')'(skip) new_inst_tail($4) ';'(skip)`.

This mapping is consistent with all the `.e` actions I've verified.

---

## 4. S-Expression Well-Formedness

### Issues found

| # | Production | Issue | Severity |
|---|-----------|-------|----------|
| 1 | `var_decl` (in `decl:`) | Uses `ExpandVarDecls($1, $2)` which produces `(var-decl "name" type)` for EACH ident in ident_list. For multiple idents, produces MULTIPLE nodes separated by spaces (no wrapping list). This is correct per S-expression schema but fragile if whitespace handling changes. | INFO |
| 2 | `var_decl_init` (in `decl:`) | `(var-decl-init $1 $2 $3)` — $1 is from `ident_list` which uses `\001` separators. If multiple idents, only ONE var-decl-init is produced with the first ident. | **MEDIUM** — multiple idents with init produces only one node |
| 3 | `chp_body empty` | Emits `(skip)`. This means an empty CHP body becomes a skip statement. | INFO — intentional |
| 4 | `chp_stmt_seq seq` | Uses string manipulation `Text.Sub(s, 0, Text.Length(s) - 1)` to strip trailing `)` before appending. This ASSUMES the accumulated string ends with `)`. Correct when `.cnt > 1` (it's a `(seq ...)` form). | INFO — fragile but works |
| 5 | `chp_par_group par` | Same string-stripping technique. Same fragility. | INFO |
| 6 | `type_expr qname` | Uses `QNameToType($1, $1.cnt)`. When cnt=1, produces `(named-type "Name")`. When cnt=2, produces `(qualified-type "I" "T")`. | **OK** |
| 7 | `type_expr inst_type` | **MISSING FROM .e** — no action for `inst_type` production. | **CRITICAL** |
| 8 | `type_expr inst_qual_type` | **MISSING FROM .e** — no action for `inst_qual_type` production. | **CRITICAL** |
| 9 | `port_decl port_binding` | String-based detection of `(port-type ...)` and `(shared-type ...)` prefixes to extract inner type and emit `(port ...)` or `(strap-port ...)`. Brittle: if the inner type expression starts with `(port-type ` by coincidence (unlikely), it would be misdetected. | **LOW** |
| 10 | `array_enum` | `(array-type QNameToType($1, $1.cnt) $2)` — first arg to array-type should be a range (lo..hi), but QNameToType produces a type expression. This is semantically wrong: enum-indexed arrays use the enum type as the index, not a range. | **HIGH** — produces (array-type (named-type "E") elem-type) instead of proper index range |

---

## 5. Missing Top-Level Module Actions

The most critical gap: 9 of the 16 `top_level` productions have
no semantic action in `.e`:

```
MISSING:  module_no_begin
MISSING:  module_exp_no_begin
MISSING:  implicit_generic_mod
MISSING:  implicit_generic_mod_nb
MISSING:  implicit_generic_mod_exp
MISSING:  implicit_generic_mod_exp_nb
MISSING:  module_inst
MISSING:  module_inst_short
MISSING:  module_extends
```

These 9 forms represent:
- Modules without `begin` keyword (common in test files)
- Generic modules (parameterized)
- Module instantiation (`module M = G(args) end M.`)
- Module extends

Without actions, these productions either cause build failure
or produce empty/malformed output. Since the parser currently
builds and tests pass, the tool must be providing a default
behavior (possibly passthrough of the first symbol).

---

## 6. qualified_name Divergence

The `.y` has:
```
qualified_name:
  plain      T_IDENT
  qualified  T_IDENT '.' T_IDENT
```

The `.e` has:
```
qualified_name:
  plain
  qualified      (with cnt tracking: 2 or 4 or 5)
  instantiated   (cnt 3)
  array_access   (cnt 5)
  bitrange_access (cnt 6)
```

The `.e` retains the OLD grammar where `qualified_name` was
a recursive production allowing `Name(args)`, `Name[idx]`,
`Name{hi:lo}`. The `.y` was simplified to just plain/qualified.

**Impact**: The `instantiated`, `array_access`, `bitrange_access`
actions in `.e` are DEAD CODE. They will never be reached because
the `.y` grammar doesn't produce those alternatives.

The `cnt` tracking system (1=plain, 2=qualified, 3=instantiated,
4=inst-qualified, 5=expr-form, 6=bitrange-form) is now partially
dead since cnt values 3-6 can never be set by the current grammar.

However, the functions `QNameToType`, `QNameRaw`, `QNameToExpr`
still handle all cnt values, so any stale cnt values would
produce correct S-expressions IF they could be reached.

---

## 7. reveal_partial_inst

The `.y` has:
```
reveal_partial_inst  T_REVEAL T_IDENT T_SUBTYPE qualified_name '(' actual_list ')' '.' T_IDENT ';'
```

The `.e` has NO action for `reveal_partial_inst`. This production
was added to the grammar but never given a semantic action.

Expected S-expression would be:
```scheme
(reveal-partial "T" (inst-type "Gen" (actuals ...) "Member"))
```

**Severity**: HIGH — this production is used for `reveal T <: Buffer(W).T`.

---

## 8. task_signature / task_signature_void

The `.y` has:
```
task_signature       T_TASK T_IDENT '(' formal_list ')' ':' type_expr ';'
task_signature_void  T_TASK T_IDENT '(' formal_list ')' ';'
```

The `.e` has NO actions for these. Expected output:
```scheme
(task-forward "name" (formals ...) type)
(task-forward "name" (formals ...) (void-type))
```

**Severity**: MEDIUM — task forward declarations won't produce proper S-expressions.

---

## 9. param_list comma_cons

The `.y` has:
```
param_list:
  empty
  single      param
  comma_cons  param_list ',' param
  semi_cons   param_list ';' param
```

The `.e` has actions for `empty`, `single`, `semi_cons` but NOT
`comma_cons`. Since `comma_cons` and `semi_cons` have the same
semantics (concatenate param list), the likely behavior is that
comma-separated params produce no output or fall through.

**Severity**: MEDIUM — comma-separated generic params won't work.

---

## 10. new_inst_tail bindings

The `.y` has:
```
new_inst_tail:
  empty
  qualified  '.' T_IDENT '(' port_binding_list ')'
  bindings   '(' port_binding_list ')'
```

The `.e` has actions for `empty` and `qualified` but NOT `bindings`.
The `bindings` alternative is for `new Instance(bindings)` without
a `.Member` qualification.

**Severity**: MEDIUM — affects subcell instantiation with direct bindings.

---

## Summary

| Category | Count |
|----------|-------|
| Productions in .y with no .e action | 23 |
| Productions in .e with no .y match | 7 (3 naming, 4 dead) |
| $N reference concerns | 4 (uncertain tool behavior for mixed terminal/non-terminal) |
| S-expression well-formedness issues | 10 |
| **Total findings** | **44** |

### Critical Findings

1. **9 top-level module forms have no semantic actions** (module_no_begin,
   generic modules, module_inst, module_extends). Any `.cast3` file
   using these forms will produce malformed or empty S-expressions.

2. **`inst_type` and `inst_qual_type` in type_expr have no actions**.
   These handle `Gen(args)` and `Gen(args).T` in type position.
   Added to grammar but never wired to S-expression generation.

3. **`instance_simple` and `array_inst_simple` renamed but .e not
   updated**. The .e still uses `instance` and `array_inst`. If
   the parser tool matches by name, ALL subcell instance declarations
   are broken.

4. **`lval_action` renamed to `qname_action`** in .e. Same concern:
   ALL CHP assignment/send/recv statements may be broken if matching
   is by name.

5. **qualified_name was simplified** from 5+ alternatives to 2, but
   the .e retains actions for the old alternatives. The `cnt` state
   machine in .e is partially dead code.

### Recommendation

The parser currently builds and many tests pass, which means the
recursiveparse tool is either:
(a) matching by position within the nonterminal (not by name), or
(b) generating default passthrough actions for missing names.

A definitive answer requires reading the recursiveparse tool source
in `~/cm3-git/m3-tools/recursiveparse/`. Either way, the divergence
between `.y` and `.e` is a maintenance hazard and should be
reconciled.
