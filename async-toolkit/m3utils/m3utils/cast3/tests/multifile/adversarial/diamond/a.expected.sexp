(cast3-file
  (interface "A"
    (import (ident "B"))
    (import (ident "C"))
    (type-def "Combined" (field-access (ident "B") "BT"))))
