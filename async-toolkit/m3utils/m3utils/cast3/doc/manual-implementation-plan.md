# Implementation Plan: Manual Revision → Toolchain Updates

April 26, 2026

The manual revision (commits `c858b26c5` and `115cf43f3`) made
several language changes. This document plans the corresponding
updates to the parser, elaborator, interpreter, and compiler.

## 1. Replicated Guards Inside Guard Lists

**Manual change:** Guard lists in `[...]`, `#[...]`, and `*[...]`
may contain replicated guard elements `([] i:N: guard)` and
`(: i:N: guard)`, not just explicit guards.

**Current state:** The parser (`cast3.y:305-306`) treats replicated
selections as standalone `chp_stmt` alternatives. They consume an
entire `guard_list` as their body. They cannot appear as elements
inside another guard list.

### Parser (`cast3/parse/src/cast3.y`)

- Add a `guard_element` nonterminal that includes both explicit
  guards and replicated guard expansions:

  ```
  guard_element:
      expr T_ARROW chp_stmt_seq           /* explicit guard */
    | T_ELSE T_ARROW chp_stmt_seq         /* else guard */
    | '(' T_DBRACKET T_IDENT ':' range ':' guard ')' /* repl det */
    | '(' ':' T_IDENT ':' range ':' guard ')'        /* repl nondet */
    ;
  ```

- Rewrite `guard_list` to use `guard_element`:

  ```
  guard_list:
      guard_element
    | guard_list ':' guard_element        /* nondet separator */
    | guard_list T_DBRACKET guard_element /* det separator */
    ;
  ```

- The existing `chp_repl_det` and `chp_repl_nondet` productions
  (lines 305-306) can remain as standalone statement forms OR be
  removed if the guard-element form subsumes them. Decide based
  on whether standalone replicated selection (not inside `[...]`)
  is still useful syntax.

- S-expression output: replicated guard elements should emit
  `(repl-det-guard "i" (range lo hi) guard)` and
  `(repl-nondet-guard "i" (range lo hi) guard)` nodes inside
  the guard list. Update `sexp-schema.md` accordingly.

### Elaborator (`cast3/elaborate/src/elaborate.scm`)

- The elaborator must recognize `repl-det-guard` / `repl-nondet-guard`
  nodes inside guard lists and expand them at elaboration time
  (constant bound required). Search for where guard lists are
  processed — likely near `sel`, `det-sel`, `simple-if`, and
  `repetition` handling.

### Interpreter (`cast3/elaborate/src/interp.scm`)

- `interp-sel-det` and `interp-sel-nd` process guard lists.
  They must recognize replicated guard elements and expand them
  before evaluating. Look at lines ~2580-2700.

### Compiler (`csp/src/codegen-m3.scm`)

- The codegen must handle replicated guard elements in its
  guard-list processing. These are expanded at compile time
  (constant bound), so the generated M3 code has the flat
  guard list. No runtime expansion needed.

---

## 2. Default Parameter Values for Procedures

**Manual change:** `-` (input) parameters may have defaults:
`procedure foo(-x : nat := 0; -y : nat)`. Constant expressions
only. `+` and `+-` parameters cannot have defaults.

**Current state:** NOT supported anywhere. The parser grammar
(`cast3.y:97-103`) has no `:=` in formal declarations.

### Parser (`cast3.y`)

- Extend the `formal` production (~line 102) to accept an
  optional initializer:

  ```
  formal:
      formal_direction ident_list ':' type_expr
    | formal_direction ident_list ':' type_expr T_ASSIGN expr
    ;
  ```

- Restrict syntactically or in the S-expression: only `-`
  direction may have a default. The parser can accept it for
  all directions and let the elaborator reject `+` / `+-`
  with defaults.

- S-expression output: `(formal-param "-" "x" (nat-type) (int-lit 0))`
  — add optional 5th element for the default expression.

- Update `sexp-schema.md` with the new `formal-param` shape.

### Elaborator (`elaborate.scm`, `elab-typecheck.scm`)

- When processing a procedure call, if an argument is omitted
  and the corresponding formal has a default, substitute the
  default value. The default must be a constant expression
  (evaluate at elaboration time).

- Reject defaults on `+` and `+-` parameters (`elab-typecheck.scm`,
  near the formal parameter processing, ~line 715).

- Support named parameter syntax at call sites: `foo(y := 42)`
  uses the default for `x`.

### Interpreter (`interp.scm`)

- Procedure call dispatch (~lines 1550-1600): when binding
  parameters, check for missing arguments and fill in defaults
  from the procedure definition.

### Compiler (`codegen-m3.scm`)

- The generated M3 procedure will have all parameters (no M3
  default params). The caller-side code generation must insert
  default values for omitted arguments at the call site.

---

## 3. Constants Inside CHP Blocks

**Manual change:** `const` declarations permitted inside `chp{}`
as syntactic convenience, evaluated at elaboration time.

**Current state:** NOT supported. The parser grammar has `const`
only at the top-level declaration level (`cast3.y:50`). The
`chp_body` and `var_block_items` productions have no `const`.

### Parser (`cast3.y`)

- Add `const` to the `block_decl` or `var_block_items` production
  (~line 331-344):

  ```
  var_block_item:
      var_decl
    | const_decl        /* NEW */
    ;

  const_decl:
      T_CONST T_IDENT '=' expr ';'
    | T_CONST T_IDENT ':' type_expr '=' expr ';'
    ;
  ```

- S-expression output: `(const-def "name" expr)` or
  `(const-def "name" type expr)` inside the CHP body.

### Elaborator

- Recognize `const-def` inside CHP blocks. Evaluate the
  expression at elaboration time (it must be a constant
  expression). Bind the name in the elaboration-time
  environment, NOT the runtime environment.

- Error if the const expression references runtime variables.

### Interpreter

- `interp-stmt` (~line 1630-1740): add a handler for `const-def`
  that evaluates the expression and binds it as a read-only
  value in the environment. Subsequent assignments to the name
  should error.

### Compiler

- Treat `const-def` inside CHP the same as a module-level const:
  evaluate at compile time, inline the value at use sites.

---

## 4. Port Compatibility Relaxation

**Manual change:** Port compatibility follows assignment
compatibility (subtypes allowed, with truncation/checking
semantics). Previously required exact structural equality.

**Current state:** `elab-typecheck.scm:2486` uses `(equal? pt bt)`
— exact structural match.

### Elaborator (`elab-typecheck.scm`)

- Replace the `(equal? pt bt)` check (~line 2486) with a call
  to an assignability predicate. The predicate should check:

  - Same type family (both nat, both bits, etc.)
  - Width compatibility per assignment rules:
    - `bits[W1]` → `bits[W2]`: always OK (truncates)
    - `nat[lo1..hi1]` → `nat[lo2..hi2]`: OK if source range
      ⊆ target range; otherwise warning (proof obligation)
    - `bits[W]` ↔ `nat[W]`: OK (mutual subtypes)

- For information-loss cases (wider → narrower nat), emit a
  warning noting the proof obligation, NOT an error.

- Direction must still match exactly (input↔input, output↔output).

- This function is `check-port-bindings!` at ~line 2465.

### Compiler

- The generated channel operations may need type coercion at
  send/receive sites if port types differ (e.g., truncation
  on a bits[16] → bits[8] channel). Currently the types are
  identical so no coercion is needed. The codegen must insert
  masking/range-check operations when types differ.

---

## 5. Underscore Restrictions

**Manual change:** `_` is legal only in three contexts: `R!_`
(send), `x := _` (assignment to finite type), `L?_` (receive
discard). NOT legal in subexpressions like `1 + _`.

**Current state:** The parser (`cast3.y:433`) parses `_` as a
`nondet` primary expression. It appears in the general expression
grammar so it IS currently legal in subexpressions.

### Elaborator (`elab-typecheck.scm`)

- Add a check in expression type-checking: if a `nondet` node
  appears as a child of any binary/unary operator, error.
  `nondet` is only legal as:
  - The RHS of a send statement
  - The RHS of an assignment statement
  - (Receive-discard is a separate parse — `expr '?' '_'`)

- The check should walk the expression tree and reject `nondet`
  anywhere except the top level of a send or assignment.

### Interpreter (`interp.scm`)

- The interpreter already errors on unbounded nondeterminism
  (~line 1059-1077). No change needed if the elaborator catches
  subexpression uses first. But for defense in depth, `eval-expr`
  should error if it encounters `nondet` in a subexpression
  context.

---

## 6. Guarded Repetition in Grammar (Already Done?)

**Manual change:** `*[ guard_list ]` is valid repetition syntax
(exits when no guard is true).

**Current state:** The parser (`cast3.y:298`) already has
`loop_guarded: '*' '[' expr T_ARROW chp_body ']'` — but this
only handles a SINGLE guard. The manual now says `*[ guard_list ]`
with multiple guards.

### Parser (`cast3.y`)

- Extend `loop_guarded` (~line 298) to accept a full guard list:

  ```
  loop_guarded:
      '*' '[' guard_list ']'
    ;
  ```

  This replaces the single-guard form. A single guard is just
  a guard_list with one element.

- S-expression output: `(loop-guarded (guard ...) (guard ...) ...)`
  — same as selection but with loop semantics.

- Currently, `loop_guarded` emits a different S-expression node
  than `loop`. Verify the elaborator/interpreter/compiler handle
  both forms.

### Elaborator, Interpreter, Compiler

- Must handle multi-guard repetition: evaluate all guards, if
  any is true execute its body, repeat. If no guard is true, exit.
  This is the same as `*[ [ g1 -> S1 [] g2 -> S2 ] ]` but with
  exit-when-false semantics instead of block-when-false.

- The interpreter's `interp-loop-guarded` (~line 2689) currently
  handles single-guard. Extend to iterate over a guard list.

---

## 7. Procedures Cannot Call Tasks

**Manual change:** Procedures may not call tasks. This enforces
purity (no indirect channel access).

**Current state:** PARTIALLY enforced. `elab-typecheck.scm:975-1035`
checks for channel operations inside procedures and rejects
task *declarations* inside procedures. But it does NOT check
whether a procedure *calls* a task.

### Elaborator (`elab-typecheck.scm`)

- In `check-proc-body-blocking!` (~line 1028-1034): when a
  `(call ...)` node is encountered, look up the called name
  in the type environment. If it resolves to a `task-def`,
  emit a fatal error: "procedure 'X' calls task 'Y' —
  procedures may not call tasks."

- This requires the type environment to be available during
  the blocking check. If it isn't currently threaded through,
  add it as a parameter.

---

## 8. Default Initializer: first(T)

**Manual change:** Default initializer for all types is `first(T)`.
No explicit initializer required for subranges excluding 0.

**Current state:** Already correct in the interpreter
(`interp.scm:2389-2430`). `nat[lo..hi]` defaults to `lo`.

### Elaborator

- Verify that the elaborator's default initializer logic matches
  the interpreter's. Search for default value assignment in
  `elaborate.scm` — it may have a separate implementation.

### Compiler (`codegen-m3.scm`)

- Verify that the generated M3 code uses the correct default.
  For `nat[5..10]`, the M3 initializer should be 5, not 0.
  Search for where variable initialization is generated.

---

## 9. Shared Variable Semantics: Follow FCSP

**Manual change:** Shared variable semantics follow FCSP exactly.
No implicit synchronization. Designer responsible for correctness.

**Current state:** This is a documentation change with no direct
code impact. The elaborator's shared variable checks
(`elab-typecheck.scm:~1957-1975`) already enforce basic wiring
sanity (no dangling readers/writers). No additional code changes
needed.

### Future work

- The synthesizer (`synth-rtl.scm`) should restrict shared
  variables to `array [0..N-1] of shared bits[1]` (the only
  synthesizable form). This is an implementation restriction,
  not a language restriction. Add the check in the synthesis
  path, not the elaborator.

---

## 10. F1: Remove extends/replace

**Manual change:** Module `extends` / `replace` is removed from
the language.

**Current state:** The parser grammar has `module_extends` and
`replace_stmt` productions. The S-expression schema has
`module-extends` and `replace` nodes. A test file
`tests/multi_replace.cast3` exists.

### Parser (`cast3.y`)

- Remove or comment out the `module_extends` production and
  the `replace_stmt` production. Find them by searching for
  `extends` and `replace` in the grammar.

- Remove the `extends` and `replace` reserved words from the
  lexer if they have no other use.

### S-expression schema (`contracts/sexp-schema.md`)

- Remove `module-extends` and `replace` node definitions.

### Test files

- Remove or rename `tests/multi_replace.cast3` to
  `tests/expected-error/multi_replace.cast3` (it should now
  be a parse error).

### Elaborator

- Remove any handling of `module-extends` and `replace` nodes.
  Search in `elaborate.scm`.

---

## 11. F38: Remove Process Type Methods

**Manual change:** Process type methods (proc_method, task_method,
method_override, etc.) are removed.

**Current state:** The parser implements these productions. The
S-expression schema defines corresponding nodes. No test files
exercise them. No manual documentation exists.

### Parser (`cast3.y`)

- Remove `proc_method`, `task_method`, `method_override`,
  `reveal_proc_method`, `reveal_task_method` productions.

### S-expression schema

- Remove corresponding node definitions.

### Elaborator

- Remove any handling of method-related nodes.

---

## 12. F2: Remove branded

**Manual change:** `branded` keyword is fully removed.

### Parser

- Remove `T_BRANDED` token and any production referencing it.

### Lexer

- Remove `branded` from the keyword table.

### Reserved word list

- Remove `branded` from chapter 18 of the manual.

---

## Priority Order

1. **Replicated guards in guard lists** (§1) — CRITICAL, affects
   language expressiveness and was a root cause of the
   `*[ [ g -> S ] ]` confusion.
2. **Guarded repetition with multiple guards** (§6) — CRITICAL,
   same root cause.
3. **Constants in CHP** (§3) — HIGH, enables cleaner designs.
4. **Default parameters** (§2) — HIGH, ergonomic improvement.
5. **Underscore restrictions** (§5) — MEDIUM, prevents misuse.
6. **Port compatibility relaxation** (§4) — MEDIUM, enables
   natural subtyping at boundaries.
7. **Remove extends/replace/branded/methods** (§10-12) — LOW,
   cleanup only.
8. **Procedures cannot call tasks** (§7) — already partially
   enforced, just complete the check.
9. **Default initializer** (§8) — already implemented, verify.
10. **Shared variable semantics** (§9) — documentation only.

---

## Testing Strategy

For each change:
1. Add parser test (`.cast3` + `.expected.sexp`) for the new syntax
2. Add elaborator test for error cases (reject what should be rejected)
3. Add interpreter test (`.cast3` + `.expected-output`) for runtime behavior
4. Add compiler test (build + run through cast3c/cspc)
5. Verify existing test suites still pass

Do NOT write alternative implementations. Test the actual feature.
