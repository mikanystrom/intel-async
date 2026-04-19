# Reference Library — CHP-3 Transformation Handbook

Papers and books referenced by the transformation catalog and
the language manual.  All citations have been verified against
the actual source (publisher page, DBLP, or Google Scholar).

## Availability Key

- **LOCAL**: PDF downloaded to this directory
- **ONLINE**: freely available at the listed URL
- **PAYWALL**: available via publisher (DOI provided)

## References by Topic

### CSP, CCS, and Process Algebra

| Key | Reference | Availability | Relevance |
|-----|-----------|-------------|-----------|
| Hoare1978 | C. A. R. Hoare, "Communicating Sequential Processes," CACM 21(8):666-677, 1978 | PAYWALL (DOI: 10.1145/359576.359585) | Original CSP paper — guarded commands, channels, parallel composition |
| Hoare1985 | C. A. R. Hoare, *Communicating Sequential Processes*, Prentice Hall, 1985 | ONLINE: http://www.usingcsp.com/ | Full CSP theory book — algebraic laws, traces, failures |
| Roscoe1998 | A. W. Roscoe, *The Theory and Practice of Concurrency*, Prentice Hall, 1998 | PAYWALL (ISBN: 0-13-674409-5) | Modern CSP: denotational semantics, FDR model checker |
| Dijkstra1976 | E. W. Dijkstra, *A Discipline of Programming*, Prentice-Hall, 1976 | PAYWALL (ISBN: 0-13-215871-X) | Guarded commands, weakest preconditions — foundation for CHP guards |
| ChandyMisra1988 | K. M. Chandy and J. Misra, *Parallel Program Design*, Addison-Wesley, 1988 | PAYWALL (ISBN: 0-201-05866-9) | UNITY framework — complementary to CSP for concurrency reasoning |

### Asynchronous VLSI (Caltech / Martin Group)

| Key | Reference | Availability | Relevance |
|-----|-----------|-------------|-----------|
| Martin1990 | A. J. Martin, "Programming in VLSI: From Communicating Processes to Delay-Insensitive Circuits," Caltech CS-TR-89-1, 1990 | ONLINE: Caltech library | CHP-to-circuit compilation methodology — the foundation |
| Martin1991 | A. J. Martin, "Synthesis of Asynchronous VLSI Circuits," Caltech CS-TR-93-28, 1991 | ONLINE: Caltech library | Extended synthesis: reshuffling, slack matching |
| Burns1991 | S. M. Burns, *Performance Analysis and Optimization of Asynchronous Circuits*, Ph.D. thesis, Caltech, 1991 | ONLINE: Caltech library | Timing analysis, cycle time optimization, T3 foundations |
| Lines1995 | A. Lines, *Pipelined Asynchronous Circuits*, M.S. thesis (CS-TR-95-21), Caltech, 1995 | ONLINE: Caltech library | Pipeline transformations, copy-tree — T4 foundations |
| Manohar1998 | R. Manohar, *The Impact of Asynchrony on Computer Architecture*, Ph.D. thesis, Caltech, 1998 | ONLINE: Caltech library | Slack elasticity, decision points, MiniMIPS — T5 foundations |
| ManoharMartin1998 | R. Manohar and A. J. Martin, "Slack Elasticity in Concurrent Computing," MPC '98, LNCS 1422:272-285, 1998 | PAYWALL (DOI: 10.1007/BFb0054295) | Formal slack elasticity theory |
| Nystrom2001 | M. Nyström, *Asynchronous Pulse Logic*, Ph.D. thesis, Caltech, 2001 | ONLINE: Caltech library | FCSP compiler (cspc) — direct ancestor of cast3c |
| Wong2004 | C. G. Wong, *High-Level Synthesis and Rapid Prototyping of Asynchronous VLSI Systems*, Ph.D. thesis, Caltech, 2004 | ONLINE: Caltech library | cspbuild system, high-level synthesis from CHP |

### Abstract Interpretation

| Key | Reference | Availability | Relevance |
|-----|-----------|-------------|-----------|
| CousotCousot1977 | P. Cousot and R. Cousot, "Abstract Interpretation," POPL '77, pp. 238-252, 1977 | PAYWALL (DOI: 10.1145/512950.512973) | Foundation of abstract interpretation — cspc interval analysis |

### Dataflow and Pipeline Foundations

| Key | Reference | Availability | Relevance |
|-----|-----------|-------------|-----------|
| Kahn1974 | G. Kahn, "The Semantics of a Simple Language for Parallel Programming," IFIP '74, pp. 471-475, 1974 | PAYWALL (North-Holland) | Kahn process networks — CHP channels follow this model |
| LeisersonSaxe1991 | C. E. Leiserson and J. B. Saxe, "Retiming Synchronous Circuitry," Algorithmica 6(1):5-35, 1991 | PAYWALL (DOI: 10.1007/BF01759032) | Retiming = synchronous analog of slack redistribution (T5) |
| LeeMesserschmitt1987 | E. A. Lee and D. G. Messerschmitt, "Synchronous Data Flow," Proc. IEEE 75(9):1235-1245, 1987 | PAYWALL (DOI: 10.1109/PROC.1987.13876) | SDF model — static scheduling analog of marked-graph analysis |

### Refinement and Verification

| Key | Reference | Availability | Relevance |
|-----|-----------|-------------|-----------|
| BackVonWright1998 | R.-J. Back and J. von Wright, *Refinement Calculus*, Springer, 1998 | PAYWALL (ISBN: 0-387-98417-8) | Formal refinement framework — the math behind T1-T11 |
| Morgan1994 | C. Morgan, *Programming from Specifications*, 2nd ed., Prentice Hall, 1994 | PAYWALL (ISBN: 0-13-123274-6) | Refinement calculus applied to program derivation |
| Leroy2009 | X. Leroy, "Formal Verification of a Realistic Compiler," CACM 52(7):107-115, 2009 | PAYWALL (DOI: 10.1145/1538788.1538814) | CompCert — precedent for verified compiler transformations |

### Computer Architecture

| Key | Reference | Availability | Relevance |
|-----|-----------|-------------|-----------|
| Tomasulo1967 | R. M. Tomasulo, "An Efficient Algorithm for Exploiting Multiple Arithmetic Units," IBM J. R&D 11(1):25-33, 1967 | PAYWALL (DOI: 10.1147/rd.111.0025) | Out-of-order execution — relevant to T4e speculation |
| Smith1981 | J. E. Smith, "A Study of Branch Prediction Strategies," ISCA '81, pp. 135-148, 1981 | PAYWALL (IEEE) | Branch prediction foundations |
| YehPatt1991 | T.-Y. Yeh and Y. N. Patt, "Two-Level Adaptive Training Branch Prediction," MICRO 24, pp. 51-61, 1991 | PAYWALL (DOI: 10.1145/123465.123475) | Two-level adaptive branch prediction |

### Modula-3

| Key | Reference | Availability | Relevance |
|-----|-----------|-------------|-----------|
| M3LangDef | L. Cardelli et al., "Modula-3 Language Definition," DEC SRC-RR-52, 1989 | LOCAL: SRC-RR-52.pdf (in cast3/doc/) | CHP-3 module system heritage |
| SRC_RR_113 | J. Horning et al., "Some Useful Modula-3 Interfaces," DEC SRC-RR-113, 1993 | LOCAL: SRC-RR-113.pdf (in cast3/doc/) | Cast* interface documentation style |

## Transformation Cross-Reference

| Transformation | Primary References |
|---------------|-------------------|
| T1: Sequencing | Hoare1985, Martin1990, Dijkstra1976 |
| T2: Projection | Martin1990, Martin1991 |
| T3: Process Decomposition | Burns1991, Lines1995, Martin1990 |
| T4: Introduction of Parallelism | Lines1995, Manohar1998 |
| T4a: Pipeline Decomposition | Lines1995, LeisersonSaxe1991 |
| T4b: Copy-tree Distribution | Lines1995 |
| T4c: Speculation | Smith1981, Tomasulo1967 |
| T5: Slack Elasticity | ManoharMartin1998, Manohar1998, LeisersonSaxe1991 |
| T6: Data Type Refinement | BackVonWright1998, Morgan1994 |
| T7: Peephole Optimization | Burns1991 |
| T8: Handshake Reshuffling | Martin1990, Martin1991 |
| T9: Tech Mapping | Wong2004 |
| T10: Compilation (CHP → M3) | Nystrom2001, Martin1990 |
| T11: Verified Compilation | Leroy2009, BackVonWright1998 |
| Interval Analysis | CousotCousot1977 |
| Channel Semantics | Kahn1974, Hoare1985 |
| Dataflow Scheduling | LeeMesserschmitt1987 |
| Module System | M3LangDef, SRC_RR_113 |

## Files in This Directory

```
README.md                   This file
```

No PDFs have been downloaded to this directory because all
referenced papers are either paywalled (publisher access needed)
or already present elsewhere:
- SRC-RR-52.pdf is at `cast3/doc/SRC-RR-52.pdf` (if present)
- SRC-RR-113.pdf is at `cast3/doc/SRC-RR-113.pdf`
- Caltech theses are available from the Caltech library
  (https://thesis.library.caltech.edu/)
- Hoare's CSP book is freely available at http://www.usingcsp.com/
