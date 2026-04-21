(cast3-file
  (interface "Types"
    (type-def "word" (bits-type (int-lit 32))))
  (interface "User"
    (import (ident "Types"))
    (type-opaque "T" (process-type
        (port "L" - (field-access (ident "Types") "word"))))))
