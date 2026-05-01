(cast3-file
  (interface "Types"
    (type-def "word" (integer #f #f 32 ()))
    (const-def "W" 32))
  (interface "UseImportAs"
    (import-as (id Types) "T")
    (type-opaque "MyProc" (process-type
        (port "L" - (member-access (id T) word))
        (port "R" + (member-access (id T) word)))))
  (interface "UseFromImport"
    (from-import (id Types) "word")
    (from-import (id Types) (as "W" "WIDTH"))
    (type-opaque "MyProc" (process-type
        (port "L" - (id word))
        (port "R" + (id word))))))
