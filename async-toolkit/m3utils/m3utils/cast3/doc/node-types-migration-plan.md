# Node Types Migration Plan (#136)

Date: May 17, 2026

## Goal

Every AST node type gets a dedicated file with constructors,
predicates, accessors, and documentation. All producers and
consumers migrate to use them. Zero bare car/cdr on tagged nodes.

## Template

See `elaborate/src/node-var-decl.scm` for the canonical pattern.

Each file contains:
- Header comment: node name, layout, field types, invariants
- Predicate: `(TYPE? x)`
- Constructor: `(make-TYPE field ...)`
- Accessors: `(TYPE-field node)`

Naming:
- File: `node-TYPE.scm`
- Constructor: `make-TYPE`
- Predicate: `TYPE?`
- Accessor: `TYPE-field`

## Phases

### Phase 1 — Foundations (most-accessed nodes)

| # | Node Type | File | Status |
|---|-----------|------|--------|
| 1 | var-decl, var-decl-init | node-var-decl.scm | DONE (template) |
| 2 | id, ident | node-id.scm | |
| 3 | formal, formals | node-formal.scm | |
| 4 | assign | node-assign.scm | |
| 5 | type-def, const-def | node-def.scm | |

### Phase 2 — Statements

| # | Node Type | File | Status |
|---|-----------|------|--------|
| 6 | send, recv | node-channel-op.scm | |
| 7 | sel, loop | node-control.scm | |
| 8 | seq, par | node-composition.scm | |
| 9 | block | node-block.scm | |
| 10 | call, apply, call-qualified | node-call.scm | |
| 11 | chp-proc-def, chp-task-def, func-def | node-proc-def.scm | |

### Phase 3 — Types

| # | Node Type | File | Status |
|---|-----------|------|--------|
| 12 | nat-type, bits-type, int-type, bool-type | node-scalar-type.scm | |
| 13 | record-type, enum-type, set-type | node-compound-type.scm | |
| 14 | represents-type, qualified-type | node-derived-type.scm | |
| 15 | port-def, chan-decl | node-port.scm | |

### Phase 4 — Structural

| # | Node Type | File | Status |
|---|-----------|------|--------|
| 16 | interface, module | node-unit.scm | |
| 17 | generic-interface, generic-module | node-generic.scm | |
| 18 | instance, reveal | node-instance.scm | |

## Execution per Node Type

Each node type migration is 3 agent tasks:

### Task A: Create the node file

- Read sexp-schema.md for the node's layout
- Read existing code to confirm actual usage matches schema
- Write `node-TYPE.scm` (constructor + predicate + accessors)
- Add `(load "node-TYPE.scm")` to setup.scm and/or the
  elaborator load path (before files that use it)
- Verify: minimips passes

### Task B: Migrate producers

- Grep for all construction sites: `` `(TYPE `` and `(list 'TYPE`
- Replace each with `(make-TYPE ...)`
- Verify: minimips + verify-types

### Task C: Migrate consumers

- Grep for all access patterns on TYPE nodes:
  `(cadr x)` after `(eq? (car x) 'TYPE)` etc.
- Replace each with the named accessor
- Remove any old accessors from cast3-accessors.scm
  (they're now in the node file)
- Verify: minimips + verify-types

## Acceptance Criteria (per type)

1. `grep -r "(cadr\|caddr\|cadddr" | grep TYPE` returns zero hits
2. `grep -r "\`(TYPE \|(list 'TYPE" | grep -v make-TYPE` returns zero
3. verify-minimips PASS
4. verify-types no regression
5. Node file has complete documentation

## Acceptance Criteria (overall)

1. Zero bare car/cdr on any tagged AST node
2. Every node type has exactly one source of truth (its node file)
3. cast3-accessors.scm is deleted (superseded by node files)
4. All existing tests pass

## Scheduling

- 18 node types × 3 tasks = 54 agent tasks
- 4 agents × ~4 tasks/day = ~4 days for the full migration
- Phase 1 (foundations) first — unblocks all other phases
- Within a phase, node types are independent (parallelize)
- Between phases, some dependency (Phase 2 uses Phase 1 accessors)

## Risks

- **Node format varies**: parser emits one format, elaborator
  rewrites to another. The constructor must handle the
  CANONICAL (post-elaboration) format. Parser output may need
  a separate constructor or normalization pass.
- **Dual formats**: some nodes have legacy variants (e.g.,
  `var1` vs `var-decl`). These must be unified or both handled.
- **Performance**: constructors add one function call per node
  creation. Negligible for this codebase.
- **Circular dependencies**: node files must be loaded before
  any file that uses them. Load order must be documented.
