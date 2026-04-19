(cast3-file
  (interface "NamedType"
    (type-def "word" (bits-type (int-lit 32)))
    (type-opaque "T" (process-type
        (port "L" - (named-type "word"))
        (port "R" + (named-type "word"))))))
