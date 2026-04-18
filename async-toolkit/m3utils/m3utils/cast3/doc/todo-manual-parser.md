# TODO: Manual and Parser Fixes

Date: April 17, 2026.

Combined from user decisions, review triage, and review2 reports.

---

## Parser: Remove (manual is the spec)

- [ ] `eq_assign` — `=` as assignment (manual says `:=` only)
- [ ] `choose()` — not in CHP-3
- [ ] `mod_extends` and all `extends_*` productions
- [ ] `abstraction_full`, `abstraction_forward`, `abs_contract_*`
- [ ] `mod_inst` — module instantiation (modules have no params)
- [ ] `implicit_generic_mod`, `implicit_gmod_no_begin`, `implicit_gmod_exp` — module param lists
- [ ] `formal_none` — direction is required on all formals
- [ ] `dir_after_colon` — only `-ident : T`, not `ident : -T`
- [ ] `process_methods`, `subtype_process`, `method_decl_*` — object system remnants
- [ ] `reveal_proc_method`, `reveal_task_method` — reveal inside process blocks
- [ ] `procedure` generic parameter kind — only nat, int, bool, interface
- [ ] `forward_proc`, `forward_proc_void`, forward task forms — no declarations in modules, only definitions
- [ ] `strap` type constructor — replaced by `shared`
- [ ] `++`/`--` from `postfix_expr` (keep as statement only)
- [ ] Comma separator from `formal_list` — semicolons only between declarations
- [ ] `reveal_proc_ports` — redundant (ports already in interface bound)
- [ ] `module_no_begin` — `begin...end` is always required on modules

## Parser: Add / Fix (manual is the spec)

- [ ] Two-arg `assert(expr, expr)` production
- [ ] `string(expr, expr)` production (keyword conflict with type)
- [ ] Regenerate with `T_DIV_KW` and `T_MOD_KW` tokens
- [ ] Relational operators non-associative (`shift_expr rel_op shift_expr`)
- [ ] Field access on `postfix_expr`, not just `primary_expr`
- [ ] Verify `0b` and `0o` literal prefixes in lexer
- [ ] Channel declarations: untyped `var c := new(channel)`
- [ ] Record field initializers (`x : bits[6] := 0`)
- [ ] Empty records
- [ ] Empty enumerations
- [ ] Multi-name `from` import (`from I import x, y;`)
- [ ] `as` clause in multi-import (`import A, B as C;`)
- [ ] Port map on partial reveal (`reveal T <: X.T (R => ReadPort)`)
- [ ] Instantiated qualified type in BNF (`Intf(args).T`)
- [ ] `shared` type constructor (replacing `strap`)
- [ ] `string` type token and production (`var s : string`)
- [ ] `represents` encoding: accept hex literals, not just decimal
- [ ] Bounded generic params (`W : nat[1..64]`) — manual BNF has it, parser doesn't
- [ ] Parameterized exports (`exports I(args)`) — parser only has `ident_list`
- [ ] `new` keyword required for instance declarations (fix manual to match)
- [ ] Variable re-initialization: fresh allocation each loop iteration

## Manual: Spec clarifications

- [ ] Dot disambiguation: if `a` names both an interface and a variable, elaboration error
- [ ] `string` keyword: needs dedicated production for `string(x, base)` since `string` is reserved as a type
- [ ] `log2(0)` and `log2(negative)`: checked runtime errors (deviates from FCSP — note clearly)
- [ ] `option`/`map`/`seq` types: ghost-only, not general-purpose
- [ ] Instance declarations require `new` keyword (update manual examples)
- [ ] `begin...end` required on all modules (no optional form)

## Manual: Document

- [ ] Compound assignments (`+=` etc.) — sugar, "v evaluated once" semantics
- [ ] `_` nondeterministic value — bitbucket and arbitrary value
- [ ] Simulation-only functions: `random`, `simtime`, `walltime`, `time` — follow FCSP
- [ ] Module initialization order: topological sort by import deps, per M3
- [ ] Record field writability: `e.f` is writable if `e` is writable
- [ ] Array shape, rank, layout definitions (from FCSP)
- [ ] Array bounds checking: checked runtime error
- [ ] Array partial indexing for multidimensional arrays
- [ ] Multidimensional arrays: nested `array of` syntax (no FCSP comma form)
- [ ] Open arrays (`array of T`) as CHP-3/M3 addition
- [ ] Shift operators `<<` `>>`: two's-complement, sign extension, negative shift
- [ ] `**` exponentiation: prose definition (only in precedence table now)
- [ ] `=` and `#` accept integer or boolean operands (not mixed)
- [ ] `+` overload signatures (int+int, string+string, int+string)
- [ ] `print` FCSP delta: true prints `0x1` not `-0x1`
- [ ] `string(x, base)` cross-reference in built-in functions table
- [ ] `b2i` wording fix: b2i(true)=1 in both CHP-3 and FCSP; raw coercion is the delta
- [ ] `i2b` formal signature: `i2b(-n : int) : bool`
- [ ] Conditional expression: non-taken branch is not evaluated
- [ ] Type operations (first/last/succ/pred/ord/val): signatures, edge cases (succ(last) and pred(first) are errors)
- [ ] `rep`/`abstract`/`decode`: formal signatures, decode invalid pattern behavior
- [ ] `bitsize`/`bytesize`: formal definitions, valid argument types, bytesize formula
- [ ] `pack` array-within-struct packing order (element 0 in LSBs)
- [ ] `unpack` FCSP delta note (expression vs statement)
- [ ] Counted loop `Lo..Hi` range form (not just `N`)
- [ ] Sequential composition error propagation
- [ ] Simple-if `#[...]` narrative semantics
- [ ] `[G]` shorthand for wait (FCSP: `[G -> skip]`)
- [ ] Slack constraint: `0 <= cS - cR <= Sigma` in send/receive section
- [ ] Receive-discard `L?` as statement (for nil channels)
- [ ] Self-export differs from M3 — note with cross-reference
- [ ] Implicit module instantiation (backing module auto-instantiated)
- [ ] Exports clause parameters must come from like-named interface
- [ ] Import scope: top-level of interfaces/modules only
- [ ] Name shadowing: inner scope shadows outer (M3 rule)
- [ ] BNF: define `<send_stmt>` and `<recv_stmt>` (referenced but undefined)
- [ ] BNF: add ghost types (`option`, `map`, `seq`)
- [ ] BNF: add `pack`, `unpack`, `log2`, `none`, `some`
- [ ] BNF: add set literal constructor
- [ ] `<; i:N:body>` — move from reduce_loop to statement section in BNF
- [ ] Remove `{ expr_list }` anonymous aggregate from BNF
- [ ] Option types (`none`, `some`) — already for ghosts, ensure manual covers them
- [ ] Fixed-width types section (triage #1)
- [ ] Assignability rules section (triage #2)
- [ ] Bitwise operator type signatures (triage #4)
- [ ] Bit-range semantics: result type, writability, empty range (triage #5)
- [ ] Expression type rule: unbounded integer (triage #6)
- [ ] Evaluation order: left-to-right, exactly-once (triage #7)
- [ ] FCSP built-in functions: min, max, abs, log2 (triage #8)
- [ ] Send/receive type checking rules (triage #9)
- [ ] Parallel composition: interleaving, error propagation, precedence (triage #10)
- [ ] Guard evaluation order: indeterminate (triage #11)
- [ ] Deadlock definition (triage #12)
- [ ] Revelation scope: non-transitive, follow M3 (triage #15)
- [ ] Type equivalence: structural (triage #16)
- [ ] Overflow semantics: two's-complement language (triage M1)
- [ ] Bool-to-int: true=1, delta from FCSP (triage M2)
- [ ] Default initializers table (triage M3)
- [ ] Division by zero: / returns 0 per FCSP (triage M4)
- [ ] Relational result type: all return bool (triage M5)
- [ ] Reduction identity elements table (triage M6)
- [ ] Short-circuit &&/|| type rules (triage M7)
- [ ] Assignment eval order: lvalue before expr (triage M8)
- [ ] No-guard-true error case (triage M9)
- [ ] Nondeterministic fairness: no guarantee (triage M10)
- [ ] Statement outcomes: terminate/error/loop (triage M11)
- [ ] Generic substitution: semantic not textual (triage M12)
- [ ] Module begin..end: executes once, topo order (triage M13)
- [ ] Module always exports like-named interface (triage M14)
- [ ] Modules have no parameter list (triage M15)
- [ ] Exports vs reveal examples (triage M16)

## Manual: Note intentional departures

- [ ] No exceptions (L2)
- [ ] No READONLY parameter mode (L4)
- [ ] No UNSAFE modules (L5)
- [ ] No object types (L6)
- [ ] No implicit variable declarations (L14)
- [ ] No FCSP node ports — use `shared` instead (L13)
- [ ] No `choose()` — use `<? ... >` instead
- [ ] No `log4` (FCSP has it, CHP-3 does not)
- [ ] No `wait` (FCSP has it, CHP-3 does not — use simulation-only if needed)
- [ ] FCSP type naming mapping table (L12)
- [ ] `log2(0)` and `log2(negative)` are errors (FCSP returns values — note delta clearly)
