(cast3-file
  (interface "Types"
    (type-def "word" (bits-type (int-lit 32)))
    (const-def "W" (int-lit 32)))
  (interface "UseImportAs"
    (import-as (ident "Types") "T")
    (type-opaque "MyProc" (process-type
        (port "L" - (field-access (ident "T") "word"))
        (port "R" + (field-access (ident "T") "word")))))
  (interface "UseFromImport"
    (from-import (ident "Types") "word")
    (from-import (ident "Types") (as "W" "WIDTH"))
    (type-opaque "MyProc" (process-type
        (port "L" - (ident "word"))
        (port "R" + (ident "word"))))))
