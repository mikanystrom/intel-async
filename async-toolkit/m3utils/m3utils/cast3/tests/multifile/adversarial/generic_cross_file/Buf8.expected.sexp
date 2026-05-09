(cast3-file
  (interface-inst "Buf8" (instantiated-type (id GenBuffer) (actuals 8))
)
  (interface-inst "Buf16" (instantiated-type (id GenBuffer) (actuals 16))
)
  (interface "GenUser"
    (import (id Buf8))
    (import (id Buf16))
    (type-def T8 (member-access (id Buf8) T))
    (type-def T16 (member-access (id Buf16) T))))
