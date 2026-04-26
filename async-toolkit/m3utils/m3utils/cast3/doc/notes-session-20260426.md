# Session Notes — April 26, 2026

(Notes only — no action taken)

## Open Issues

1. The minimips .cast3 source files are symlinked from src/ to
   the parent directory. They should live directly in src/, not
   be symlinks to .. — the source belongs in the source directory.

2. Generated/derived files (UInt*.i3, UInt*.m3, CspDebug.i3,
   m3__*.m3, m3__*.i3, topology .m3, int-types.mk) appear in
   src/ during the build. They should go in the derived directory
   (ARM64_DARWIN/) not src/. The cast3.tmpl quake functions need
   to use derived_interface/derived_implementation so CM3 puts
   generated files in the build directory.

3. Create runtime directories for scratch work: building hex
   files from ELF, place to run sim commands, dump log files,
   etc. Separate from src/ and the build directory. Something
   like cast3/designs/minimips/run/ or similar.

4. Need clean end-to-end instructions: how to build a C program
   for MipsSeq (cross-compile with clang, link with crt0/syscalls,
   convert ELF to hex), how the program signals halt ($v0=10,
   SYSCALL → blocks on RESET), and a complete worked example
   from .c source to sim output. Should be a README or a section
   in the build system doc.

   Proposal for a minimal ANSI C environment (stdio.h, stdlib.h,
   printf, exit): see cast3/doc/ansi-c-environment.md.

5. The interpreter doesn't support readHexInts. The new MipsSeq
   uses readHexInts in init to load program.hex into internal
   imem. This means the interpreter can't run the new MipsSeq.
   The acceptance test suite needs adaptation for the new
   RESET-based interface (no more LoadAddr/LoadData ports).

   A. Task: search for ALL deltas between interpreter and
      compiler support. Inventory every facility (built-ins,
      intrinsics, type operations, communication primitives,
      readHexInts, print, pack/unpack, record constructors,
      array constructors, etc.) and report support status in
      both the interpreter (interp.scm) and the compiler
      (cspc/codegen-m3). Generate a comprehensive report.
      For each delta: lay out a method for closing it, or
      determine that it's an acceptable delta (with justification).
      Goal: identical behavior in both compiled and interpreted
      environments.

   B. Definitely add readHexInts to the interpreter. This is
      a concrete, immediate task — the interpreter needs it
      to run the new MipsSeq.

6. Interpreter performance: replace alist environment with hash
   tables. See cast3/doc/task-interp-hashtable-env.md for the
   full task spec. Background: cast3/doc/interp-performance-report.tex.

7. Audit all `*[ [ g -> S ] ]` in design files. 18 instances
   across bundler, uart, gcd, gcd_levels, minimips/levels,
   Loader, REFERENCE_GENERICS. Most of these are while-loops
   that should be `*[ g -> S ]` (exit when guard false), NOT
   `*[ [ g -> S ] ]` (block/deadlock when guard false).

   BUT: some processes ARE meant to be reactive (server loops
   that wait for input). The agent MUST read each process and
   understand the intent before changing anything. For each
   instance, determine:
   - Is the guard a termination condition (counter reaches limit,
     flag goes false)? → while-loop, fix to `*[ g -> S ]`.
   - Is the guard waiting for an external event that will
     eventually arrive? → reactive process, leave as-is.
   Document the decision for each instance in the commit message.

8. Lean extraction doc (cast3-lean-extraction.tex) only covers
   CHP-3 behavioral extraction. Needs a major update to cover
   CAST-3 structural extraction: generics, parameterized modules,
   instantiation, topology/wiring. The point: extract
   ArithOps(N) as a Lean parameterized definition, prove once
   for all N, get ArithOps(32) by instantiation. Without this,
   extraction only handles concrete designs and misses the whole
   value of the CAST-3 module system.

9. Investigate 5 cspc regression failures. Appeared during the
   type inference fix (default-type-for-polymorphic in type.scm).
   Claimed to be pre-existing (stale build) but never conclusively
   verified. Run the cspc test suite from a clean build and
   determine: are these real regressions from the type.scm change,
   or pre-existing failures? If regressions, fix them. If
   pre-existing, document what they are and file as known issues.

10. Interpreter cross-module procedure calls. The interpreter
    loads one .cast3 file at a time. When MipsSeq calls procedures
    from MipsExecute (e.g., decode_and_execute), it fails with
    "Undefined procedure" because imported modules' procedures
    are not registered in *proc-table*. Fix: load and elaborate
    imported modules before running the main process, using the
    same search path mechanism as cast3c.
