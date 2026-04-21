(cast3-file
  (interface "Level2"
    (import (ident "Level1"))
    (type-def "T" (field-access (ident "Level1") "T"))
    (const-def "VAL" (add (field-access (ident "Level1") "VAL") (int-lit 1)))))
