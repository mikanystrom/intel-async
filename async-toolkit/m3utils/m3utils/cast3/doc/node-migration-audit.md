# Comprehensive Node Type Migration Audit (Issue #136)

Audit of structured node type migration status across the elaborator
and cast3c compiler.  Covers existing node files, accessor adoption,
missing node types, bare car/cdr hotspots, and migration priorities.

## Part 1: Inventory of Existing Node Files

42 `node-*.scm` files exist in `cast3/elaborate/src/`.  All define
constructors (`make-*`), predicates (`*?`), and accessors.  None are
loaded via explicit `(load ...)` calls — they are compiled into the
mscheme binary via SchemeStubs or loaded as part of the build system.

A parallel accessor layer exists in `cast3-accessors.scm` (354 lines)
providing `get-*` style accessors for many of the same types plus
additional ones (binary ops, `cond-expr`, `probe`, `array-slice`, etc.).

### Node File Table

| File | Constructors | Predicates | Accessors | Lines |
|------|-------------|------------|-----------|-------|
| node-apply.scm | make-apply | apply?, apply-valid? | apply-callee, apply-args | 64 |
| node-array-access.scm | make-array-access | array-access?, array-access-valid? | chp-array-access-base, array-access-index | 68 |
| node-array-type.scm | make-array-t, make-open-array-type | array-t?, open-array-t?, array-type-valid?, open-array-type-valid? | array-type-lo, array-type-hi, array-type-elem, open-array-type-elem | 106 |
| node-assert.scm | make-assert | assert?, assert-valid? | assert-expr | 53 |
| node-assign.scm | make-assign, make-ghost-assign | assign?, ghost-assign?, assign-valid?, ghost-assign-valid? | assign-lhs, assign-rhs, ghost-assign-lhs, ghost-assign-rhs | 95 |
| node-block.scm | make-block | block?, block-valid? | block-decls, block-body | 61 |
| node-call-qualified.scm | make-call-qualified | call-qualified?, call-qualified-valid? | call-qualified-module, call-qualified-proc, call-qualified-args | 66 |
| node-chan-decl.scm | make-chan-decl, make-chan-decl-slack | chan-decl?, chan-decl-valid?, chan-decl-has-slack? | chan-decl-name, chan-decl-type, chan-decl-rest, chan-decl-slack | 97 |
| node-channel-type.scm | make-channel-type, make-channel-type-untyped | channel-type?, channel-type-untyped?, channel-type-typed?, channel-type-valid? | channel-type-data-type | 67 |
| node-chp-proc-def.scm | make-chp-proc-def, make-chp-task-def | chp-proc-def?, chp-task-def?, chp-proc-def-valid?, chp-task-def-valid? | chp-proc-def-name/formals/ret-type/body, chp-task-def-name/formals/ret-type/body | 121 |
| node-const-def.scm | make-const-def | const-def?, const-def-valid? | const-def-name, const-def-expr | 71 |
| node-encoding-explicit.scm | make-encoding-explicit | encoding-explicit?, encoding-explicit-valid?, encoding-explicit-pair-valid? | encoding-explicit-pairs, encoding-explicit-pair-name/value | 80 |
| node-enum-type.scm | make-enum-type | enum-type?, enum-type-valid? | enum-type-vals | 64 |
| node-formal.scm | make-formal, make-formal-with-default | formal?, formal-valid?, formal-has-default? | formal-name, formal-direction, formal-type, formal-default | 101 |
| node-func-def.scm | make-func-def, make-func-external | func-def?, func-external?, func-def-valid?, func-external-valid?, proc-like? | func-def-name/formals/ret-type/body, func-external-name/formals/ret-type | 128 |
| node-generic-interface.scm | make-generic-interface | generic-interface?, generic-interface-valid? | generic-interface-name, generic-interface-params-clause, generic-interface-body | 74 |
| node-generic-module.scm | make-generic-module | generic-module?, generic-module-valid? | generic-module-name/params/exports/body | 77 |
| node-ghost-assign.scm | make-ghost-assign | ghost-assign?, ghost-assign-valid? | ghost-assign-lhs, ghost-assign-rhs | 61 |
| node-id.scm | make-id | id?, id-valid? | id-name | 54 |
| node-instance.scm | make-instance | instance?, instance-valid?, instance-has-strap-bindings?, instance-has-source-intf? | instance-name/proc-type/actuals-clause/actuals/bindings-clause/bindings/strap-bindings/source-intf | 155 |
| node-instantiated-type.scm | make-instantiated-type | instantiated-type?, instantiated-type-valid? | instantiated-type-base, instantiated-type-actuals-clause | 62 |
| node-integer.scm | make-integer | integer-type?, integer-type-valid? | integer-type-const?/signed?/width/interval | 74 |
| node-interface.scm | make-interface | interface?, interface-valid? | interface-name, interface-body | 64 |
| node-loop.scm | make-loop | chp-loop?, loop-valid? | loop-body-stmts | 61 |
| node-member-access.scm | make-member-access | member-access?, member-access-valid? | member-access-base, member-access-field | 60 |
| node-module.scm | make-module, make-generic-module | module?, generic-module?, module-valid?, generic-module-valid? | module-name/exports/items, generic-module-name/formals/exports/items | 115 |
| node-named-type.scm | make-named-type | named-type?, named-type-valid? | named-type-name | 55 |
| node-port-def.scm | make-port-def | port-def?, port-def-valid? | port-def-name, port-def-direction, port-def-type-expr | 71 |
| node-print.scm | make-print | print?, print-valid? | print-expr | 54 |
| node-process-type.scm | make-process-type, make-port, make-strap-port, make-port-array | process-type?, port?, strap-port?, port-array?, valid-port-dir? | process-type-children/ports/strap-ports/port-arrays, port-name/dir/type, port-array-name/range/dir/type | 190 |
| node-qualified-type.scm | make-qualified-type | qualified-type?, qualified-type-valid? | qualified-type-intf, qualified-type-name | 64 |
| node-record-type.scm | make-record-type, make-field | record-type?, field?, field-valid?, record-type-valid? | record-type-fields, field-name, field-type | 88 |
| node-recv.scm | make-recv, make-recv-discard | recv?, recv-discard?, recv-valid?, recv-discard-valid? | recv-port, recv-var, recv-discard-port | 90 |
| node-represents-type.scm | make-represents-type | represents-type?, represents-type-valid? | represents-type-abs, represents-type-encoding | 63 |
| node-reveal.scm | make-reveal, make-reveal-partial, make-reveal-method | reveal?, reveal-partial?, reveal-method? | reveal-name/body, reveal-partial-name/super-type/port-map, reveal-method-name/body | 145 |
| node-sel.scm | make-sel/nondet-if/ndet-sel/det-sel/if/simple-if | sel?/nondet-if?/ndet-sel?/det-sel?/if?/simple-if?/nondeterministic-sel?/deterministic-sel?/any-sel? | sel-guards, guard-expr, guard-body | 146 |
| node-send.scm | make-send | send?, send-valid? | send-port, send-val | 63 |
| node-set-type.scm | make-set-type | set-type?, set-type-valid? | set-type-base-type | 54 |
| node-skip.scm | make-skip | skip? | _(none — skip is a bare symbol)_ | 12 |
| node-type-def.scm | make-type-def | type-def?, type-def-valid? | type-def-name, type-def-type | 67 |
| node-unpack.scm | make-unpack | unpack?, unpack-valid? | unpack-expr, unpack-type | 65 |
| node-var-decl.scm | make-var-decl, make-var-decl-init | var-decl?, var-decl-init?, var-decl-valid?, var-decl-init-valid? | var-decl-name/type, var-decl-init-name/type/expr | 101 |

### Notable issues

- **Duplicate definitions**: `ghost-assign?/lhs/rhs` defined in both
  `node-ghost-assign.scm` and `node-assign.scm`.  `generic-module?` and
  `make-generic-module` defined in both `node-module.scm` and
  `node-generic-module.scm` (with different signatures).
- **Naming collisions avoided**: `node-array-type.scm` uses `array-t?`
  (not `array-type?`) to avoid collision with `types.scm`.
  `node-loop.scm` uses `chp-loop?` (not `loop?`).

## Part 2: Accessor Usage vs Bare car/cdr

For each node type with accessors, how widely are they actually used?

| Node type | Accessor uses | Bare car/cdr uses | Accessor % | Status |
|-----------|--------------|-------------------|------------|--------|
| id | 241 | 156 | 61% | Partially migrated |
| var-decl | 166 | 27 | 86% | Well migrated |
| loop | 119 | 65 | 65% | Partially migrated |
| instance | 88 | 12 | 88% | Well migrated |
| recv | 86 | 42 | 67% | Partially migrated |
| assign | 84 | 24 | 78% | Mostly migrated |
| reveal | 78 | 12 | 87% | Well migrated |
| func-def | 74 | 12 | 86% | Well migrated |
| const-def | 69 | 18 | 79% | Mostly migrated |
| sel | 65 | 49 | 57% | Partially migrated |
| block | 65 | 75 | 46% | Poorly migrated |
| send | 64 | 28 | 70% | Partially migrated |
| member-access | 59 | 12 | 83% | Well migrated |
| formal | 57 | 74 | 44% | Poorly migrated |
| chan-decl | 35 | 3 | 92% | Well migrated |
| record-type | 35 | 8 | 81% | Well migrated |
| enum-type | 32 | 6 | 84% | Well migrated |
| set-type | 13 | 7 | 65% | Partially migrated |
| assert | 11 | 5 | 69% | Partially migrated |
| array-type | 10 | 20 | 33% | Poorly migrated |
| print | 7 | 4 | 64% | Partially migrated |

## Part 3: Node Types WITHOUT Files

### Schema tags with NO dedicated node-*.scm file

These 80+ schema tags are handled inline via bare car/cdr or via
generic accessors in `cast3-accessors.scm`:

**Frequently accessed (high priority for node files):**
- `qualified` — 4 accessors in cast3-accessors.scm, used in elab-resolve, elab-typecheck
- `range` — 4 accessors in cast3-accessors.scm
- `array-slice` — 3 accessors in cast3-accessors.scm
- `bit-range` — 3 accessors in cast3-accessors.scm (schema name; code uses `bits`)
- `probe` — 1 accessor in cast3-accessors.scm
- `elab-loop` — 3 accessors in cast3-accessors.scm
- `ghost-var-decl` / `ghost-var-decl-init` — handled inline in 3+ files
- `var-decl-init` — accessors in cast3-accessors.scm

**Moderately accessed:**
- `type-opaque` — predicate in cast3-accessors.scm
- `encoding-named` — handled inline in types.scm, elab-typecheck.scm
- `import` / `import-as` / `from-import` / `from-import-as` — inline in elab-resolve
- `param-interface` / `param-nat` etc. — inline in generics.scm
- `interface-inst` / `module-inst` — inline in elaborate.scm
- `repl-det-guard` / `repl-nondet-guard` — inline in elab-resolve, interp.scm
- `det-sel` — handled alongside `sel` in node-sel.scm

**Rarely accessed or trivial structure:**
- Binary/unary operators (`add`, `sub`, `mul`, etc.) — uniform (tag lhs rhs) or (tag arg); generic accessors `get-binop-lhs/rhs`, `get-unop-arg` suffice
- Literals (`int-lit`, `hex-lit`, `bool-lit`, `string-lit`) — trivial (tag value)
- `seq`, `par` — body is just `(cdr node)`; no named fields needed
- `skip` — already has node-skip.scm (bare symbol)
- `cast3-file` — top-level wrapper, consumed once
- Type sugar (`nat-type`, `bits-type`, etc.) — resolved to `integer` by elaborator

### Elaborator-internal types WITH node files (not in schema)

| File | Tag | Description |
|------|-----|-------------|
| node-id.scm | `id` | Elaborator's symbol form of schema's `ident` |
| node-integer.scm | `integer` | Unified type after resolving nat/int/bits/sbits |
| node-member-access.scm | `member-access` | Elaborator's form of schema's `field-access` |
| node-instantiated-type.scm | `instantiated-type` | Generic type application |
| node-port-def.scm | `port` | Per-port declaration (nested in process-type) |

## Part 4: Bare car/cdr Hotspots

**Total bare car/cdr calls: 4,221** across elaborator and cast3c.

### Top 20 files by bare car/cdr count

| Rank | Count | File | Notes |
|------|-------|------|-------|
| 1 | 893 | elaborate/src/interp.scm | Interpreter eval-expr/eval-stmt dispatch |
| 2 | 370 | elaborate/src/elab-typecheck.scm | Type checking dispatch on node tags |
| 3 | 328 | elaborate/src/extract-lean.scm | Lean extraction codegen |
| 4 | 300 | cast3c/src/cast3c-lower.scm | CHP-3 lowering pass |
| 5 | 255 | elaborate/src/synth-rtl.scm | RTL synthesis codegen |
| 6 | 193 | cast3c/src/cast3c-driver.scm | Compiler driver |
| 7 | 164 | elaborate/src/elab-resolve.scm | Name resolution pass |
| 8 | 151 | cast3c/src/cast3c-topology.scm | Topology/M3 codegen |
| 9 | 118 | elaborate/src/elaborate.scm | Main elaboration driver |
| 10 | 112 | elaborate/src/cast3-accessors.scm | Accessor definitions (expected) |
| 11 | 100 | elaborate/src/marked-graph.scm | Marked-graph synthesis |
| 12 | 98 | elaborate/src/cast3-to-csp.scm | CAST3 to CSP conversion |
| 13 | 95 | elaborate/src/interp-debug.scm | Interpreter debugger |
| 14 | 80 | elaborate/src/extract-sv-lean.scm | SV/Lean extraction |
| 15 | 73 | elaborate/src/cdb-emit.scm | Contract database emission |
| 16 | 55 | elaborate/src/types.scm | Type system helpers |
| 17 | 51 | elaborate/src/elab-util.scm | Elaboration utilities |
| 18 | 46 | cast3c/src/cast3c-symtab.scm | Compiler symbol table |
| 19 | 36 | elaborate/src/run-mips.scm | MIPS test runner |
| 20 | 35 | cast3c/src/cast3c-generics.scm | Generic instantiation |

The top 3 files account for 1,591 hits (37.7%).  Virtually all hits
are in live code, not comments (96-100% code in top 10 files).

## Part 5: Migration Priority

### High Priority (frequently accessed, poorly migrated)

| Node type | Why | Accessor % | Est. sites |
|-----------|-----|------------|------------|
| `formal` | 74 bare uses, 44% accessor adoption | 44% | ~74 |
| `block` | 75 bare uses, 46% accessor adoption | 46% | ~75 |
| `id` | 156 bare uses (largest absolute count) | 61% | ~156 |
| `sel` / guards | 49 bare uses, guard access scattered | 57% | ~49 |
| `loop` | 65 bare uses across interp/elab/cast3c | 65% | ~65 |
| `array-type` | 20 bare uses, only 33% accessor adoption | 33% | ~20 |

### Medium Priority (moderate bare usage or partially migrated)

| Node type | Why | Accessor % | Est. sites |
|-----------|-----|------------|------------|
| `recv` | 42 bare uses | 67% | ~42 |
| `send` | 28 bare uses | 70% | ~28 |
| `qualified` | No node file; accessors only in cast3-accessors.scm | N/A | ~30 |
| `ghost-var-decl` | No node file; inline access in 3+ files | N/A | ~15 |
| `elab-loop` | No node file; accessors in cast3-accessors.scm | N/A | ~20 |
| `range` | No node file; accessors in cast3-accessors.scm | N/A | ~15 |

### Low Priority (well migrated or rarely accessed)

| Node type | Why | Accessor % |
|-----------|-----|------------|
| var-decl | 86% accessor adoption | 86% |
| instance | 88% | 88% |
| reveal | 87% | 87% |
| func-def | 86% | 86% |
| chan-decl | 92% | 92% |
| record-type | 81% | 81% |
| member-access | 83% | 83% |
| enum-type | 84% | 84% |

### High-impact FILES for migration

These files would benefit most from systematic accessor adoption:

1. **interp.scm** (893 hits) — by far the largest hotspot. Migrating
   `id`, `formal`, `block`, `sel`, `loop`, `recv`, `send` access
   patterns here would eliminate hundreds of bare car/cdr calls.
2. **elab-typecheck.scm** (370 hits) — type dispatch logic with
   extensive bare access to `formal`, `qualified`, expression nodes.
3. **extract-lean.scm** (328 hits) — Lean codegen; most access is
   on expression/statement nodes.
4. **cast3c-lower.scm** (300 hits) — lowering pass; heavy use of
   bare access on `id`, `member-access`, expression nodes.
5. **synth-rtl.scm** (255 hits) — RTL synthesis codegen.

## Part 6: Estimate of Remaining Work

### New node files needed

~10-15 node files would cover the remaining frequently-accessed types:

| Type | Est. complexity | Priority |
|------|----------------|----------|
| `qualified` | 3 accessors (intf, member, module) | Medium |
| `ghost-var-decl` / `ghost-var-decl-init` | 3-5 accessors | Medium |
| `elab-loop` | 3 accessors (var, count, body) | Medium |
| `range` | 2-4 accessors (lo, hi, expr-lo, expr-hi) | Medium |
| `array-slice` | 3 accessors (base, lo, hi) | Low |
| `bit-range` | 3 accessors (expr, hi, lo) | Low |
| `probe` | 1 accessor (port) | Low |
| `encoding-named` | 1 accessor (name) | Low |
| `type-opaque` | 2 accessors (name, constraint) | Low |
| `import` family | 2-3 accessors each | Low |

Binary/unary operators and literals do NOT need node files — generic
`get-binop-lhs/rhs` and `get-unop-arg` from cast3-accessors.scm are
appropriate for their uniform structure.

### Existing files needing more accessors

Most existing node files are complete.  The main gaps:
- `node-loop.scm` — only has `loop-body-stmts`; could add guard accessors
  for do-loops.
- `node-sel.scm` — `guard-expr`/`guard-body` exist but aren't used
  consistently; many sites still do `(car guard)` / `(cdr guard)`.

### Total bare car/cdr sites to update

- **~4,200 total** bare car/cdr calls
- **~2,000 in codegen** (extract-lean, synth-rtl, cast3c-topology,
  cast3c-codegen, cdb-emit) — these could be migrated but are lower
  priority since codegen is output-only code
- **~2,200 in core pipeline** (interp, elab-typecheck, elab-resolve,
  elaborate, cast3c-lower, cast3c-driver) — higher priority
- **~112 in cast3-accessors.scm** — these ARE the accessor definitions,
  expected and not migratable

Realistic migration scope: ~2,000 sites in core pipeline code,
of which ~500-800 are in interp.scm alone.

### Suggested batching (one agent session each)

1. **Batch 1: `formal` + `block`** — Two poorly-migrated types with
   high bare usage.  ~150 sites across interp.scm, elab-typecheck.scm,
   elab-resolve.scm.

2. **Batch 2: `id` bare access in interp.scm** — Single-file focused
   migration.  ~100+ sites of `(cadr x)` that should be `(id-name x)`.

3. **Batch 3: `sel`/guard access** — Migrate guard access patterns
   across interp.scm, elab-typecheck.scm, extract-lean.scm.  ~50 sites.

4. **Batch 4: `loop` access** — Migrate loop body/guard access.
   ~65 sites across interp.scm, elab-resolve.scm, cast3c-lower.scm.

5. **Batch 5: `recv`/`send`** — Migrate remaining bare access.
   ~70 sites total.

6. **Batch 6: New node files** — Create `node-qualified.scm`,
   `node-ghost-var-decl.scm`, `node-elab-loop.scm`, `node-range.scm`.
   Adopt in elab-resolve.scm and elab-typecheck.scm.

7. **Batch 7: cast3c-lower.scm cleanup** — Migrate ~300 bare car/cdr
   calls in the lowering pass to use existing accessors.

8. **Batch 8: Codegen files** — extract-lean.scm, synth-rtl.scm,
   cast3c-topology.scm.  Lower priority but high volume.

### Cleanup items

- **Remove duplicate definitions**: Consolidate `ghost-assign` between
  `node-assign.scm` and `node-ghost-assign.scm`.  Consolidate
  `generic-module` between `node-module.scm` and `node-generic-module.scm`.
- **Standardize naming**: Some files use `get-*` (cast3-accessors.scm)
  while node files use `*-name`, `*-type` patterns.  Pick one convention
  and deprecate the other, or document when each is appropriate.
