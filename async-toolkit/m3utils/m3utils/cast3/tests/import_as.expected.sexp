(cast3-file
  (interface "Types"
    (type-def "word" (bits-type (int-lit 32)))
    (const-def "W" (int-lit 32)))
  (interface "UseImportAs"
    (import-as (ident "Types") "T")
    (type-opaque "MyProc" (process-type
        (port "L" - (qualified-type "T" "word"))
        (port "R" + (qualified-type "T" "word")))))
  (interface "UseFromImport"
    (from-import (ident "Types") "word")
    (from-import (ident "Types") (as "W" "WIDTH"))
    (type-opaque "MyProc" (process-type
        (port "L" - (named-type "word"))
        (port "R" + (named-type "word"))))))
