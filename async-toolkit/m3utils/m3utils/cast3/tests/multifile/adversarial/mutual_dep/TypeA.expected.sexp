(cast3-file
  (interface "TypeA"
    (import (ident "TypeB"))
    (type-def "TA" (field-access (ident "TypeB") "TB"))))
