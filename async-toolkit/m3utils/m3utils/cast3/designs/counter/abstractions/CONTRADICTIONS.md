# Contradictions: counter/abstractions/

## CounterAbs.cast3 -- `abstraction` keyword

The `abstraction` keyword is documented in the CAST-3 manual (cast3-manual.tex,
Chapter 16: Abstraction and Refinement) as a valid top-level declaration within
interfaces and modules. However, the current parser grammar (cast3-grammar.md,
cast3.y) does NOT include `abstraction` as a production. The parser rejects
this file with:

    syntax error near 'abstraction'

This file is left as-is. The parser grammar needs to be extended to support
`abstraction` declarations before this file can parse.
