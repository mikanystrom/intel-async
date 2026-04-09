/-
  Cast3.RTL — RTL state-machine model for synthesized SystemVerilog

  This module defines the types used to represent an RTL module
  extracted from SystemVerilog.  The model captures:
  - Port declarations with widths and directions
  - A finite state type (the FSM state enum)
  - Register declarations (local variables)
  - The combinational next-state/output function
  - The sequential register update (always_ff)
  - The reset state

  This representation is the target of extract-sv-lean.scm, which
  reads svfe's S-expression output and emits Lean definitions using
  these types.
-/
import Cast3.Basic

namespace Cast3.RTL

/-! ## Bit vectors -/

-- For now, we model bit vectors as natural numbers.
-- A more precise model would use `BitVec n`.
abbrev BV := Nat

/-! ## Port declarations -/

inductive PortDir where
  | input
  | output
  deriving Repr, BEq, Inhabited

structure Port where
  name : String
  dir  : PortDir
  width : Nat
  deriving Repr, BEq, Inhabited

/-! ## Register declarations -/

structure RegDecl where
  name  : String
  width : Nat
  deriving Repr, BEq, Inhabited

/-! ## FSM state -/

structure StateEnum where
  name   : String
  states : List String
  deriving Repr, BEq, Inhabited

/-! ## Handshake signals per elastic channel -/

/-- An elastic channel groups valid, ready, and data signals -/
structure ElasticPort where
  name      : String
  dir       : PortDir     -- input or output (from module's perspective)
  dataWidth : Nat
  deriving Repr, BEq, Inhabited

/-! ## RTL Module -/

/-- A synthesized RTL module with elastic handshake ports -/
structure RTLModule where
  name       : String
  ports      : List ElasticPort
  stateEnum  : StateEnum
  registers  : List RegDecl
  initState  : String
  initRegs   : List (String × BV)  -- (register name, reset value)
  deriving Repr, Inhabited

/-! ## FSM transition model -/

/-- The state of all registers at a given time -/
structure RegState where
  fsm  : String          -- current FSM state name
  regs : List (String × BV)  -- (name, value) for each register
  deriving Repr, BEq, Inhabited

/-- Input signals to the module (from external world) -/
structure InputSignals where
  ports : List (String × Bool × BV)  -- (port_name, valid, data) for inputs
                                      -- (port_name, ready, 0) for output-ready
  deriving Repr, Inhabited

/-- Output signals from the module -/
structure OutputSignals where
  ports : List (String × Bool × BV)  -- (port_name, valid, data) for outputs
                                      -- (port_name, ready, 0) for input-ready
  deriving Repr, Inhabited

/-- A single FSM step: given current state and inputs, produce
    next state and outputs -/
structure FSMStep where
  nextState : RegState
  outputs   : OutputSignals
  deriving Repr, Inhabited

/-- An RTL behavior is a function from (current state, inputs) to
    (next state, outputs) -/
def RTLBehavior := RegState → InputSignals → FSMStep

/-! ## Hierarchical composition -/

/-- A subcell instance in a hierarchical module -/
structure SubcellInstance where
  instanceName : String     -- instance name (e.g., "s0")
  moduleName   : String     -- type of module (e.g., "Stage")
  portBindings : List (String × String)  -- (subcell_port, wire_name)
  deriving Repr, BEq, Inhabited

/-- An internal wire connecting subcells -/
structure InternalWire where
  name      : String
  dataWidth : Nat
  deriving Repr, BEq, Inhabited

/-- A hierarchical module composed of subcell instances -/
structure HierarchicalModule where
  name       : String
  ports      : List ElasticPort        -- external elastic ports
  wires      : List InternalWire       -- internal channel wires
  subcells   : List SubcellInstance     -- module instantiations
  deriving Repr, Inhabited

end Cast3.RTL
