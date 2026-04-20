(cast3-file
  (interface "QualifiedTypeLib"
    (type-def "word" (bits-type (int-lit 32))))
  (interface "QualifiedTypeUser"
    (import (ident "QualifiedTypeLib"))
    (type-opaque "T" (process-type
        (port "L" - (field-access (ident "QualifiedTypeLib") "word"))
        (port "R" + (field-access (ident "QualifiedTypeLib") "word"))))))
