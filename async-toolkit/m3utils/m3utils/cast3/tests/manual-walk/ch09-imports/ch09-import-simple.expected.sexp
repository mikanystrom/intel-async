(cast3-file
  (interface "Lib"
    (const-def "VAL" (int-lit 42)))
  (interface "User"
    (import (ident "Lib"))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8)))))))
