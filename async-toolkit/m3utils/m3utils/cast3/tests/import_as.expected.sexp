(cast3-file
  (interface "Types"
    (type-def "word" (bits-type (int-lit 32)))
    (const-def "W" (int-lit 32)))
  (interface "UseImportAs"
    (import-as "Types" "T")
    (type-opaque "MyProc" (process-type
        (port "L" - (qualified-type "T" "word"))
        (port "R" + (qualified-type "T" "word")))))
  (interface "UseFromImport"
    (from-import "Types" "word")
    (from-import "Types" (as "W" "WIDTH"))
    (type-opaque "MyProc" (process-type
        (port "L" - (named-type "word"))
        (port "R" + (named-type "word"))))))
