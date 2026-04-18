# Syntax Index Sweep

Extracted from `cast3-manual.tex`, April 18, 2026.
Agent: A.

## Reserved Words

| Term | Primary definition | Other occurrences |
|------|-------------------|-------------------|
| `abort` | §Statements, Abort (line 1823) | §Intro (line 263) |
| `abstract` | §Expressions, Type Operations (line 2309) | §Representation Types (line 764) |
| `array` | §Types, Array Types (line 801) | §Grammar (line 2865), §Process Bodies, port arrays (line 866) |
| `as` | §Imports, Import with Renaming (line 1376) | §Imports, Selective Import (line 1388), §Grammar (line 2800) |
| `assert` | §Statements, Assert (line 1985) | §Intro (line 264) |
| `assume` | §Ghost State, Contracts (line 2669) | §Interfaces (line 997), §Grammar (line 2828) |
| `begin` | §Statements, Blocks (line 2390) | §Modules (line 1068), §Procedures (line 1459), §Intro (line 208) |
| `bitsize` | §Expressions, Type Operations (line 2300) | §Built-In Functions (line 2368), §Grammar (line 2997) |
| `bits` | §Types, Truncating Unsigned Ring (line 542) | §Intro (line 122), §Subtype (line 914) |
| `bool` | §Types, Boolean (line 567) | §Intro (line 119), §Default Initializers (line 650) |
| `by` | §Grammar, abstraction (not in current grammar) | §Reserved Words list (line 415) |
| `bytesize` | §Expressions, Type Operations (line 2301) | §Built-In Functions (line 2369), §Grammar (line 2998) |
| `channel` | §Types, Channels (line 832) | §Subcells (line 2568), §Grammar (line 2867) |
| `chp` | §Process Bodies (line 1600) | §Intro (line 99), §Elaboration (line 332), §Grammar (line 2899) |
| `const` | §Interfaces, Declarations (line 989) | §Elaboration (line 335), §Grammar (line 2811) |
| `decode` | §Expressions, Type Operations (line 2310) | §Representation Types (line 765), §Grammar (line 3007) |
| `div` | §Expressions, Arithmetic Operators (line 2152) | §Intro (line 191), §Lexical (line 473), §Grammar (line 2969) |
| `else` | §Statements, Guarded Commands (line 1897) | §Conditional Expression (line 2189), §Grammar (line 2932) |
| `end` | §Interfaces (line 980) | §Modules (line 1068), §Records (line 696), §Blocks (line 2390), §Process Bodies (line 1625) |
| `env` | §Process Bodies, Environment Blocks (line 1729) | §Intro (line 210), §Grammar (line 1740) |
| `exports` | §Modules, Exports (line 1142) | §Intro (line 244), §Grammar (line 2757) |
| `external` | §Procedures, External Procedures (line 1580) | §M3 Interop (line 3059), §Grammar (line 2823) |
| `false` | §Types, Boolean (line 569) | §Lexical, Boolean Literals (line 446), §Grammar (line 2990) |
| `first` | §Types, Enumeration Types (line 741) | §Expressions, Type Operations (line 2302), §Grammar (line 2999) |
| `from` | §Imports, Selective Import (line 1383) | §Grammar (line 2798), §Ghost Types, map (line 2640) |
| `ghost` | §Ghost State (line 2610) | §Interfaces (line 998), §Grammar (line 2834) |
| `gray` | §Types, Representation Types (line 755) | §Grammar, encoding (line 323 of .y) |
| `guarantee` | §Ghost State, Contracts (line 2670) | §Interfaces (line 997), §Grammar (line 2830) |
| `import` | §Imports, Qualified Import (line 1366) | §Grammar (line 2796) |
| `in` | §Types, Set Types (line 776) | §Lexical, Operators (line 484), §Expressions, Precedence (line 2127), §Grammar (line 2963) |
| `int` | §Types, Checked Integers (line 533) | §Intro (line 121), §Grammar (line 2853) |
| `interface` | §Interfaces (line 957) | §Generics, Parameters (line 1243), §Grammar (line 2747) |
| `invariant` | §Ghost State, Contracts (line 2671) | §Interfaces (line 997), §Grammar (line 2832) |
| `last` | §Types, Enumeration Types (line 742) | §Expressions, Type Operations (line 2303), §Grammar (line 3000) |
| `mod` | §Expressions, Arithmetic Operators (line 2153) | §Intro (line 191), §Lexical (line 473), §Grammar (line 2969) |
| `module` | §Modules (line 1044) | §Grammar (line 2756) |
| `nat` | §Types, Checked Naturals (line 518) | §Intro (line 120), §Grammar (line 2850) |
| `new` | §Subcells, Channel Creation (line 2570) | §Subcells, Process Instantiation (line 2587) |
| `nil` | §Types, Nil Type (line 819) | §Grammar (line 2859) |
| `of` | §Types, Array Types (line 803) | §Types, Set Types (line 770), §Ghost Types (line 2628), §Grammar (line 2864) |
| `onehot` | §Types, Representation Types (line 753) | §Grammar, encoding (line 321 of .y) |
| `ord` | §Types, Enumeration Types (line 745) | §Expressions, Type Operations (line 2306), §Representation Types (line 754), §Grammar (line 3003) |
| `override` | §Process Bodies, methods (line 291 of .y) | §Reserved Words list (line 422) |
| `port` | §Types, Process Types (line 859) | §Intro (line 224), §Grammar (line 2869) |
| `pragma` | §Statements, Scheduling Pragmas (line 2066) | §Grammar (line 2918) |
| `pred` | §Types, Enumeration Types (line 744) | §Expressions, Type Operations (line 2305), §Grammar (line 3002) |
| `print` | §Statements, Print (line 2001) | §Grammar (line 2917) |
| `procedure` | §Procedures (line 1416) | §Intro (line 142), §Grammar (line 2813) |
| `process` | §Types, Process Types (line 853) | §Process Bodies (line 1600), §Grammar (line 2861) |
| `prs` | §Process Bodies, PRS Blocks (line 1717) | §Intro (line 210) |
| `record` | §Types, Record Types (line 696) | §Intro (line 212), §Grammar (line 2862) |
| `rep` | §Expressions, Type Operations (line 2308) | §Representation Types (line 763), §Grammar (line 3005) |
| `represents` | §Types, Representation Types (line 750) | §Grammar (line 2868) |
| `reveal` | §Modules, Reveal (line 1075) | §Intro (line 164), §Grammar (line 2839) |
| `sbits` | §Types, Truncating Signed Ring (line 559) | §Intro (line 123), §Grammar (line 2857) |
| `seq` | §Ghost State, Ghost Types (line 2632) | §Grammar (line 2871) |
| `set` | §Types, Set Types (line 767) | §Ghost State, Ghost Types (line 2636), §Grammar (line 2864) |
| `shared` | §Process Bodies, Shared Variables (line 1630) | §Intro (line 280), §Grammar (line 2870) |
| `skip` | §Statements, Skip (line 1814) | §Grammar (line 2914) |
| `string` | §Types, String (line 573) | §Expressions, Built-In (line 3008), §Grammar (line 2860) |
| `subcells` | §Subcells (line 2549) | §Intro (line 226), §Process Bodies (line 1628) |
| `succ` | §Types, Enumeration Types (line 743) | §Expressions, Type Operations (line 2304), §Grammar (line 3001) |
| `task` | §Procedures, Tasks (line 1555) | §Intro (line 145), §Grammar (line 2816) |
| `to` | §Ghost State, Ghost Types, map (line 2640) | §Grammar (line 2872) |
| `true` | §Types, Boolean (line 569) | §Lexical, Boolean Literals (line 446), §Grammar (line 2990) |
| `type` | §Interfaces, Type Declarations (line 1001) | §Intro (line 164), §Grammar (line 2808) |
| `val` | §Types, Enumeration Types (line 746) | §Expressions, Type Operations (line 2307), §Grammar (line 3004) |
| `var` | §Statements, Variable Declaration (line 1772) | §Subcells, Channel Creation (line 2570), §Blocks (line 2406), §Grammar (line 2922) |

## Operators

| Operator | Primary definition | Other occurrences |
|----------|-------------------|-------------------|
| `:=` | §Statements, Assignment (line 1800) | §Lexical (line 485), §Record defaults (line 707), §Grammar (line 2910) |
| `+=` `-=` `*=` `/=` `%=` `&=` `\|=` `^=` `<<=` `>>=` | §Statements, Assignment (line 1805) | compound assignment sugar |
| `++` `--` | §Statements, Assignment (line 1810) | §Expressions, Postfix (line 2133), §Grammar (line 2982) |
| `+` | §Expressions, Arithmetic (line 2146) | §Expressions, The + Operator (line 2230), §Set union (line 774), §String concat (line 589), §Port direction (line 861) |
| `-` | §Expressions, Arithmetic (line 2146) | §Set difference (line 774), §Port direction input (line 861), §Unary negation (line 2131) |
| `*` | §Expressions, Arithmetic (line 2146) | §Set intersection (line 775), §Repetition `*[` (line 1926) |
| `/` | §Expressions, Arithmetic (line 2146) | §Intro (line 188), truncated division |
| `%` | §Expressions, Arithmetic (line 2147) | §Intro (line 188), truncated remainder |
| `**` | §Expressions, Exponentiation (line 2252) | §Lexical (line 474), right-associative |
| `=` | §Expressions, Relational (line 2259) | §Lexical (line 475), equality |
| `#` | §Expressions, Relational (line 2259) | §Lexical (line 475, 496), §Channel Ops, Probe (line 2478), not-equal AND probe (overloaded) |
| `<` `>` `<=` `>=` | §Expressions, Relational (line 2261) | §Lexical (line 475) |
| `&` | §Expressions, Bitwise (line 2211) | §Types, Boolean (line 570), §Lexical (line 476), logical AND on booleans |
| `\|` | §Expressions, Bitwise (line 2211) | §Types, Boolean (line 570), §Lexical (line 476), logical OR on booleans |
| `^` | §Expressions, Bitwise (line 2211) | §Types, Boolean (line 570), §Lexical (line 476), logical XOR on booleans |
| `~` | §Expressions, Bitwise (line 2211) | §Types, Boolean (line 571), §Lexical (line 476), logical NOT on booleans, §Unary (line 2131) |
| `<<` `>>` | §Expressions, Shift Operators (line 2243) | §Lexical (line 477) |
| `&&` | §Expressions, Short-Circuit (line 2263) | §Lexical (line 478) |
| `\|\|` | §Expressions, Short-Circuit (line 2263) | §Lexical (line 478) |
| `!` | §Channel Ops, Send (line 2454) | §Lexical (line 480), §Grammar (line 2940) |
| `?` (postfix) | §Channel Ops, Receive Expression (line 2504) | §Lexical (line 481), §Grammar (line 2979) |
| `#?` | §Channel Ops, Peek Expression (line 2525) | §Lexical (line 483), §Grammar (line 2980) |
| `#` (prefix) | §Channel Ops, Probe (line 2478) | §Lexical (line 482), §Grammar (line 2996) |
| `..` | §Types, nat range (line 521) | §Lexical (line 486), §Array bounds (line 804), §Grammar (line 3044) |
| `->` | §Statements, Guarded Commands (line 1871) | §Lexical (line 487), §Conditional Expression (line 2189), §Grammar (line 2931) |
| `.` | §Types, Named and Qualified (line 884) | §Lexical (line 488), §Record field access (line 721), §Grammar (line 2985) |
| `;` | §Statements, Sequential Composition (line 1833) | §Lexical (line 489), formal parameter separator (line 1443) |
| `,` | §Statements, Parallel Composition (line 1843) | §Lexical (line 490), list separator |
| `:` | §Statements, Guarded Commands, nondeterministic (line 1962) | §Lexical (line 491), type annotation, §Bit-range `{hi:lo}` (line 2289) |
| `<:` | §Interfaces, Type Declarations, opaque (line 1016) | §Modules, Reveal, partial (line 1106), §Grammar (line 2809) |
| `=>` | §Modules, Reveal, port map (line 1116) | §Grammar (line 2844) |

## Punctuation

| Form | Primary definition | Other occurrences |
|------|-------------------|-------------------|
| `(` `)` | §Statements, Parenthesization (line 1856) | §Generics, parameter list (line 1222), §Procedures, signature (line 1438), §Process Types (line 856), §Grammar passim |
| `[` `]` | §Statements, Selection (line 1887) | §Types, nat/int/bits brackets (line 520), §Array access (line 2283), §Array type (line 804) |
| `{` `}` | §Types, Enumeration Types (line 733) | §Process Bodies, chp/subcells/prs/env blocks (line 1621), §Set constants (line 781), §Bit-range (line 2284) |
| `<` `>` | §Statements, Counted Loops (line 2021) | §Reduce Expressions (line 2041), §Conditional Expression `<?...>` (line 2182) |
| `<?` `>` | §Expressions, Conditional Expression (line 2182) | §Intro (line 196), §Grammar (line 3020) |

## Special Syntax Forms

| Form | Primary definition | Other occurrences |
|------|-------------------|-------------------|
| `*[...]` | §Statements, Repetition (line 1926) | §Lexical (line 363), §Intro (line 221), §Grammar (line 2934) |
| `#[...]` | §Statements, Simple If (line 1906) | §Grammar (line 2928) |
| `[...G -> S...]` | §Statements, Selection (line 1887) | §Grammar (line 2926) |
| `[]` (separator) | §Statements, Deterministic (line 1960) | §Intro (line 218), §Grammar (line 2927) |
| `:` (separator) | §Statements, Nondeterministic (line 1962) | §Intro (line 217) |
| `<i:N:body>` | §Statements, Sequential Counted Loop (line 2023) | §Intro (line 221), §Grammar (line 2936) |
| `<,i:N:body>` | §Statements, Parallel Replication (line 2033) | §Intro (line 222), §Elaboration (line 343), §Grammar (line 2938) |
| `<+i:N:expr>` | §Statements, Reduce Expressions (line 2044) | §Grammar (line 3023) |
| `<*i:N:expr>` | §Statements, Reduce Expressions (line 2045) | §Grammar (line 3024) |
| `<&i:N:expr>` | §Statements, Reduce Expressions (line 2046) | §Grammar (line 3025) |
| `<\|i:N:expr>` | §Statements, Reduce Expressions (line 2047) | §Grammar (line 3026) |
| `<^i:N:expr>` | §Statements, Reduce Expressions (line 2048) | §Grammar (line 3027) |
| `<;i:N:body>` | §Statements, Reduce Expressions (line 2049) | §Grammar (line 3028) |
| `_` (wildcard) | §Expressions, Nondeterministic Value (line 2202) | §Channel Ops, Receive-Discard (line 2471), §Grammar (line 3017, 2943) |
| `(* ... *)` | §Lexical, Comments (line 502) | block comment, nesting per M3 |
| `// ...` | §Lexical, Comments (line 503) | line comment to end of line |
| `"..."` | §Lexical, String Literals (line 448) | §Grammar (line 2991) |

## Type Constructors (used as keywords)

| Form | Primary definition | Other occurrences |
|------|-------------------|-------------------|
| `port T` | §Types, Process Types (line 859) | §Grammar (line 2869), §Port arrays (line 866) |
| `shared T` | §Process Bodies, Shared Variables (line 1630) | §Grammar (line 2870) |
| `channel(T)` | §Types, Channels (line 832) | §Grammar (line 2867), §Subcells (line 2568) |
| `array [lo..hi] of T` | §Types, Array Types (line 801) | §Grammar (line 2865), §Port arrays (line 866) |
| `array of T` | §Types, Array Types, open (line 813) | §Grammar (line 2866) |
| `set of T` | §Types, Set Types (line 767) | §Grammar (line 2864), §Set constants (line 781) |
| `seq of T` | §Ghost State, Ghost Types (line 2632) | §Grammar (line 2871) |
| `map from K to V` | §Ghost State, Ghost Types (line 2640) | §Grammar (line 2872) |
| `option T` | §Ghost State, Ghost Types (line 2645) | §Grammar (line 2873) |
| `record ... end` | §Types, Record Types (line 696) | §Grammar (line 2862), §Intro (line 212) |
| `represents T as E` | §Types, Representation Types (line 750) | §Grammar (line 2868) |
| `nat[W]` / `nat[lo..hi]` / `nat` | §Types, Checked Naturals (line 518) | §Grammar (line 2850) |
| `int[W]` / `int[lo..hi]` / `int` | §Types, Checked Integers (line 533) | §Grammar (line 2853) |
| `bits[W]` | §Types, Truncating Unsigned Ring (line 542) | §Grammar (line 2856) |
| `sbits[W]` | §Types, Truncating Signed Ring (line 559) | §Grammar (line 2857) |
| `process(port_list)` | §Types, Process Types (line 853) | §Grammar (line 2861) |

## Built-In Functions (not reserved words but syntactically special)

| Function | Primary definition | Other occurrences |
|----------|-------------------|-------------------|
| `b2i(e)` | §Expressions, Boolean/Integer Conversion (line 2335) | §Intro (line 285), §Grammar (line 3015) |
| `i2b(e)` | §Expressions, Boolean/Integer Conversion (line 2335) | §Assignability (line 675), §Grammar (line 3016) |
| `pack(e)` | §Expressions, Pack and Unpack (line 2314) | §Grammar (line 3009) |
| `unpack(e, T)` | §Expressions, Pack and Unpack (line 2322) | §Grammar (line 3010) |
| `log2(e)` | §Expressions, Built-In Functions (line 2360) | §Grammar (line 3011) |
| `min(a, b)` | §Expressions, Built-In Functions (line 2357) | §Grammar (line 3012) |
| `max(a, b)` | §Expressions, Built-In Functions (line 2358) | §Grammar (line 3013) |
| `abs(e)` | §Expressions, Built-In Functions (line 2359) | §Grammar (line 3014) |
| `string(x, base)` | §Types, String (line 592) | §Grammar (line 3008) |
| `random(x)` | §Expressions, Simulation-Only (line 2384) | |
| `simtime()` | §Expressions, Simulation-Only (line 2385) | |
| `walltime()` | §Expressions, Simulation-Only (line 2386) | |

## Block Delimiters

| Form | Primary definition | Other occurrences |
|------|-------------------|-------------------|
| `chp { }` | §Process Bodies (line 1621) | §Intro (line 209), §Elaboration boundary (line 332) |
| `subcells { }` | §Subcells (line 2549) | §Intro (line 209), §Process Bodies (line 1628) |
| `prs { }` | §Process Bodies, PRS Blocks (line 1717) | §Intro (line 210) |
| `env { }` | §Process Bodies, Environment Blocks (line 1729) | §Intro (line 210) |
| `begin ... end` | §Statements, Blocks (line 2390) | §Modules (line 1068), §Procedures (line 1459) |
| `interface ... end Name.` | §Interfaces (line 957) | §Grammar (line 2747) |
| `module ... begin end Name.` | §Modules (line 1044) | §Grammar (line 2756) |
