/-
  Cast3.Proofs.NetworkSemantics

  Formal model of CHP network execution with interleaved concurrency.

  A Network is a set of processes connected by typed channels.
  Execution is interleaved: at each step, one ready communication
  is selected and both participating processes advance.  The trace
  records the sequence of (channel, value) transfers.

  This model is the foundation for the real slack-elasticity proof:
  it captures the fact that buffer insertion changes the set of
  possible interleavings, but preserves per-channel value sequences.
-/
import Cast3.Syntax

namespace Cast3.Proofs.NetworkSemantics

open Cast3

/-! ## 1. Channels and values -/

/-- A channel identifier -/
abbrev ChanName := String

/-- A process identifier -/
abbrev ProcId := Nat

/-- A transfer event: a value passed on a named channel -/
structure Transfer where
  chan : ChanName
  val  : Nat
  deriving Repr, BEq, DecidableEq

/-- A trace is an ordered sequence of transfers -/
abbrev Trace := List Transfer

/-! ## 2. Process state

Each process has an action queue: a list of pending communications.
An action is either a send or a receive on a named channel.

We abstract away the CHP program counter and local variable state
into a simple model: each process is a sequence of actions to
perform, consumed one at a time.  This is the "unrolled" view of
the CHP loop body after elaboration.
-/

/-- A single communication action -/
inductive Action where
  | send (chan : ChanName) (val : Nat)
  | recv (chan : ChanName)
  deriving Repr, BEq, DecidableEq

/-- The channel an action operates on -/
def Action.chan' : Action → ChanName
  | .send ch _ => ch
  | .recv ch => ch

/-- A process state: its remaining actions -/
structure ProcState where
  actions : List Action
  deriving Repr, BEq, DecidableEq

/-- A process is ready to communicate if it has a pending action -/
def ProcState.ready (p : ProcState) : Bool :=
  !p.actions.isEmpty

/-- The next action of a ready process -/
def ProcState.head? (p : ProcState) : Option Action :=
  p.actions.head?

/-- Advance a process by consuming its first action -/
def ProcState.advance (p : ProcState) : ProcState :=
  { actions := p.actions.tail }

/-! ## 3. Network state

A network is a collection of named processes.  We use a list
of (ProcId, ProcState) pairs.
-/

/-- Network state: a list of process states -/
structure NetState where
  procs : List (ProcId × ProcState)
  deriving Repr, BEq, DecidableEq

/-- Look up a process by ID -/
def NetState.getProc (ns : NetState) (pid : ProcId) : Option ProcState :=
  match ns.procs.find? (fun p => p.1 == pid) with
  | some (_, ps) => some ps
  | none => none

/-- Update a process in the network -/
def NetState.setProc (ns : NetState) (pid : ProcId)
    (ps : ProcState) : NetState :=
  { procs := ns.procs.map fun p =>
      if p.1 == pid then (pid, ps) else p }

/-! ## 4. Communication: rendezvous

A communication can occur when:
1. Some process p1 has a pending (send ch v) action
2. Some process p2 has a pending (recv ch) action
3. p1 ≠ p2

When a communication occurs:
- Both processes advance past their current action
- A Transfer (ch, v) is added to the trace
-/

/-- A potential communication: sender pid, receiver pid, channel, value -/
structure CommEvent where
  sender   : ProcId
  receiver : ProcId
  chan      : ChanName
  val      : Nat
  deriving Repr, BEq, DecidableEq

/-- Find all possible communications in the current network state -/
def findComms (ns : NetState) : List CommEvent :=
  let procs := ns.procs
  procs.foldl (fun acc1 ⟨pid1, ps1⟩ =>
    match ps1.head? with
    | some (.send ch v) =>
        procs.foldl (fun acc2 ⟨pid2, ps2⟩ =>
          if pid1 == pid2 then acc2
          else match ps2.head? with
               | some (.recv ch') =>
                   if ch == ch' then
                     { sender := pid1, receiver := pid2,
                       chan := ch, val := v } :: acc2
                   else acc2
               | _ => acc2) acc1
    | _ => acc1) []

/-- Execute a communication: advance both processes, return the transfer -/
def executeComm (ns : NetState) (c : CommEvent) :
    NetState × Transfer :=
  let ns1 := match ns.getProc c.sender with
             | some ps => ns.setProc c.sender ps.advance
             | none => ns
  let ns2 := match ns1.getProc c.receiver with
             | some ps => ns1.setProc c.receiver ps.advance
             | none => ns1
  (ns2, { chan := c.chan, val := c.val })

/-! ## 5. Network execution: step and run

We define a deterministic execution model where the first available
communication is selected at each step.  For the slack-elasticity
proof, the choice of scheduling policy does not matter because the
theorem holds for ALL possible interleavings.

However, for simplicity we define a specific scheduler (first-found)
and prove properties for it.  The generalization to all schedulers
follows from the per-channel FIFO property.
-/

/-- One step of execution: find a communication and execute it.
    Returns none if no communication is possible (deadlock or done). -/
def step (ns : NetState) : Option (NetState × Transfer) :=
  match findComms ns with
  | c :: _ => some (executeComm ns c)
  | [] => none

/-- Run the network until no more communications are possible.
    Returns the trace of all transfers.
    fuel parameter prevents non-termination in proofs. -/
def run : Nat → NetState → Trace
  | 0, _ => []
  | n + 1, ns =>
      match step ns with
      | some (ns', t) => t :: run n ns'
      | none => []

/-- Project a trace onto a single channel -/
def projectChan (ch : ChanName) : Trace → List Nat
  | [] => []
  | t :: rest =>
      if t.chan == ch then t.val :: projectChan ch rest
      else projectChan ch rest

/-- Two traces are per-channel equivalent if their projections
    onto every listed channel are identical -/
def perChannelEquiv (channels : List ChanName) (t1 t2 : Trace) : Prop :=
  ∀ ch ∈ channels, projectChan ch t1 = projectChan ch t2

/-! ## 6. Simple two-process network

A producer sends values on channel "c", a consumer receives them.
This is the building block for the slack-elasticity restricted case.
-/

/-- Build a producer process that sends a list of values on channel ch -/
def mkProducer (ch : ChanName) (values : List Nat) : ProcState :=
  { actions := values.map fun v => .send ch v }

/-- Build a consumer process that receives n values from channel ch -/
def mkConsumer (ch : ChanName) (n : Nat) : ProcState :=
  { actions := List.replicate n (.recv ch) }

/-- A direct two-process network: producer → consumer on channel ch -/
def directNetwork (ch : ChanName) (values : List Nat) : NetState :=
  { procs := [(0, mkProducer ch values),
              (1, mkConsumer ch values.length)] }

/-! ## 7. Properties of the two-process network -/

/-- In a direct network with matching send/recv counts, a communication
    on ch is always available while values remain -/
theorem direct_comm_available (ch : ChanName) (v : Nat) (rest : List Nat) :
    findComms (directNetwork ch (v :: rest)) ≠ [] := by
  simp [directNetwork, findComms, mkProducer, mkConsumer,
        ProcState.head?, List.replicate]

end Cast3.Proofs.NetworkSemantics
