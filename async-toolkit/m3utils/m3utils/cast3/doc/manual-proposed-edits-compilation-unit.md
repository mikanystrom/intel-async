# Proposed Manual Edits: Compilation Unit and File Convention

All edits for `cast3/doc/cast3-manual.tex`.

---

## BREAKING (must change — directly contradicts new model)

### 1. Lines 3175–3185: Chapter "Compilation Unit"

**Current:**
```
A CAST-3 source file contains zero or more top-level declarations:

    file = { interface_decl | module_decl
           | derived_intf } .

Multiple interfaces and modules may appear in the same file.
Declarations are visible throughout their enclosing scope
(no ordering requirement within a scope).  Cross-file
dependencies use import.
```

**Proposed replacement:**

```latex
A CAST-3 source file is the unit of separate compilation.
Each file contains exactly one interface and its corresponding
module, or a single derived interface:

\begin{lstlisting}
file = interface_decl module_decl
     | derived_intf .
\end{lstlisting}

\section{File Naming}

The filename must match the interface name.  An interface
named \texttt{Fetch} lives in \texttt{Fetch.cast3}:

\begin{lstlisting}[language=CHP]
// Fetch.cast3
interface Fetch;
  from MipsTypes import addr, word;
  type T <: process (...);
end Fetch.

module Fetch;
  from MipsTypes import addr, word;
  reveal T = process (...) = chp { ... } end;
begin
end Fetch.
\end{lstlisting}

This convention is mandatory: the compiler resolves
\keyword{import} declarations by searching for a file
whose name matches the imported interface.

\section{Import Resolution}

When the compiler encounters \texttt{import Foo}, it searches
for \texttt{Foo.cast3} on the import search path.  The search
path is an ordered list of directories configured by the build
system.

\texttt{from Foo import x, y} has the same file resolution:
the compiler finds \texttt{Foo.cast3} and makes only
\texttt{x} and \texttt{y} visible.

If no file \texttt{Foo.cast3} is found, compilation fails.

\section{Generic Instantiation Files}

A derived interface follows the same naming rule.  The
instantiated name determines the filename:

\begin{lstlisting}[language=CHP]
// MipsArith.cast3
interface MipsArith = ArithOps(32) end MipsArith.
\end{lstlisting}

A file containing a derived interface must contain only that
derived interface (no additional interfaces or modules).

\section{Package Structure}

Related source files are grouped into \emph{packages}.  A
package is a directory containing source files and a build
manifest (\texttt{m3makefile}).  Packages declare dependencies
on other packages, and the build system resolves these
transitively.  The search path for \keyword{import} includes
the source directories of all dependent packages.
```

### 2. Lines 3226–3231: Grammar §Compilation Unit

**Current:**
```
<file> ::= { <top_level> }
<top_level> ::= <interface_decl> | <module_decl> | <derived_intf>
```

**Proposed:**
```
<file> ::= <interface_decl> <module_decl>
         | <derived_intf>
```

Add semantic note: "The interface name, module name, and
filename (without `.cast3` extension) must all be identical."

### 3. Lines 102–105: Introduction §What CAST-3 and CHP-3 Are

**Current:**
```
Every CAST-3 source file contains structural declarations
(interfaces, modules, generics)
```

**Proposed:**
```
Every CAST-3 source file contains one interface and its
implementing module, together with embedded CHP-3 program
text inside chp blocks.
```

---

## NEEDS UPDATE (not contradictory, but incomplete)

### 4. Lines 1285–1332: Exports

The text says "A module may export multiple interfaces." The
example shows `module MipsCore exports MipsDecode(W),
MipsExecute(W)`. Under the new model, multi-export means the
module in MipsCore.cast3 exports interfaces defined in their
own files (MipsDecode.cast3, MipsExecute.cast3).

**Add after the multi-export example:**
```
The exported interfaces must each be defined in their own
files (e.g., MipsDecode.cast3 and MipsExecute.cast3).  The
exporting module resides in its like-named file
(MipsCore.cast3).
```

### 5. Lines 1405–1442: Generics §Derived Interfaces

The example shows three derived interfaces (FastPipe,
DeepPipe, MinimalPipe) together. Under the new model, each
needs its own file.

**Add note:**
```
Each derived interface must reside in its own file named
after the derived interface: FastPipe.cast3, DeepPipe.cast3,
MinimalPipe.cast3.
```

**Restructure the example** to show them as separate files
with `// FastPipe.cast3` headers.

### 6. Lines 1476–1479: Modules and Parameters

"A module's parameters come from its like-named interface."

**Add:**
```
The module must reside in the same file as its like-named
interface, and the filename must match both.
```

### 7. Lines 329–345: Elaboration

The elaboration description doesn't mention file-based
import resolution.

**Add after line 345:**
```
Import resolution is file-based: \texttt{import Foo} causes
the elaborator to find and parse \texttt{Foo.cast3} on the
search path.  The search path is configured by the build
system (command-line flags or CM3 package dependencies).
```

### 8. Lines 1578–1590: Import Semantics

Line 1578 says "import X looks for a file named X.cast3"
which is correct, but the section should also specify:
- The file must contain `interface X` (name matching)
- Search path order: current package, then dependent packages
- Import triggers elaboration of the found file

**Expand the section** with these three points.

### 9. Lines 3273–3276: Grammar §Generics and Derived Interfaces

The grammar shows `<derived_intf>` syntax but doesn't
constrain it to be alone in a file.

**Add semantic note:**
```
A file containing a derived interface must contain only
that derived interface.
```

---

## COSMETIC (not wrong, could be clearer)

### 10. Lines 3030–3036: Subcells example

The subcells example uses `new(Stage(8).T(L, mid))` without
showing `import Stage;`.

**Add** `import Stage;` to the example context, or note
"(assuming `import Stage` is in scope)".

### 11. Lines 3050–3058: Subcells §Process Instantiation

**Add note:**
```
The module name in new(...) must refer to an imported
interface.
```

### 12. Lines 3629–3665: M3 Interoperability

The CrcUtils example is fine (one interface + one module in
one file). But the section should note that foreign
implementations need CM3 package integration.

**Add:**
```
The foreign implementation (M3 module, Scheme library, or
C source) must be available as a CM3 package that the build
manifest imports.
```

### 13. Lines 109–111: Heritage

**Add after "generics parameterize both":**
```
Unlike Modula-3, CAST-3 requires the filename to match the
interface name (Fetch.cast3 for interface Fetch).
```

### 14. Lines 1289–1311: Exports (SkidBuffer example)

The example references `Buffer` without noting it's defined
elsewhere.

**Add:**
```
(assuming Buffer.cast3 defines interface Buffer(W : nat))
```

---

## Summary

| Severity | Count |
|----------|-------|
| BREAKING | 3 |
| NEEDS UPDATE | 6 |
| COSMETIC | 5 |
| **Total** | **14** |
