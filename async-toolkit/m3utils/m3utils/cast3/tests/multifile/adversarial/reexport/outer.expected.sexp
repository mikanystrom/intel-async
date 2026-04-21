(cast3-file
  (interface "Outer"
    (import (ident "Middle"))
    (type-def "MyWord" (field-access (ident "Middle") "word"))
    (const-def "MySize" (field-access (ident "Middle") "SIZE"))))
