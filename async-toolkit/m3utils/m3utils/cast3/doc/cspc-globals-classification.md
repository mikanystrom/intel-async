# cspc Global State Variables — Classification

Every mutable global in the cspc compiler, classified by whether it must
be reset between procedure compilation units (PER-UNIT) or must survive
across them (PERSISTENT).

Sources: `csp/src/setup.scm`, `csp/src/cspc.scm`, `csp/src/passes.scm`,
`csp/src/vars.scm`, `csp/src/fold-constants.scm`, `csp/src/blocking.scm`,
`csp/src/inline.scm`, `csp/src/selection.scm`, `csp/src/handle-assign.scm`,
`csp/src/pack.scm`, `csp/src/loops.scm`, `csp/src/do.scm`,
`csp/src/analyze.scm`, `csp/src/comms.scm`, `csp/src/visit.scm`,
`csp/src/expr.scm`, `csp/src/codegen-m3.scm`.

---

## Classification key

- **PER-UNIT**: Must be reset/cleared before compiling each procedure.
  Holds intermediate results, analysis tables, or text snapshots for
  one compilation unit.

- **PERSISTENT**: Must survive across compilation units.  Holds
  configuration, type registrations, function/struct tables, or
  constants that are shared across all procedures.

- **DEBUG**: Mutable diagnostic/scratch variables set for interactive
  debugging in the REPL.  Not semantically required; safe to ignore for
  reset purposes but listed for completeness.

---

## Primary compilation state (setup.scm, passes.scm)

| Variable | File | Set by | Classification | Reason |
|----------|------|--------|----------------|--------|
| `*cell*` | setup.scm:37 | `loaddata!` | PER-UNIT | Raw loaded S-expression for one process |
| `*data*` | setup.scm:39 | `loaddata!` | PER-UNIT | CSP code portion of `*cell*` |
| `*cellinfo*` | setup.scm:40 | `loaddata!` | PER-UNIT | CAST port declarations for the process |
| `*the-proc-type-name*` | setup.scm:53 | `loaddata!` | PER-UNIT | Name of the process type being compiled |
| `*the-prog-name*` | setup.scm:120 | `loaddata!` | PER-UNIT | File-system name of the loaded program |
| `*the-text*` | setup.scm:54 | `loaddata!` | PER-UNIT | Desugared initial program text |
| `*the-structs*` | setup.scm:55 | `loaddata!` | PERSISTENT | Struct type definitions (shared across units) |
| `*the-funcs*` | setup.scm:56 | `loaddata!` | PERSISTENT | Function definitions (shared across units) |
| `*the-inits*` | setup.scm:57 | `loaddata!` | PER-UNIT | Initialization statements for the process |
| `*the-initvars*` | setup.scm:58 | `loaddata!` | PER-UNIT | Set of variable names referenced in `*the-inits*` |
| `*the-func-tbl*` | setup.scm:60 | `loaddata!` | PERSISTENT | Hash table: function name → definition |
| `*the-struct-tbl*` | setup.scm:61 | `loaddata!` | PERSISTENT | Hash table: struct name → definition |
| `*struct-text*` | cspc.scm:522 | `loaddata!` | PER-UNIT | Struct declarations prepended to program text |
| `*stage*` | setup.scm:152 | `compile2!`–`compile9!` | PER-UNIT | Current compilation stage identifier |
| `*language-mode*` | cspc.scm:289 | startup / cast3c setup | PERSISTENT | `'fcsp` or `'chp3`; dialect selector |

## Intermediate text variables (setup.scm:121–134, passes.scm)

All PER-UNIT.  These hold the program AST at each stage of `compile!`.

| Variable | File | Set by | Classification | Reason |
|----------|------|--------|----------------|--------|
| `text0` | setup.scm:122 | (unused in compile!) | PER-UNIT | Legacy/unused |
| `text1` | setup.scm:123 | `compile1!` | PER-UNIT | After loop-dummy uniquification |
| `text2` | setup.scm:124 | `compile2!` | PER-UNIT | After expression sequencing / inlining |
| `text3` | setup.scm:125 | `compile3!` | PER-UNIT | After struct send/recv + constant folding |
| `text4` | setup.scm:126 | `compile4!` | PER-UNIT | After uninit patching + constant binding |
| `text5` | setup.scm:127 | `compile5!` | PER-UNIT | After parallel→seq + dead code |
| `text5.1` | setup.scm:128 | `compile6!` | PER-UNIT | After global stmt inlining |
| `text5.2` | setup.scm:129 | `compile6!` | PER-UNIT | After pack/unpack copy insertion |
| `text6` | setup.scm:130 | `compile6!` | PER-UNIT | Alias of text5.2 after type analysis |
| `text7` | setup.scm:131 | `compile7!` | PER-UNIT | After block label insertion |
| `text8` | setup.scm:132 | `compile8!` | PER-UNIT | List of extracted blocks |
| `text9` | setup.scm:133 | `compile9!` | PER-UNIT | Final blocks after empty-block removal |
| `text10` | setup.scm:134 | (unused) | PER-UNIT | Reserved/unused |
| `inits1` | setup.scm:121 | (unused) | PER-UNIT | Legacy/unused |

## Analysis tables (setup.scm:136–148, vars.scm)

All PER-UNIT.  Built during `compile6!` via `make-the-tables`.

| Variable | File | Set by | Classification | Reason |
|----------|------|--------|----------------|--------|
| `*the-ass-tbl*` | setup.scm:136 | `make-the-tables` (compile6!) | PER-UNIT | Assignment table: var → list of assignments |
| `*the-use-tbl*` | setup.scm:137 | `make-the-tables` (compile6!) | PER-UNIT | Use table: var → list of uses |
| `*the-dcl-tbl*` | setup.scm:138 | `make-the-tables` (compile6!) | PER-UNIT | Declared integer ranges (base types, arrays peeled) |
| `*the-arr-tbl*` | setup.scm:139 | `make-the-tables` (compile6!) | PER-UNIT | Declared array types |
| `*the-prt-tbl*` | setup.scm:140 | `make-the-tables` (compile6!) | PER-UNIT | Port table from cellinfo |
| `*the-rng-tbl*` | setup.scm:141 | `make-the-tables` (compile6!) | PER-UNIT | Derived integer ranges (interval analysis) |
| `*the-loop-indices*` | setup.scm:142 | `make-the-tables` (compile6!) | PER-UNIT | All loop index variable names |
| `*proposed-types*` | setup.scm:143 | `propose-types!` (compile6!) | PER-UNIT | Smallest concrete integer type per variable |
| `*the-globals*` | setup.scm:145 | `compile3!` | PER-UNIT | Global constant table from inits |
| `*the-global-ranges*` | setup.scm:146 | `make-the-tables` (compile6!) | PER-UNIT | Ranges of global constant array values |
| `*the-struct-decls*` | setup.scm:148 | `compile5!` | PER-UNIT | Struct declarations found in text5 |

## Analyze-program results (cspc.scm)

| Variable | File | Set by | Classification | Reason |
|----------|------|--------|----------------|--------|
| `*analyze-result*` | cspc.scm:915 | `analyze-program` (run-compiler) | PER-UNIT | Result of initial analysis pass |
| `*unused-globals*` | cspc.scm:916 | `analyze-program` | PER-UNIT | Global vars declared in inits but unused in text |
| `*undeclared*` | cspc.scm:917 | `analyze-program` | PER-UNIT | Undeclared variables found during analysis |
| `*filtered-inits*` | cspc.scm:920 | (manual use) | PER-UNIT | Filtered initialization stmts |
| `*filtered-initvars*` | cspc.scm:921 | (manual use) | PER-UNIT | Filtered init var set |

## run-compiler / run-pass internal state (cspc.scm)

| Variable | File | Set by | Classification | Reason |
|----------|------|--------|----------------|--------|
| `*the-pass-results*` | cspc.scm:1384 | `run-compiler`, `run-pass` | PER-UNIT | Accumulates (pass, result) pairs for debugging |
| `*a*` | cspc.scm:1080 | `run-compiler` init; `handle-assign-rhs` | PER-UNIT | Debug: list of assignments visited |
| `*syms*` | cspc.scm:1081 | `run-compiler` init; `handle-assign-rhs` | PER-UNIT | Debug: list of symbol tables visited |
| `*eval-s*` | cspc.scm:1114 | `inline-evals` | PER-UNIT | Debug: list of eval statements visited |
| `*eval-syms*` | cspc.scm:1115 | `inline-evals` | PER-UNIT | Debug: list of symbol tables at eval sites |
| `sss` | cspc.scm:1107 | `handle-access-assign`, `handle-assign-rhs` | PER-UNIT | Debug: (expr, syms) pairs from make-simple |
| `*program-changed*` | cspc.scm:1612 | compile-time init | PERSISTENT | Constant display string |

## Name generators with persistent counters (cspc.scm)

These are closure objects with internal mutable counters.  They
accumulate across calls and are **never reset**.

| Variable | File | Set by | Classification | Reason |
|----------|------|--------|----------------|--------|
| `uniquify-tg` | cspc.scm:990 | top-level define | PER-UNIT | Counter for uniquified duplicate declarations; monotonic counter means names won't collide even without reset, but counter bloat is possible |
| `handle-eval-tg` | cspc.scm:1316 | top-level define | PER-UNIT | Counter for handle-eval temporaries; same concern |

**Note**: Most name generators are created as local variables inside
pass functions (`run-compiler`, `run-pass`, individual passes) and are
therefore naturally per-unit.  The two above are top-level defines and
persist.  They are safe because their counters only increase
(no collision risk), but for cleanliness they should be recreated per
unit.

## Inline / function-call state (inline.scm)

| Variable | File | Set by | Classification | Reason |
|----------|------|--------|----------------|--------|
| `*cbr-aliases*` | inline.scm:20 | `register-cbr-alias!`, `cbr-aliases-clear!` | PER-UNIT | CHP-3 call-by-reference alias table; cleared per function call, but must be empty at start of unit |
| `*last-copyio*` | inline.scm:9 | `handle-func` | DEBUG | Last copy-in/copy-out result |
| `assign-s` | inline.scm:5 | `inline-evals` visitor | DEBUG | Last assignment statement visited |
| `assign-fnam` | inline.scm:6 | `inline-evals` visitor | DEBUG | Last function name inlined |
| `assign-fres` | inline.scm:7 | `inline-evals` visitor | DEBUG | Last inline result |
| `crap` | inline.scm:10 | `handle-func` | DEBUG | Last inline sequence |

## Handle-assign state (handle-assign.scm, cspc.scm)

| Variable | File | Set by | Classification | Reason |
|----------|------|--------|----------------|--------|
| `*has-ass*` | expr.scm:4 | `handle-access-assign`, `handle-access-recv` | DEBUG | Last assignment/recv being processed |
| `*har-ass*` | handle-assign.scm:92 | `handle-assign-rhs` | DEBUG | Last assignment RHS being processed |
| `*rhs*` | cspc.scm:1091 | `handle-assign-rhs` | DEBUG | Current RHS expression |
| `*lhs*` | cspc.scm:1093 | `handle-assign-rhs` | DEBUG | Current LHS designator |
| `ha-a` | cspc.scm:1123 | `handle-actual` (inline.scm) | DEBUG | Last actual argument |
| `ha-at` | cspc.scm:1124 | `handle-actual` (inline.scm) | DEBUG | Last actual argument type |
| `ha-ft` | cspc.scm:1125 | `handle-actual` (inline.scm) | DEBUG | Last formal type |

## Selection state (selection.scm)

| Variable | File | Set by | Classification | Reason |
|----------|------|--------|----------------|--------|
| `msi-selection` | selection.scm:11 | `make-selection-implementation` | DEBUG | Last selection being processed |
| `*wif*` | selection.scm:109 | `implement-waiting-if` | DEBUG | Last waiting-if result |
| `*cwif*` | selection.scm:396 | `convert-waiting-if` | DEBUG | Last converted waiting-if |

## Fold-constants state (fold-constants.scm)

| Variable | File | Set by | Classification | Reason |
|----------|------|--------|----------------|--------|
| `fold-stmt-visit` | fold-constants.scm:383 | `fold-constants-*` visitor | DEBUG | Last statement visited by constant folder |
| `*xgs*` | fold-constants.scm:425 | `fold-constants-*` local-if handler | DEBUG | Last guard/stmt pairs in local-if folding |

## Blocking / loop state (blocking.scm, loops.scm)

| Variable | File | Set by | Classification | Reason |
|----------|------|--------|----------------|--------|
| `upl-result` | blocking.scm:235 | `unroll-parallel-loops` | DEBUG | Last unrolled parallel loop result |
| `*lx*` | loops.scm:149 | `generate-loop-statement-from-expression` | DEBUG | Last loop-expression RHS |

## Do-loop state (do.scm)

| Variable | File | Set by | Classification | Reason |
|----------|------|--------|----------------|--------|
| `rdr` | do.scm:4 | `remove-do` | DEBUG | Last remove-do result |

## Pack/unpack state (pack.scm)

| Variable | File | Set by | Classification | Reason |
|----------|------|--------|----------------|--------|
| `*unpack*` | pack.scm:11 | `insert-unpack-copies` | DEBUG | Last unpack statement encountered |
| `*pack*` | pack.scm:65 | `insert-pack-copies` | DEBUG | Last pack assignment encountered |

## Visit infrastructure state (visit.scm)

| Variable | File | Set by | Classification | Reason |
|----------|------|--------|----------------|--------|
| `*visit-s*` | visit.scm:18 | `prepostvisit-stmt` | DEBUG | Last statement being visited |
| `*stmt-previsit*` | visit.scm:21 | `prepostvisit-stmt` | DEBUG | Current pre-visitor function |
| `*stmt-postvisit*` | visit.scm:22 | `prepostvisit-stmt` | DEBUG | Current post-visitor function |
| `*expr-previsit*` | visit.scm:23 | `prepostvisit-stmt` | DEBUG | Current expression pre-visitor |
| `*expr-postvisit*` | visit.scm:24 | `prepostvisit-stmt` | DEBUG | Current expression post-visitor |
| `*type-previsit*` | visit.scm:25 | `prepostvisit-stmt` | DEBUG | Current type pre-visitor |
| `*type-postvisit*` | visit.scm:26 | `prepostvisit-stmt` | DEBUG | Current type post-visitor |
| `*visit-x*` | visit.scm:290 | expression visitor | DEBUG | Debug accumulator for expression visits |
| `*visit-c*` | visit.scm:291 | expression visitor | DEBUG | Debug flag for expression visitor |

## Misc cspc.scm globals

| Variable | File | Set by | Classification | Reason |
|----------|------|--------|----------------|--------|
| `*bad-s*` | cspc.scm:666 | `desugar-stmt` | DEBUG | Last bad statement in desugaring |
| `*bad-last*` | cspc.scm:667 | `desugar-stmt` | DEBUG | Previous bad statement |
| `*s*` | cspc.scm:669 | `desugar-stmt` | DEBUG | Current statement in desugar |
| `*last*` | cspc.scm:670 | `desugar-stmt` | DEBUG | Previous statement in desugar |
| `*var-s*` | cspc.scm:671 | `desugar-stmt` | DEBUG | Variable statement in desugar |
| `*last-var*` | cspc.scm:677 | `desugar-stmt` | DEBUG | Last variable desugar result |
| `*last-assign*` | cspc.scm:774 | `desugar-assign-operate` | DEBUG | Last desugared assign-operate |
| `*ddd*` | cspc.scm:800 | `desugar-expr` | DEBUG | Last desugared expression |
| `xxx` | cspc.scm:507 | `loaddata!` | DEBUG | Scratch |
| `vs` | cspc.scm:853 | (scratch) | DEBUG | Scratch |
| `*stop*` | cspc.scm:988 | (scratch) | DEBUG | Scratch breakpoint flag |
| `*x2*` | cspc.scm:1083 | (scratch) | DEBUG | Scratch |
| `*x3*` | cspc.scm:1084 | (scratch) | DEBUG | Scratch |
| `*retrieve-defn-failed-sym*` | cspc.scm:1183 | `retrieve-defn` | DEBUG | Last failed symbol lookup |
| `*retrieve-defn-failed-syms*` | cspc.scm:1184 | `retrieve-defn` | DEBUG | Symbol table at last failed lookup |
| `rdips` | cspc.scm:596 | `remove-duplicate-inits` | DEBUG | Last statement in dedup |
| `rdi-vars` | cspc.scm:597 | `remove-duplicate-inits` | DEBUG | Var set in dedup |
| `rdi-inits` | cspc.scm:598 | `remove-duplicate-inits` | DEBUG | Init set in dedup |
| `*ar-ass*` | vars.scm:422 | (scratch) | DEBUG | Scratch |
| `*last-anal*` | analyze.scm:8 | `analyze-program` | DEBUG | Last analyzed program |

## setup.scm misc globals

| Variable | File | Set by | Classification | Reason |
|----------|------|--------|----------------|--------|
| `funcs` | setup.scm:42 | (legacy) | DEBUG | Legacy scratch |
| `structs` | setup.scm:43 | (legacy) | DEBUG | Legacy scratch |
| `refparents` | setup.scm:44 | (legacy) | DEBUG | Legacy scratch |
| `declparents` | setup.scm:46 | (legacy) | DEBUG | Legacy scratch |
| `inits` | setup.scm:48 | (legacy) | DEBUG | Legacy scratch |
| `text` | setup.scm:49 | (legacy) | DEBUG | Legacy scratch |
| `lisp0` | setup.scm:90 | (legacy) | DEBUG | Legacy scratch |
| `lisp1` | setup.scm:91 | (legacy) | DEBUG | Legacy scratch |
| `debug` | setup.scm:34 | (manual) | PERSISTENT | Global debug flag |
| `*ai*` | setup.scm:163 | `do-m3!` (codegen) | PER-UNIT | All interfaces from code generation |

## Back-end state (setup.scm, codegen-m3.scm)

Set during `do-m3!` (code generation, post-compile!), included because
they also need reset between units.

| Variable | File | Set by | Classification | Reason |
|----------|------|--------|----------------|--------|
| `*proc-context*` | setup.scm:151 | `do-m3!` | PER-UNIT | Process context object for code generation |
| `*the-decls*` | codegen-m3.scm:3915 | `do-m3!` | PER-UNIT | Merged declarations for codegen |
| `*the-var-intfs*` | codegen-m3.scm:3916 | `do-m3!` | PER-UNIT | M3 variable interface declarations |

## Immutable constants (NOT requiring reset)

These are defined once and never mutated.  Listed for completeness but
they are **not** mutable globals.

| Variable | File | Classification | Reason |
|----------|------|----------------|--------|
| `*default-int-type*` | cspc.scm:933 | PERSISTENT (immutable) | Type constant |
| `*const-int-type*` | cspc.scm:934 | PERSISTENT (immutable) | Type constant |
| `*single-bit-type*` | cspc.scm:936 | PERSISTENT (immutable) | Type constant |
| `*default-boolean-type*` | type.scm:10 | PERSISTENT (immutable) | Type constant |
| `*const-boolean-type*` | type.scm:11 | PERSISTENT (immutable) | Type constant |
| `*default-string-type*` | type.scm:15 | PERSISTENT (immutable) | Type constant |
| `*const-string-type*` | type.scm:16 | PERSISTENT (immutable) | Type constant |
| `*big0*`, `*big1*`, `*big2*`, `*bigm1*` | bigint.scm:25–28 | PERSISTENT (immutable) | Numeric constants |
| `*boolean-binops*` | fold-constants.scm:180 | PERSISTENT (immutable) | Operator table |
| `*boolean-unops*` | fold-constants.scm:198 | PERSISTENT (immutable) | Operator table |
| `*fold-stmts*` | fold-constants.scm:331 | PERSISTENT (immutable) | Statement type list |
| `*scan-stmts*` | blocking.scm:378 | PERSISTENT (immutable) | Statement type list |
| `*boolean-ops*` | expr.scm:8 | PERSISTENT (immutable) | Operator classification |
| `*integer-ops*` | expr.scm:13 | PERSISTENT (immutable) | Operator classification |
| `*string-ops*` | expr.scm:19 | PERSISTENT (immutable) | Operator classification |
| `*polymorphic-ops*` | expr.scm:25 | PERSISTENT (immutable) | Operator classification |
| `*special-return-funcs*` | type.scm:52 | PERSISTENT (immutable) | Special function return type map |
| `*the-passes-2*` through `*the-passes-5*` | passes.scm | PERSISTENT (immutable) | Pass descriptor lists |
| `*m3utils*` | setup.scm:24 | PERSISTENT (immutable) | Path constant from env |
| `*pkg-path*` | setup.scm:25 | PERSISTENT (immutable) | Path constant |
| `*reload-name*` | cspc.scm:348 | PERSISTENT (immutable) | File name constant |
| `*max-range-iters*` | interval.scm:351 | PERSISTENT (immutable) | Iteration limit constant |
| `*maximum-size*` | integer-types.scm:8 | PERSISTENT (immutable) | Type size limit |
| `*default-slack*` | codegen-m3.scm:60 | PERSISTENT (immutable) | Channel slack default |
| `*target-word-size*` | codegen-m3.scm:67 | PERSISTENT (immutable) | Target word size |
| `fixpoint-simplify-stmt` | passes.scm:196 | PERSISTENT (immutable) | Derived function |

---

## Summary: Required reset list for multi-unit compilation

To compile multiple procedures in one session, the following must be
reset (or re-bound) before each `loaddata!` + `compile!` cycle:

### Critical (will cause wrong results if stale)

```
*cell*  *data*  *cellinfo*  *the-proc-type-name*  *the-prog-name*
*the-text*  *the-inits*  *the-initvars*  *struct-text*
text1  text2  text3  text4  text5  text5.1  text5.2
text6  text7  text8  text9
*the-globals*  *the-struct-decls*
*the-ass-tbl*  *the-use-tbl*  *the-dcl-tbl*  *the-arr-tbl*
*the-prt-tbl*  *the-rng-tbl*  *the-loop-indices*
*proposed-types*  *the-global-ranges*
*analyze-result*  *unused-globals*  *undeclared*
*the-pass-results*
*stage*
*cbr-aliases*
```

### Important (will cause counter bloat or stale debug state)

```
uniquify-tg  handle-eval-tg  (recreate via make-name-generator)
*a*  *syms*  *eval-s*  *eval-syms*  sss
*proc-context*  *the-decls*  *the-var-intfs*  *ai*
```

### Should NOT be reset (shared across units)

```
*language-mode*
*the-func-tbl*  *the-struct-tbl*
*the-funcs*  *the-structs*
debug
(all immutable constants)
```

### `clear-texts!` (passes.scm:51–62)

The existing `clear-texts!` function resets `text1` through `text9` but
does **not** reset analysis tables, globals tables, name generators,
or the other PER-UNIT variables.  It is **insufficient** for multi-unit
compilation.
