(cast3-file
  (interface "Level3"
    (import (ident "Level2"))
    (type-def "T" (field-access (ident "Level2") "T"))
    (const-def "VAL" (add (field-access (ident "Level2") "VAL") (int-lit 1)))))
