(cast3-file
  (interface "Level1"
    (import (ident "Level0"))
    (type-def "T" (field-access (ident "Level0") "T"))
    (const-def "VAL" (add (field-access (ident "Level0") "VAL") (int-lit 1)))))
