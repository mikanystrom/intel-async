(cast3-file
  (interface "NamedType"
    (type-def "word" (bits-type (int-lit 32)))
    (type-opaque "T" (process-type
        (port "L" - (ident "word"))
        (port "R" + (ident "word"))))))
