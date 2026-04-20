(cast3-file
  (interface "Lib"
    (const-def "VAL" (int-lit 42))
    (type-def "word" (bits-type (int-lit 32))))
  (interface "User"
    (from-import (ident "Lib") "VAL")
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8)))))))
