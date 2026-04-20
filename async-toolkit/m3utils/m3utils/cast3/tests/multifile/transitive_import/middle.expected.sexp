(cast3-file
  (interface "Middle"
    (import (ident "Base"))
    (type-def "pair" (record-type
        (field "a" (field-access (ident "Base") "value"))
        (field "b" (field-access (ident "Base") "value"))))))
