(cast3-file
  (interface "Types"
    (type-def "word" (bits-type (int-lit 32)))
    (const-def "W" (int-lit 32)))
  (interface "User"
    (from-import "Types" "word")
    (type-opaque "T" (process-type
        (port "In" - (named-type "word"))
        (port "Out" + (named-type "word"))))))
