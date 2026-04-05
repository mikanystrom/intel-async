/-
Copyright (c) 2026 Intel Corporation. All rights reserved.
SPDX-License-Identifier: Apache-2.0

# Labelled Transition Systems

LTS type and CSP parallel composition (product LTS) with slack channels.

The per-process LTS is extracted from the small-step semantics.
The product LTS implements CSP parallel composition with FIFO
channel buffers following the Fulcrum CSP Reference Manual, §2.6.10:

  Communications actions on the two ports of a channel are synchronized.
  Call the number of send actions that have been completed on a channel
  cS and the number of receive actions on that channel cR. [...] The
  slack Σ of the channel is the limit on this difference, so that:
      0 ≤ cS − cR ≤ Σ

Slack-zero (Σ = 0) is strict rendezvous: sender and receiver must
synchronize simultaneously.  Slack > 0 allows the sender to get
ahead by up to Σ values, buffered in FIFO order.
-/

import FulcrumCSP.Semantics

namespace FulcrumCSP

/-! ## LTS definition -/

/-- A labelled transition system with states of type `S` and
    actions carrying values of type `V`. -/
structure LTS (S : Type) (V : Type) where
  /-- Initial state. -/
  init : S
  /-- Transition relation: `step s a s'` means state `s` can
      transition to `s'` via action `a`. -/
  step : S → Action V → S → Prop

/-- The LTS induced by a CSP process under the small-step semantics.
    The initial store maps all variables to `default`.
    The probe environment `pe` supplies channel readiness information;
    at the system level this is derived from channel buffer state. -/
def processLTS {V : Type} [CspVal V] [Inhabited V]
    (prog : Stmt V) (pe : ProbeEnv) : LTS (Config V) V where
  init := (prog, fun _ => default)
  step := fun c a c' => Step pe c a c'

/-! ## Channel topology and buffers -/

/-- Channel topology: maps shared channel IDs to their slack (Σ).
    `none` means the channel is external (not shared between the
    composed processes).
    (Fulcrum CSP Reference Manual, §2.6.10.) -/
def Topology := ChanId → Option Nat

/-- Per-channel FIFO buffer state.
    `bufs c` is the queue of values in transit on channel `c`. -/
def ChanBufs (V : Type) := ChanId → List V

/-- All channel buffers initially empty. -/
def ChanBufs.empty {V : Type} : ChanBufs V := fun _ => []

/-- Update the buffer for a single channel. -/
def ChanBufs.set {V : Type} (bufs : ChanBufs V) (c : ChanId)
    (q : List V) : ChanBufs V :=
  fun c' => if c' = c then q else bufs c'

/-! ## Product LTS (CSP parallel composition with slack) -/

/-- Product LTS state: per-process states plus channel buffers. -/
abbrev ProductState (S₁ S₂ V : Type) := S₁ × S₂ × ChanBufs V

/-- Product LTS transition: CSP parallel composition of two LTSs
    with FIFO channel buffers.

    Rules (following Fulcrum CSP Reference Manual, §2.6.10):
    - τ steps from either side interleave freely.
    - **Slack-zero rendezvous** (Σ = 0): sender and receiver must
      synchronize simultaneously; the value passes directly.
    - **Buffered send** (Σ > 0): if the buffer has room
      (length < Σ), the sender enqueues the value and proceeds.
    - **Buffered receive**: if the buffer is non-empty, the
      receiver dequeues the head value (FIFO) and proceeds.
    - Actions on external channels pass through. -/
inductive ProductStep {S₁ S₂ V : Type}
    (l₁ : LTS S₁ V) (l₂ : LTS S₂ V) (topo : Topology) :
    ProductState S₁ S₂ V → Action V → ProductState S₁ S₂ V → Prop where

  -- ── Internal steps (interleaving) ──

  /-- Left process takes an internal step. -/
  | tauLeft {s₁ s₁' : S₁} {s₂ : S₂} {bufs : ChanBufs V} :
      l₁.step s₁ .tau s₁' →
      ProductStep l₁ l₂ topo (s₁, s₂, bufs) .tau (s₁', s₂, bufs)

  /-- Right process takes an internal step. -/
  | tauRight {s₁ : S₁} {s₂ s₂' : S₂} {bufs : ChanBufs V} :
      l₂.step s₂ .tau s₂' →
      ProductStep l₁ l₂ topo (s₁, s₂, bufs) .tau (s₁, s₂', bufs)

  -- ── Slack-zero rendezvous (Σ = 0) ──

  /-- Left sends, right receives on a slack-zero channel.
      Value passes directly; buffer stays empty. -/
  | rendezvousLR {s₁ s₁' : S₁} {s₂ s₂' : S₂} {bufs : ChanBufs V}
      {c : ChanId} {v : V} :
      topo c = some 0 →
      l₁.step s₁ (.send c v) s₁' →
      l₂.step s₂ (.recv c v) s₂' →
      ProductStep l₁ l₂ topo (s₁, s₂, bufs) .tau (s₁', s₂', bufs)

  /-- Right sends, left receives on a slack-zero channel. -/
  | rendezvousRL {s₁ s₁' : S₁} {s₂ s₂' : S₂} {bufs : ChanBufs V}
      {c : ChanId} {v : V} :
      topo c = some 0 →
      l₂.step s₂ (.send c v) s₂' →
      l₁.step s₁ (.recv c v) s₁' →
      ProductStep l₁ l₂ topo (s₁, s₂, bufs) .tau (s₁', s₂', bufs)

  -- ── Buffered send (Σ > 0, buffer has room) ──

  /-- Left sends on a buffered channel; value enqueued (FIFO). -/
  | bufSendLeft {s₁ s₁' : S₁} {s₂ : S₂} {bufs : ChanBufs V}
      {c : ChanId} {v : V} {n : Nat} :
      topo c = some (n + 1) →
      (bufs c).length < n + 1 →
      l₁.step s₁ (.send c v) s₁' →
      ProductStep l₁ l₂ topo (s₁, s₂, bufs) .tau
        (s₁', s₂, bufs.set c (bufs c ++ [v]))

  /-- Right sends on a buffered channel; value enqueued (FIFO). -/
  | bufSendRight {s₁ : S₁} {s₂ s₂' : S₂} {bufs : ChanBufs V}
      {c : ChanId} {v : V} {n : Nat} :
      topo c = some (n + 1) →
      (bufs c).length < n + 1 →
      l₂.step s₂ (.send c v) s₂' →
      ProductStep l₁ l₂ topo (s₁, s₂, bufs) .tau
        (s₁, s₂', bufs.set c (bufs c ++ [v]))

  -- ── Buffered receive (buffer non-empty) ──

  /-- Left receives from a buffered channel; head value dequeued. -/
  | bufRecvLeft {s₁ s₁' : S₁} {s₂ : S₂} {bufs : ChanBufs V}
      {c : ChanId} {v : V} {vs : List V} :
      topo c = some _ →
      bufs c = v :: vs →
      l₁.step s₁ (.recv c v) s₁' →
      ProductStep l₁ l₂ topo (s₁, s₂, bufs) .tau
        (s₁', s₂, bufs.set c vs)

  /-- Right receives from a buffered channel; head value dequeued. -/
  | bufRecvRight {s₁ : S₁} {s₂ s₂' : S₂} {bufs : ChanBufs V}
      {c : ChanId} {v : V} {vs : List V} :
      topo c = some _ →
      bufs c = v :: vs →
      l₂.step s₂ (.recv c v) s₂' →
      ProductStep l₁ l₂ topo (s₁, s₂, bufs) .tau
        (s₁, s₂', bufs.set c vs)

  -- ── External channels (not shared) ──

  /-- Left sends on an external channel. -/
  | extSendLeft {s₁ s₁' : S₁} {s₂ : S₂} {bufs : ChanBufs V}
      {c : ChanId} {v : V} :
      topo c = none →
      l₁.step s₁ (.send c v) s₁' →
      ProductStep l₁ l₂ topo (s₁, s₂, bufs) (.send c v) (s₁', s₂, bufs)

  /-- Right sends on an external channel. -/
  | extSendRight {s₁ : S₁} {s₂ s₂' : S₂} {bufs : ChanBufs V}
      {c : ChanId} {v : V} :
      topo c = none →
      l₂.step s₂ (.send c v) s₂' →
      ProductStep l₁ l₂ topo (s₁, s₂, bufs) (.send c v) (s₁, s₂', bufs)

  /-- Left receives on an external channel. -/
  | extRecvLeft {s₁ s₁' : S₁} {s₂ : S₂} {bufs : ChanBufs V}
      {c : ChanId} {v : V} :
      topo c = none →
      l₁.step s₁ (.recv c v) s₁' →
      ProductStep l₁ l₂ topo (s₁, s₂, bufs) (.recv c v) (s₁', s₂, bufs)

  /-- Right receives on an external channel. -/
  | extRecvRight {s₁ : S₁} {s₂ s₂' : S₂} {bufs : ChanBufs V}
      {c : ChanId} {v : V} :
      topo c = none →
      l₂.step s₂ (.recv c v) s₂' →
      ProductStep l₁ l₂ topo (s₁, s₂, bufs) (.recv c v) (s₁, s₂', bufs)

/-- CSP parallel composition of two LTSs with channel topology.
    `initBufs` specifies initial channel contents (tokens for pipeline
    initialization).  Use `ChanBufs.empty` for no initial tokens. -/
def LTS.par {S₁ S₂ V : Type} (l₁ : LTS S₁ V) (l₂ : LTS S₂ V)
    (topo : Topology) (initBufs : ChanBufs V := ChanBufs.empty) :
    LTS (ProductState S₁ S₂ V) V where
  init := (l₁.init, l₂.init, initBufs)
  step := ProductStep l₁ l₂ topo

/-! ## Deadlock -/

/-- A state is a deadlock state if it has no outgoing transitions. -/
def LTS.isDeadlock {S V : Type} (lts : LTS S V) (s : S) : Prop :=
  ∀ (a : Action V) (s' : S), ¬lts.step s a s'

-- N-ary parallel composition: build system LTS by iterated `LTS.par`.
-- The `.sys` file topology maps to a sequence of binary compositions,
-- each adding one process and its shared channels.

end FulcrumCSP
