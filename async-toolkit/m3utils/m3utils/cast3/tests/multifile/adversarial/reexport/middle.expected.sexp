(cast3-file
  (interface "Middle"
    (import (ident "Inner"))
    (type-def "word" (field-access (ident "Inner") "word"))
    (const-def "SIZE" (field-access (ident "Inner") "SIZE"))))
