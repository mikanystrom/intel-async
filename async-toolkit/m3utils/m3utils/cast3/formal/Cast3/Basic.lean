/-
  Cast3.Basic — core identifier, direction, and encoding types
-/

namespace Cast3

abbrev ChanId   := String
abbrev VarId    := String
abbrev TypeId   := String
abbrev IntfId   := String
abbrev ModuleId := String

inductive Direction where
  | In
  | Out
  | InOut
  deriving Repr, BEq, Hashable, Inhabited

inductive EncodingStrategy where
  | Ord
  | OneHot
  | Gray
  | Explicit (mapping : List (String × Int))
  deriving Repr, BEq, Inhabited

end Cast3
