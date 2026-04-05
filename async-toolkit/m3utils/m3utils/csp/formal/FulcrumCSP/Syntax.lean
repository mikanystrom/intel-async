/-
Copyright (c) 2026 Intel Corporation. All rights reserved.
SPDX-License-Identifier: Apache-2.0

# Fulcrum CSP Abstract Syntax

Core abstract syntax for the Fulcrum CSP dialect of Martin's CHP.
Covers the semantic core needed for decomposition verification:
communication, sequential/parallel composition, guarded selection,
and repetition.  Mirrors the constructs in `cspgrammar/src/`.

The syntax is parameterized by a value type `V`, enabling both
concrete instantiation (for `native_decide` on control skeletons)
and parametric proofs (for arbitrary data widths).
-/

namespace FulcrumCSP

/-- Channel identifier. -/
abbrev ChanId := Nat

/-- Variable identifier. -/
abbrev VarId := Nat

/-- Binary operators on expressions. -/
inductive BinOp where
  | add | sub | mul | div | rem
  | eq | ne | lt | le | gt | ge
  | and | or | xor | shl | shr
  deriving DecidableEq, Repr, Inhabited

/-- Unary operators on expressions. -/
inductive UnOp where
  | neg | not
  deriving DecidableEq, Repr, Inhabited

/-- Expressions over values of type `V`. -/
inductive Expr (V : Type) where
  /-- Literal value. -/
  | lit (v : V)
  /-- Variable reference. -/
  | var (x : VarId)
  /-- Binary operation. -/
  | binOp (op : BinOp) (l r : Expr V)
  /-- Unary operation. -/
  | unOp (op : UnOp) (e : Expr V)
  /-- Probe: `#C` is true iff channel `C` can proceed without blocking.
      For an input port: true when data is available (buffer non-empty,
      or sender ready for rendezvous).  For an output port: true when
      the channel has room (buffer not full, or receiver ready).
      (Fulcrum CSP Reference Manual, §2.8.13.) -/
  | probe (c : ChanId)
  /-- Receive expression: `C?` blocks until a value arrives on channel
      `C`, then evaluates to that value.  Equivalent to `C?x; x` but
      usable inside expressions, e.g., `D!(A? * B?)`.
      (Fulcrum CSP Reference Manual, §2.8.14.) -/
  | recvExpr (c : ChanId)
  /-- Peek: like receive expression but does not consume the value
      from the channel.
      (Fulcrum CSP Reference Manual, §2.8.15.) -/
  | peek (c : ChanId)

/-- CSP statements over values of type `V`.

    Guarded commands are represented as `Expr V × Stmt V` pairs
    (guard, body) to avoid mutual recursion. -/
inductive Stmt (V : Type) where
  /-- No-op (terminated process fragment). -/
  | skip
  /-- Variable assignment: `x := e`. -/
  | assign (x : VarId) (e : Expr V)
  /-- Channel send: `C ! e`. -/
  | send (c : ChanId) (e : Expr V)
  /-- Channel receive: `C ? x`. -/
  | recv (c : ChanId) (x : VarId)
  /-- Sequential composition: `s₁ ; s₂`. -/
  | seq (s₁ s₂ : Stmt V)
  /-- Parallel composition: `s₁ , s₂`.
      Interleaving semantics with shared state within a process;
      channel synchronization is at the system level (product LTS). -/
  | par (s₁ s₂ : Stmt V)
  /-- Deterministic selection: `[ g₁ → s₁ [] g₂ → s₂ [] … ]`.
      Exactly one guard should be true (a static well-formedness property,
      not enforced by the semantics). -/
  | detSel (cmds : List (Expr V × Stmt V))
  /-- Nondeterministic selection: any enabled guard may fire. -/
  | nondetSel (cmds : List (Expr V × Stmt V))
  /-- Guarded repetition: `*[ g₁ → s₁ [] g₂ → s₂ [] … ]`.
      Repeats while at least one guard is true; terminates (deadlocks)
      when all guards are false. -/
  | loop (cmds : List (Expr V × Stmt V))

/-- Accessor: guard of a guarded command pair. -/
def guardOf {V : Type} (gc : Expr V × Stmt V) : Expr V := gc.1

/-- Accessor: body of a guarded command pair. -/
def bodyOf {V : Type} (gc : Expr V × Stmt V) : Stmt V := gc.2

-- Stmt.chans and Stmt.vars (syntactic variable/channel sets) are
-- defined in Phase 2 (Transform/Reorder.lean) where they are needed
-- for the non-interference side conditions of the reordering and
-- projection theorems.

end FulcrumCSP
