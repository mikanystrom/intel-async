(cast3-file
  (interface "Level4"
    (import (ident "Level3"))
    (type-def "T" (field-access (ident "Level3") "T"))
    (const-def "VAL" (add (field-access (ident "Level3") "VAL") (int-lit 1)))))
