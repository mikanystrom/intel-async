# Contradictions: interactions tests vs parser

Date: April 20, 2026.

## CRITICAL: Expressions limited to primary/postfix

Same parser bug as documented in ch11-process/CONTRADICTIONS.md.

The parser rejects full expressions after `:=`, `!`, in guards,
in assert(), in print(), and in function call arguments.

**Manual says**: all of these take `<expr>` (full expressions).

**Parser accepts**: only identifiers, literals, and `true`/`false`.

### Files blocked (26 of 41)

| File | Error token | Context |
|------|-------------|---------|
| Abort | `<` | guard `x < 256` |
| ArrayAccess | `*` | assign `i * 10` |
| AssertMsg | `<` | assert `x < 100` |
| AssertOneArg | `<` | assert `x < 200` |
| B2iTrue | `(` | send `R!b2i(true)` |
| BitRangeAssign | `=` | var init (fixed `=` → `:=`, but still blocked by `:=` expr) |
| BitwiseOps | `:=` | assign with operator expression |
| ClosureForward | `+` | assign `BIAS + OFFSET` |
| CondExprNested | `<` | cond expr `<? x < 10` |
| CondRecvExpr | `else` | cond recv `<? #L ->` |
| CountedLoop | `:=` | assign expr |
| DivModTable | `/` | send `R!(7 / 2)` |
| Exponentiation | `**` | send `R!(2 ** 3 ** 2)` |
| GhostContract | `>=` | assume `sent >= 0` |
| GuardScoping | `<` | guard `x < 128` |
| IncrDecr | `:=` | assign expr |
| MultiBlockProcess | `+` | send `R!(x + 1)` |
| PackUnpack | `(` | send `R!pack(h)` |
| PragmaGhostProc | `*` | assign `x * 2` |
| PrecChain | `**` | send complex expr |
| PrintOverloads | `>` | print expr |
| RepAbstract | `abstract` | send `R!abstract(c)` |
| SetGuard | `in` | guard `op in arith_ops` |
| ShortCircuit | `>` | send `x > 0 && ...` |
| SimpleIf | `:=` | var init expr |
| StringCat | `+` | print string concat |
| StringConv | `+` | print string + conv |
| TypeOps | `(` | send `R!ord(...)` |

### Files that pass (15 of 41)

BitRangeField, DeepNesting, EmptyEverything, GenericEnumRepr,
ParLoopReduce, ParReplication, PeekExpr, QualFieldChain,
RecvExpr, ReduceIdentity, ReduceNonEmpty, SemiCommaPrec,
TaskProbeNondet, plus IncrDecr and SimpleIf (after var init fix).

## Fixed: var init `=` → `:=`

CHP var declarations use `:=` for initialization (not `=`).
Fixed in: BitRangeAssign, BitwiseOps, CountedLoop, IncrDecr, SimpleIf.
