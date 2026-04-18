# Index Sweep — Concept Terms

**Date:** April 18, 2026
**Author:** Agent B
**Source:** `cast3/doc/cast3-manual.tex` (3174 lines)
**Total terms indexed:** 87

---

## Types

| Term | Primary definition | Other occurrences |
|------|-------------------|-------------------|
| nat (checked natural) | §Checked Naturals (L518) | §Key Decisions (L120), §Expression Semantics (L526), §Assignability (L649) |
| int (checked signed) | §Checked Integers (L540) | §Key Decisions (L131), §Assignability (L649) |
| bits (truncating unsigned) | §Truncating Unsigned (L554) | §Key Decisions (L120), §Subtype (L555), §Fixed-Width (L625) |
| sbits (truncating signed) | §Truncating Signed (L559) | §Key Decisions (L123), §FCSP Mapping (L282) |
| bool | §Boolean (L571) | §Operators (L566), §Assignability (L675), §b2i/i2b (L2345) |
| string | §String (L573) | §Fixed-Width (L580), §Concatenation (L585), §Assignability (L597) |
| record | §Records (L699) | §Key Decisions (L212), §Field Access (L706), §Pack/Unpack (L2316) |
| enumeration | §Enumerations (L736) | §Represents (L753), §Set Types (L770), §Fixed-Width (L628) |
| set | §Set Types (L770) | §Opcode Classification (L776), §Membership (L781), §Guards (L789) |
| array | §Array Types (L804) | §Open Arrays (L810), §Bounds (L815), §Assignability (L868) |
| nil | §Nil Type (L821) | §Sync Channels (L826), §Receive (L829) |
| channel | §Channel Types (L834) | §Slack (L845), §Subcells (L2550), §Rendezvous (L850) |
| process | §Process Types (L856) | §Opaque Types (L1023), §Reveal (L1089), §Elaboration (L314) |
| port | §Port (L856) | §Type Constructor (L860), §Arrays of Ports (L868), §Directions (L284) |
| shared | §Shared Variables (L1632) | §Synthesis (L1686), §Connections (L1696) |
| fixed-width type | §Fixed-Width Types (L625) | §Pack/Unpack (L635), §Synthesis (L638) |
| opaque type | §Opaque Types (L1023) | §Reveal (L1078), §Subtype (L1038) |
| concrete type | §Reveal (L1089) | §Definitive Revelation (L1099) |
| named type | §Named Types (L887) | §Qualified Types (L888) |
| qualified type | §Qualified Types (L888) | §Field Access (L160), §Import (L1373) |
| represents | §Represents (L753) | §Encoding (L761), §Fixed-Width (L635) |
| encoding | §Encoding (L761) | §onehot/ord/gray/explicit (L753-768) |
| default initializer | §Field Defaults (L707) | §Variable Decl (L649), §Print (L1784) |
| pack | §Pack and Unpack (L2316) | §MSB-First (L2332), §Fixed-Width (L635) |
| unpack | §Unpack (L2322) | §Explicit Type (L2327), §Record (L2332) |

## Module System

| Term | Primary definition | Other occurrences |
|------|-------------------|-------------------|
| interface | §Interfaces (L958) | §Declarations (L985), §Parameters (L974), §Generics (L1222) |
| module | §Modules (L1045) | §Exports (L1143), §Reveal (L1076), §Begin/End (L1064) |
| exports | §Exports (L1143) | §Multiple Exports (L1175), §Implicit (L1071) |
| reveal | §Reveal (L1076) | §Partial (L1110), §Definitive (L1099), §Process Body (L1135) |
| partial revelation | §Partial Revelation (L1110) | §Subtype (L1113), §Interface (L993) |
| import | §Imports (L1362) | §Qualified (L1366), §Selective (L1386), §Renaming (L1378) |
| qualified name | §Dot Syntax (L160) | §Import (L1373), §Type Access (L891) |
| generic | §No Generic Keyword (L134) | §Parameters (L974), §Instantiation (L1260) |
| instantiation | §Instantiation (L1283) | §Positional (L1284), §Named (L1296), §Nested (L1299) |
| parameter kind | §Parameter Kinds (L1238) | §nat/int/bool (L1238-1248), §interface (L1249) |

## Statements

| Term | Primary definition | Other occurrences |
|------|-------------------|-------------------|
| assignment | §Assignment (L1800) | §Compound (L1805), §Overlapping (L1815) |
| selection | §Selection (L1889) | §Deterministic (L1892), §Nondeterministic (L1894) |
| deterministic | §Selection (L1892) | §Guard (L1911), §Separator `[]` (L217) |
| nondeterministic | §Selection (L1894) | §Fairness (L1920), §Separator `:` (L217) |
| repetition | §Repetition (L1928) | §Termination (L1930), §Shorthand `*[S]` (L1943) |
| parallel composition | §Composition (L1847) | §Comma Precedence (L1861), §Error (L1853) |
| sequential composition | §Composition (L1847) | §Semicolon (L1861) |
| guard | §Guards (L1880) | §Evaluation Order (L1952), §Else (L1920) |
| abort | §Abort (L1829) | §Key Decisions (L263) |
| skip | §Skip (L1820) | §Repetition Termination (L1930) |
| assert | §Assert (L1990) | §Two-Arg (L1994), §Contracts (L997) |
| print | §Print (L2006) | §Per-Type (L2011-2019) |
| counted loop | §Counted Loop (L2029) | §Range Forms (L2031), §Parallel (L2039) |
| reduce expression | §Reduce (L2039) | §Operators +/*/&/\|/^ (L2039-2057) |
| ghost var | §Ghost Variables (L2616) | §Data-Flow (L2649), §Types (L2628) |
| pragma | §Pragma (L2067) | §schedule_together (L2074), §serialize (L2077) |

## Expressions

| Term | Primary definition | Other occurrences |
|------|-------------------|-------------------|
| precedence | §Operator Precedence (L2127) | §Associativity (L2140) |
| short-circuit | §Short-Circuit (L2266) | §`&&`/`\|\|` (L2266-2274) |
| receive expression | §Receive Expression (L2511) | §Postfix `?` (L2512), §Blocking (L2515) |
| peek | §Peek Expression (L2526) | §`#?` Token (L2532), §Non-Consuming (L2535) |
| probe | §Probe (L2491) | §Input/Output (L2496), §Guards (L1419) |
| conditional expression | §Bracketed Conditional (L2189) | §`<? ... >` (L2189), §Replaces Ternary (L2195) |
| bit-range | §Postfix Operators (L2133) | §`{hi:lo}` Syntax (L2133) |
| field access | §Dot Syntax (L160) | §Record Fields (L706), §Postfix (L2133) |
| array indexing | §Postfix Operators (L2133) | §Array Types (L815) |
| function call | §Postfix (L2133) | §Procedure (L1468), §Qualified (L336) |

## Process Concepts

| Term | Primary definition | Other occurrences |
|------|-------------------|-------------------|
| elaboration | §Elaboration (L308) | §Demand-Driven (L321), §Phases (L314) |
| elaboration-time | §Key Decisions (L144) | §Procedures (L990), §Const (L1069) |
| execution-time | §Execution Phase (L358) | §CHP Blocks (L355) |
| slack | §Slack Annotation (L845) | §Buffer (L847), §Rendezvous (L850) |
| rendezvous | §Rendezvous (L850) | §Channel Ops (L2466) |
| subcells | §Subcells (L2550) | §Instances (L2558), §Channels (L2561) |
| env block | §Env Blocks (L247) | §Test (L1742), §Port Flip (L248) |
| prs | §PRS Block (L1720) | §Production Rules (L1720-1751) |
| strap port | §Strap Ports (L929) | §Synthesis (L968), §Array Form (L948) |

## Verification

| Term | Primary definition | Other occurrences |
|------|-------------------|-------------------|
| ghost variable | §Ghost Variables (L2616) | §Interface (L998), §Types (L2628) |
| ghost type | §Ghost Types (L2628) | §seq/set/map/option (L2629-2661) |
| assume | §Assume (L2662) | §Contracts (L997), §Interface (L1034) |
| guarantee | §Guarantee (L2663) | §Contracts (L997), §Interface (L1034) |
| invariant | §Invariant (L2664) | §Contracts (L997) |
| data-flow restriction | §Data-Flow (L2649) | §Ghost (L2655) |
| abstraction | §Abstraction (L2768) | §Alpha/Gamma (L2780), §Refinement (L2784) |

## Other

| Term | Primary definition | Other occurrences |
|------|-------------------|-------------------|
| external procedure | §External Procedures (L1582) | §Binding (L1591), §Interface (L996) |
| external task | §External Task (L996) | §Interface Decl (L996) |
| assignability | §Assignability (L660) | §Types (L649), §Send/Recv (L2462) |
| subtype | §Subtyping (L901) | §Process Subtype (L931), §Reveal (L1110) |
| b2i | §Bool/Int Conversion (L2340) | §Assignability (L675), §Delta (L2348) |
| i2b | §Bool/Int Conversion (L2341) | §Assignability (L675) |
| div/mod (floored) | §Arithmetic (L2150) | §Operators (L473), §vs Truncated (L2158) |
| procedure | §Procedures (L1418) | §Pure (L1423), §Elaboration-Time (L1491) |
| task | §Tasks (L1557) | §Port Access (L1558), §Inline (L1562) |
