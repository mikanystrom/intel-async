# Delta Application Status Review — April 19, 2026

Checked all 9 `manual-delta-*.md` files and 2 `todo-*.md` files
against the current manual (`cast3-manual.tex`, 3689 lines).

## Delta Files

### 1. manual-delta-cast-runtime.md — APPLIED

The delta requests replacing the flat Cast* table with a full
hierarchy diagram, design principles, per-interface descriptions,
and compiler/interpreter relationship notes.

**Manual status:** Chapter 20 (M3 Interoperability, lines 3442-3656)
contains:
- Full type hierarchy listing (lines 3507-3524) — matches delta ✓
- Design principles (lines 3528-3542) — matches delta ✓
- Per-interface table (lines 3580-3615) — matches delta ✓
- Compiler/interpreter relationship (lines 3544-3550) — matches ✓
- `CastNat <: CastInt` note (line 3526) — matches delta ✓

The delta requests removing `CastGhost`, `CastType` references,
and Mpz.T mentions.  The manual uses `CastObject` as root (✓) and
the hierarchy includes `CastSeq`, `CastMap`, `CastOption` as
separate ghost types (✓).

**Verdict: APPLIED.**

### 2. manual-delta-chapter-reorg.md — APPLIED

The delta proposes restructuring into four sublanguages:
1. Statements (shared) — not "CHP-only"
2. Channel Operations (CHP-only)
3. Subcells (structural wiring)
4. Surrounding CAST (module system)

**Manual status:**
- Chapter 12 is titled "Statements" (not "CHP Statements") — ✓
- Lines 1941-1948: "The statement sublanguage is shared between
  CAST (elaboration) and CHP (execution)" — ✓
- Chapter 14: "Channel Operations" — separate chapter ✓
- Chapter 15: "Subcells: Structural Wiring" — separate chapter ✓
- Lines 1950-1951: channel ops are "the only constructs exclusive
  to CHP" — matches delta ✓

**Verdict: APPLIED.**

### 3. manual-delta-external-process.md — APPLIED

The delta requests adding external processes to the M3 interop
chapter: syntax, scheduling model, M3/Scheme implementations.

**Manual status:**
- Section "External Processes" (lines 3618-3656) — present ✓
- Syntax example with `reveal T = external process = scheme "..."` — ✓
- Scheduling description (lines 3643-3647) — ✓
- Wiring note: "same syntax as for CHP processes" (line 3643) — ✓
- Use cases listed (lines 3649-3651) — ✓
- Language tag and ABI notes (lines 3653-3655) — ✓

**Verdict: APPLIED.**

### 4. manual-delta-interfaces-modules.md — PARTIAL

The delta has 10 items.  Status of each:

| # | Item | Status |
|---|------|--------|
| 1 | Parameter kinds: only nat + interface | **NOT APPLIED** — manual still has nat, int, bool, interface (6 kinds including bounded) |
| 2 | Remove currying | **APPLIED** — no currying in manual; "Every instantiation must be complete" (line 1417) |
| 3 | Module parameter inheritance | **PARTIALLY APPLIED** — manual says "Modules have no parameter list" (line 1194) but grammar accepts `module M(W)` |
| 4 | exports with parameter bindings | **PARTIALLY APPLIED** — manual shows `exports IntfName(W)` (line 1186) but grammar doesn't accept parameterized exports |
| 5 | exports vs reveal relationship | **APPLIED** — §7.4.1 (lines 1332-1342) explains the distinction clearly |
| 6 | MipsCore interface requirement | **NOT APPLIED** — empty interface pattern not documented |
| 7 | Instantiation completeness | **APPLIED** — "Every instantiation must be complete" (line 1417) |
| 8 | Opaque type instantiation | **NOT APPLIED** — instantiation rules for opaque types not specified |
| 9 | Separate reveal from type def | **APPLIED** — separate `reveal` and process body in examples |
| 10 | File naming | **APPLIED** — "import X looks for X.cast3" (line 1554) |

**Verdict: PARTIAL (6/10 applied, 2 partial, 2 not applied).**

The most significant non-applied item is #1 (parameter kinds).  The
delta says to reduce to only `nat` and `interface`, but the manual
AND the parser both support `int`, `bool`, and bounded params.
**This delta item may be STALE** — the decision to keep int/bool
params appears to have been reversed.

### 5. manual-delta-m3-interop.md — APPLIED

The delta requests an M3 interop appendix with: binding syntax,
language targets, type interfaces, examples.

**Manual status:** Chapter 20 (lines 3442-3656) covers:
- External procedure binding syntax (lines 3463-3474) — ✓
- Language targets table (lines 3486-3496) — ✓
- Cast* type hierarchy (lines 3502-3524) — ✓
- Elaboration/execution time (lines 3552-3558) — ✓
- Restrictions (lines 3560-3573) — ✓
- External processes (lines 3618-3656) — ✓

**Verdict: APPLIED.**

### 6. manual-delta-procedures-blocks.md — APPLIED

The delta has 6 items about procedures and blocks:

| # | Item | Status |
|---|------|--------|
| 1 | Procedure purity depends on context | **APPLIED** — §9.1.4 (lines 1654-1668) |
| 2 | Declaration sites | **APPLIED** — §9.1.1 (lines 1586-1593) |
| 3 | Block structure | **APPLIED** — §11.14 (lines 2729-2787) |
| 4 | Closure semantics | **APPLIED** — §9.1.6 (lines 1696-1723) |
| 5 | Mutual recursion | **APPLIED** — §9.1.5 (lines 1675-1694) |
| 6 | Procedures in CHP context | **APPLIED** — covered in §9.1.1 and §9.1.4 |

**Verdict: APPLIED.**

### 7. manual-delta-shared-variables.md — APPLIED

The delta requests replacing straps with shared variables.

**Manual status:**
- `shared` as type constructor: §11.2 (lines 1808-1898) — ✓
- Direction markers table (lines 1830-1840) — ✓
- `+-` direction legal only on shared (line 1842) — ✓
- Elaboration-time checks (lines 1863-1874) — ✓
- No protocol (lines 1846-1861) — ✓
- No stability guarantee (lines 1876-1882) — ✓
- Array form (lines 1884-1891) — ✓
- Synthesis note (lines 1893-1897) — ✓
- Reserved words: `shared` in list (line 3104), `strap` NOT in
  list — ✓

**Verdict: APPLIED.**

### 8. manual-delta-strings.md — APPLIED

The delta has 8 items about string type and operations:

| # | Item | Status |
|---|------|--------|
| 1 | String type in Types chapter | **APPLIED** — §4.1.6 (lines 625-650) |
| 2 | Full escape sequences | **APPLIED** — §3.5.3 (lines 478-487) |
| 3 | String concatenation with + | **APPLIED** — §11.7 (lines 2507-2519) |
| 4 | Integer-to-string assignment | **APPLIED** — §4.4 (lines 736-737) |
| 5 | `string(x, base)` built-in | **APPLIED** — §4.1.6 (lines 647-649) |
| 6 | Print per-type semantics | **APPLIED** — §10.7 (lines 2236-2252) |
| 7 | Assert two-arg form | **APPLIED** — §10.6 (lines 2218-2229) |
| 8 | Comparison on strings | Not mentioned — but this was marked as a "check FCSP" item |

**Verdict: APPLIED.**

### 9. manual-delta-subtype.md — APPLIED

The delta has 3 items:

| # | Item | Status |
|---|------|--------|
| 1 | Process subtype: exact match | **APPLIED** — §5.3 (lines 1050-1053) "No extra ports" |
| 2 | bits/nat mutual subtypes | **APPLIED** — §5.2 (lines 1032-1044), §4.1.3 (lines 598-601) |
| 3 | Summary table | **APPLIED** — §5.4 (lines 1060-1072), bidirectional bits/nat |

**Verdict: APPLIED.**

## TODO Files

### todo-doc-agent.md — PARTIALLY STALE

8 items.  Checking each:

| # | Item | In Manual? |
|---|------|-----------|
| 1 | Array partial indexing | YES (line 907-908) |
| 2 | Arrays indexed by enum | YES (lines 910-918) |
| 3 | Pack array packing order | YES (lines 2710-2712) |
| 4 | `time` function | YES (line 2725) |
| 5 | Self-export M3 difference | YES (lines 1314-1318) |
| 6 | Cast* M3 interfaces | YES (lines 3575-3615) |
| 7 | BNF: `none`, `some` | YES (lines 3406-3407) |
| 8 | BNF: set literal | YES (line 3409) |

**All 8 items are now in the manual.  This file is STALE —
all items have been applied.**

### todo-manual-parser.md — PARTIALLY STALE

149 lines, ~100 items.  Many have been addressed:

**Parser removals — PARTIALLY APPLIED:**
- `eq_assign` (= as assignment): Still in grammar (line 93: `func_body: assign T_IDENT '=' expr`), but only inside function bodies, not CHP. CHP uses `:=`. Partially resolved.
- `choose()`: Not in grammar ✓
- `mod_extends`: Still in grammar (line 27) ✗
- `abstraction_*`: Not in grammar ✓
- `mod_inst`: Still in grammar (lines 25-26) ✗
- `implicit_generic_mod`: Still in grammar (lines 21-24) ✗
- `formal_none`: Removed — direction required ✓
- `dir_after_colon`: Removed ✓
- `process_methods`/`subtype_process`: Removed ✓
- `reveal_proc_method`/`reveal_task_method`: Removed ✓
- `procedure` param kind: Not in grammar ✓ (but int/bool ARE in grammar, contradicting delta-interfaces-modules item 1)
- `strap`: Replaced by `shared` ✓
- `++/--` in expressions: Only in statement suffix now ✓
- `module_no_begin`: Still in grammar (line 18) ✗

**Parser additions — MOSTLY APPLIED:**
- Two-arg `assert`: In grammar (line 306) ✓
- `string(expr, expr)`: In grammar (line 471) ✓
- `div`/`mod` keywords: In grammar (lines 415-416) ✓
- Relational non-assoc: In grammar (lines 391-398) ✓
- Record field initializers: In grammar (line 268) ✓
- Empty records/enums: In grammar (lines 219, 222) ✓
- Multi-name from-import: In grammar (lines 104-110) ✓
- `shared` type constructor: In grammar (line 233) ✓
- `string` type: In grammar (line 223) ✓
- Bounded params: In grammar (lines 196-197) ✓
- Port map on partial reveal: **NOT in grammar** ✗

**Manual documentation items — MOSTLY APPLIED:**
The vast majority (compound assignments, nondeterministic value,
simulation functions, module begin..end, record writability,
arrays, shifts, exponentiation, etc.) have been documented.
A few items remain:
- Module initialization topo order: documented conceptually but not enforced
- `<; i:N:body>` form: not in grammar
- Module begin..end execution: documented but not implemented

**Verdict: PARTIALLY STALE — many items done, some parser
items still open (extends, mod_inst, generic modules, module_no_begin,
port map on reveal).**

## Summary

| File | Status |
|------|--------|
| manual-delta-cast-runtime.md | **APPLIED** |
| manual-delta-chapter-reorg.md | **APPLIED** |
| manual-delta-external-process.md | **APPLIED** |
| manual-delta-interfaces-modules.md | **PARTIAL** (6/10 applied) |
| manual-delta-m3-interop.md | **APPLIED** |
| manual-delta-procedures-blocks.md | **APPLIED** |
| manual-delta-shared-variables.md | **APPLIED** |
| manual-delta-strings.md | **APPLIED** |
| manual-delta-subtype.md | **APPLIED** |
| todo-doc-agent.md | **STALE** (all 8 items done) |
| todo-manual-parser.md | **PARTIALLY STALE** |

### Key open items from delta-interfaces-modules

1. **Parameter kinds**: Delta says reduce to nat + interface only.
   Manual and grammar still have int, bool, and bounded params.
   Either the delta is stale (decision reversed) or the manual
   and grammar need updating.

2. **Parameterized exports**: Manual shows `exports I(W)` but
   grammar doesn't accept parenthesized exports.  Either fix the
   manual examples or add to the grammar.

3. **Empty interface pattern**: Not documented.  MipsCore pattern
   (empty interface as instantiation target) is useful but not
   in the manual.

### Key open parser items from todo-manual-parser

- `module extends` still in grammar (manual says removed)
- `module_inst` still in grammar (manual says no module params)
- Generic modules still in grammar (manual says no)
- `module_no_begin` still in grammar (manual says begin required)
- Port map on partial reveal NOT in grammar (manual documents it)
