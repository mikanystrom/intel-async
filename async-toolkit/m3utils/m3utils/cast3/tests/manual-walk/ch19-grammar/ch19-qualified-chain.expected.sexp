(cast3-file
  (interface "A"
    (type-def "T" (bits-type (int-lit 8))))
  (interface "B"
    (import (ident "A"))
    (type-def "S" (field-access (ident "A") "T"))))
