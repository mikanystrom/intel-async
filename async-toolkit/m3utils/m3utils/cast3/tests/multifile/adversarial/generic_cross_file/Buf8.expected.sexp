(cast3-file
  (interface-inst "Buf8" (instantiated-type (ident "GenBuffer") (actuals (int-lit 8)))
)
  (interface-inst "Buf16" (instantiated-type (ident "GenBuffer") (actuals (int-lit 16)))
)
  (interface "GenUser"
    (import (ident "Buf8"))
    (import (ident "Buf16"))
    (type-def "T8" (field-access (ident "Buf8") "T"))
    (type-def "T16" (field-access (ident "Buf16") "T"))))
