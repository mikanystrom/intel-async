# TODO: Documentation Changes

Date: April 17, 2026.
For: doc agent.
Verified against current manual — only genuinely missing items.

---

## Chapter: Types

- [ ] Default initializers: add a standalone table covering all types
  (nat→0, int→0, bits→0, sbits→0, bool→false, string→"",
  enum→first value, record→per-field defaults, array→per-element).
- [ ] Record field writability: state that `e.f` is writable if
  `e` is writable.
- [ ] Array shape, rank, layout: add formal definitions (from FCSP).
- [ ] Array bounds checking: state that out-of-bounds access is a
  checked runtime error.
- [ ] Array partial indexing for multidimensional arrays: document.
- [ ] `option`/`map`/`seq`: add cross-reference in Types chapter
  noting these exist for ghost variables (details in ghost chapter).

## Chapter: Operators and Expressions

- [ ] Shift operators `<<` `>>`: add prose definition.  Two's-complement
  interpretation, sign extension on arithmetic right shift, negative
  shift amount (`x >> (-n)` is `x << n`).
- [ ] `**` exponentiation: add prose definition (currently only in
  precedence table).
- [ ] `+` overload: add formal signatures table in expressions chapter
  (`+(int,int):int`, `+(string,string):string`, `+(int,string):string`,
  `+(string,int):string`).
- [ ] `_` nondeterministic value: document as lvalue (discard: `L?_`)
  and as expression (arbitrary value: `R!_`).
- [ ] Conditional expression: state that the non-taken branch is not
  evaluated.

## Chapter: Built-in Functions

- [ ] `log2(0)` and `log2(negative)`: state these are checked runtime
  errors.  Note: deviates from FCSP (which returns values).
- [ ] Type operations (first/last/succ/pred/ord/val): add formal
  signatures with direction markers.  Edge cases: `succ(last(T))`
  and `pred(first(T))` are checked runtime errors (per M3).
- [ ] `rep`/`abstract`/`decode`: add formal signatures and semantics.
  `decode` with invalid bit pattern: checked runtime error.
- [ ] `bitsize`/`bytesize`: state valid argument types (fixed-width
  only).  Define `bytesize(T) = ceil(bitsize(T)/8)`.
- [ ] `pack` array-within-struct packing order: element 0 in LSBs,
  earlier indexes change slowest for multidimensional.  From FCSP.
- [ ] Simulation-only functions: document `random`, `simtime`,
  `walltime`, `time`.  Follow FCSP.  Note: not synthesizable.

## Chapter: Statements

- [ ] Assignment: state explicitly that target is updated after
  expression is fully evaluated.
- [ ] Receive-discard `L?` as standalone statement (no target
  variable).  For nil channels or discarding values.
- [ ] Sequential composition error propagation: if S1 errors or
  loops forever, S2 is not executed.
- [ ] Counted loop `Lo..Hi` range form: add to prose (BNF has it,
  prose only shows `<i:N:body>`).
- [ ] Compound assignments (`+=`, `-=`, `*=`, `/=`, `%=`, `&=`,
  `|=`, `^=`, `<<=`, `>>=`): document as sugar.  `v` evaluated
  once.
- [ ] Variable re-initialization in CHP loops: `var x` inside
  `*[...]` gets a fresh `x` each iteration.

## Chapter: Modules, Interfaces, Imports

- [ ] Implicit module instantiation: when you instantiate an
  interface, the backing module is automatically instantiated.
- [ ] Instance declarations require `new` keyword.
- [ ] Import scope: imports only at top level of interfaces/modules.
- [ ] Name shadowing: inner scope shadows outer (M3 rule).
- [ ] Dot disambiguation: if `a` names both an interface and a
  variable in the same scope, elaboration error.
- [ ] Self-export differs from M3: add cross-reference to
  SRC-RR-52 §2.5.2.

## Chapter: Intentional Departures

- [ ] No `choose()`; use `<? ... >` instead.
- [ ] No `log4`.
- [ ] `log2(0)` and `log2(negative)` are errors (FCSP returns values).

## BNF Chapter

- [ ] Define `<send_stmt>` and `<recv_stmt>` (referenced but never
  defined).
- [ ] Add ghost types: `option T`, `map from K to V`, `seq of T`.
- [ ] Add `pack(expr)`, `unpack(expr, type)`, `log2(expr)`.
- [ ] Add `none`, `some(expr)`.
- [ ] Add set literal constructor: `set of T { enum_list }`.
- [ ] Add instantiated qualified type: `ident(actuals).ident`.
- [ ] Remove `{ expr_list }` anonymous aggregate (not implemented).
