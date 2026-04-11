# Multi-Phase Clocking References

**Date**: 2026-04-10
**Compiled by**: Agent C

---

## 1. Huimei Cheng (Peter Beerel group, USC)

Huimei Cheng did her PhD at USC under Peter Beerel, graduating
in 2020. Her dissertation topic was "Automatic Conversion from
Flip-Flop to 3-Phase Latch-Based Designs." She is now a Senior
CPU Implementation Engineer at Apple.

Her work is directly relevant to our multi-phase clocking research:
she developed automated CAD flows for converting standard flip-flop
RTL designs into multi-phase latch-based designs, with algorithms
for clock-phase assignment and graph-based retiming.

### Paper 1 (Most relevant — journal version of dissertation)

**Title**: Converting Flip-Flop to Clock-Gated 3-Phase Latch-Based
Designs Using Graph-Based Retiming

**Authors**: Huimei Cheng, Xi Li, Yichen Gu, Peter A. Beerel

**Venue**: IEEE Transactions on Computer-Aided Design of Integrated
Circuits and Systems (TCAD), vol. 41, no. 4, pp. 979-992, 2022

**DOI**: 10.1109/TCAD.2021.3068747

**Key contribution**: Presents a complete CAD flow that converts
any arbitrarily complex single-clock-domain flip-flop-based RTL
design into an efficient 3-phase latch-based design. Includes a
novel 3-phase-aware retiming algorithm for power and area
optimization. The clock-phase assignment determines which of three
non-overlapping clock phases each latch uses, based on the circuit
graph topology and timing constraints.

### Paper 2 (Conference version)

**Title**: Saving Power by Converting Flip-Flop to 3-Phase
Latch-Based Designs

**Authors**: Huimei Cheng, Xi Li, Yichen Gu, Peter A. Beerel

**Venue**: DATE 2020 (Design, Automation & Test in Europe),
March 2020

**Key contribution**: Post-place-and-route results demonstrate
that 3-phase latch-based designs save an average of 15.5% and
18.5% power on ISCAS, CEP, and CPU benchmark circuits, compared
to traditional FF and master-slave alternatives.

### Paper 3 (Preprint / original submission)

**Title**: Automatic Conversion from Flip-flop to 3-phase
Latch-based Designs

**Authors**: Huimei Cheng, Yichen Gu, Peter A. Beerel

**Venue**: arXiv:1906.10666, June 2019

**Abstract**: "Latch-based designs have many benefits over their
flip-flop based counterparts but have limited use partially because
most RTL specifications are flop-centric and automatic conversion
of FF to latch-based designs is challenging. This paper presents a
novel automated design flow that converts flip-flop to 3-phase
latch-based designs. The resulting circuits have the same
performance as the master-slave based designs but require
significantly less latches. Experimental results demonstrate the
potential for savings in the number of latches (21.3%), area (5.8%),
and power (16.3%) on a variety of ISCAS, CEP, and CPU benchmark
circuits, compared to the master-slave conversions."

### Paper 4 (Two-phase resilient circuits)

**Title**: Automatic Retiming of Two-Phase Latch-Based Resilient
Circuits

**Authors**: Huimei Cheng, Hsiao-Lun Wang, Minghe Zhang, Dylan Hand,
Peter A. Beerel

**Venue**: IEEE TCAD, vol. 38, no. 7, pp. 1305-1316, 2019

**Key contribution**: Proposes a resiliency-aware graph-based
approach to solve the retiming problem for two-phase latch-based
resilient circuits. Uses a virtual resynthesis library to enable
commercial synthesis tools to recognize error-detection latch (EDL)
overhead and optimize total area during retiming.

### Paper 5 (Area optimization)

**Title**: Area Optimization of Timing Resilient Designs Using
Resynthesis

**Authors**: Huimei Cheng, Hsin-Ho Huang, Chris C. N. Chu,
Peter A. Beerel

**Venue**: IEEE TCAD, vol. 37, no. 6, 2018

### Paper 6 (Area optimization — conference)

**Title**: Area optimization of resilient designs guided by a mixed
integer geometric program

**Authors**: Huimei Cheng, Hsin-Ho Huang, Chris C. N. Chu,
Peter A. Beerel

**Venue**: DAC 2016 (Design Automation Conference)

### PhD Dissertation

**Title**: Automatic Conversion from Flip-Flop to 3-Phase
Latch-Based Designs

**Author**: Huimei Cheng

**Institution**: University of Southern California, Ming Hsieh
Department of Electrical and Computer Engineering

**Year**: 2020

**Advisor**: Peter A. Beerel

---

## 2. Relevance to CAST-3 Multi-Phase Clocking

Cheng's work is relevant to the CAST-3 project in several ways:

### Phase assignment as a graph problem

Cheng models the clock-phase assignment as a graph coloring /
constraint satisfaction problem on the circuit's latch dependency
graph. Each latch must be assigned one of three non-overlapping
clock phases such that:
- No two adjacent latches (connected by combinational logic) use
  the same phase
- Timing constraints (setup/hold) are satisfied across phase
  boundaries
- The total number of latches is minimized via retiming

This is directly analogous to the phase ordering optimization
in the CHP-3 context: given a network of communicating processes
with pipeline stages, assign clock phases to minimize the number
of handshake latches while satisfying timing constraints.

### Three-phase vs two-phase

Cheng shows that 3-phase designs use fewer latches than 2-phase
(master-slave) designs because:
- 2-phase requires two latches per pipeline stage (master + slave)
- 3-phase requires only one latch per stage (each stage uses one
  of three phases; the phase ordering ensures no race conditions)
- Savings: 21.3% fewer latches on average

This motivates our interest in multi-phase clocking for the
hardware implementation target of CHP-3 designs.

### Retiming as optimization

Cheng's retiming algorithm moves latches across combinational
boundaries to improve timing or reduce area, while preserving
the circuit's functional behavior. This is a form of
*structural refinement* — the same computation is partitioned
differently across pipeline stages. In the CHP-3 framework,
this corresponds to process decomposition with different
pipeline depths.

---

## 3. Glasser and Dobberpuhl Book

**Title**: The Design and Analysis of VLSI Circuits

**Authors**: Lance A. Glasser, Daniel W. Dobberpuhl

**Publisher**: Addison-Wesley, 1985

**ISBN**: 0-201-12580-3

**Archive.org**: https://archive.org/details/designanalysisof0000glas

**Status**: Available for borrowing on archive.org (controlled
digital lending). Not freely downloadable as PDF.

**Relevant chapter**: Chapter on "Clocks and Communication" covers
multi-phase clocking schemes, two-phase non-overlapping clocks,
four-phase clocking, time borrowing, and phase ordering for timing
optimization. This is the classic reference for the clocking schemes
that Cheng's work automates.

**How to access**: Borrow through archive.org's lending library
(requires a free account). Read in the BookReader interface or
download the .acsm file for Adobe Digital Editions.

---

## 4. "Mix and Latch" — Search Results

A search was conducted for a paper titled "Mix and Latch" or
containing that phrase, possibly from the Beerel group at USC.

**Result: No paper with that title found.** Searched arXiv, DBLP,
Google Scholar, IEEE Xplore, ResearchGate, and the Beerel group
publication page (sites.usc.edu/eessc/publications/).

The closest matches from the Beerel group are:
- "Saving Power by Converting Flip-Flop to 3-Phase Latch-Based
  Designs" (Cheng et al., DATE 2020) — about mixing/converting
  between FF and latch design styles
- "Converting Flip-Flop to Clock-Gated 3-Phase Latch-Based
  Designs Using Graph-Based Retiming" (Cheng et al., TCAD 2022)
- "Automatic Retiming of Two-Phase Latch-Based Resilient
  Circuits" (Cheng et al., TCAD 2019)

The phrase "mix and latch" may refer to the concept of mixing
flip-flop and latch styles in a single design, which is the core
idea of Cheng's 3-phase work (converting selected FFs to latches
while leaving others as FFs, depending on timing constraints).
This concept appears throughout her papers but is not used as a
paper title.

---

## 5. Beerel Group SFQ Multi-Phase Clocking Papers (newer work)

After Cheng graduated, the Beerel group continued multi-phase
clocking research in the superconducting (SFQ) domain:

### Paper: Clocking Assignment for Multi-Phase SFQ Circuits

**Title**: An Efficient and Scalable Clocking Assignment Algorithm
for Multi-Threaded Multi-Phase Single Flux Quantum Circuits

**Authors**: Robert S. Aviles, Xi Li, Lei Lu, Zhaorui Ni,
Peter A. Beerel

**Venue**: arXiv:2401.06411, January 2024

**Key contribution**: Polynomial-time clocking assignment algorithm
using linear programming. Achieves 79.9%, 87.8%, and 91.2% buffer
savings for 2, 3, and 4 clock phases respectively. Eliminates
hold-time violations with <10% overhead for 3+ phases.

**Downloaded**: `/Users/cast3dev/Downloads/aviles-arxiv-2401.06411.pdf`

### Paper: Multi-Phase Clocking for SFQ (ISVLSI 2022)

**Title**: Multi-Phase Clocking for Multi-Threaded Gate-Level-
Pipelined Superconductive Logic

**Authors**: Xi Li, M. Pan, T. Liu, Peter A. Beerel

**Venue**: ISVLSI 2022, pp. 62-67

### Paper: Towards Multiphase Clocking in SFQ Systems

**Title**: Towards Multiphase Clocking in Single-Flux Quantum
Systems

**Authors**: Rassul Bairamkulov, Giovanni De Micheli

**Venue**: arXiv:2403.05884, ASP-DAC 2024 (Best Paper nominee)

**Key contribution**: Phase assignment as constraint programming.
Seven phases achieve 59.94% circuit size reduction vs dual-phase.
(Note: not from Beerel group but closely related work.)

---

## 6. Additional References (from multi-phase clocking research)

These are cited in our multiphase-clocking-research.tex and are
relevant context for the Cheng papers:

- **Seitz (1980)**: "System timing" in Mead & Conway, *Introduction
  to VLSI Systems*. Original description of two-phase non-overlapping
  clocking for VLSI.

- **Unger (1986)**: "Clocking schemes for high-speed digital
  systems." Analysis of multi-phase clocking trade-offs.

- **Leiserson & Saxe (1991)**: "Retiming synchronous circuitry."
  *Algorithmica* 6(1). The foundational retiming algorithm that
  Cheng's work extends to multi-phase latch-based designs.

- **Beerel, Myers, Manohar (2010)**: Chapter on clocking in their
  textbook on asynchronous circuit design. Beerel is Cheng's
  advisor.

---

## 5. Download Status (updated 2026-04-10)

### Successfully downloaded

- **arXiv:1906.10666** (Cheng, Gu, Beerel 2019):
  Saved to `/Users/cast3dev/Downloads/cheng-arxiv-1906.10666.pdf`
  (1.5 MB, PDF 1.5). Preprint of the core dissertation work.
  URL: https://arxiv.org/pdf/1906.10666.pdf

- **DATE 2020** (Cheng, Li, Gu, Beerel):
  Saved to `/Users/cast3dev/Downloads/cheng-DATE2020-saving-power.pdf`
  (344 KB, 6 pages). Conference paper with post-PnR power results.
  URL: https://past.date-conference.com/proceedings-archive/2020/pdf/0153.pdf

- **arXiv:2401.06411** (Aviles, Li, Lu, Ni, Beerel 2024):
  Saved to `/Users/cast3dev/Downloads/aviles-arxiv-2401.06411.pdf`
  (474 KB). SFQ multi-phase clocking assignment algorithm.
  URL: https://arxiv.org/pdf/2401.06411

### Not freely available

- **PhD dissertation** (Cheng 2020): The USC Digital Library had
  a record at the old CDM URL
  `digitallibrary.usc.edu/cdm/ref/collection/p15799coll89/id/335749/`
  but this returns 404 after USC's library migration. The
  dissertation is likely available via ProQuest Dissertations &
  Theses Global (institutional subscription required). The arXiv
  paper covers the same core content.

- **TCAD 2022 journal version** (Cheng, Li, Gu, Beerel):
  Only on IEEE Xplore (paywalled):
  https://ieeexplore.ieee.org/document/9383814
  DOI: 10.1109/TCAD.2021.3068747
  This is the extended version with clock-gating and graph-based
  retiming additions beyond the arXiv preprint. No preprint found.

- **DATE 2020 conference paper**: Only on IEEE Xplore:
  https://ieeexplore.ieee.org/document/9116563

### Online profiles

- Google Scholar: https://scholar.google.com/citations?user=JnzJh-kAAAAJ
- DBLP: https://dblp.org/pers/hd/c/Cheng:Huimei
- ResearchGate: https://www.researchgate.net/profile/Huimei-Cheng
- Beerel group: https://sites.usc.edu/eessc/people/
