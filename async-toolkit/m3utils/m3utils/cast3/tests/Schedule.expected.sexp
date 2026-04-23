(cast3-file
  (generic-interface "Schedule" (params (param-nat "N") (param-nat "W"))
    (type-def "word" (bits-type (ident "W")))
    (type-def "table" (array-type (subrange-type (int-lit 0) (sub (ident "N") (int-lit 1))) (ident "word")))
    (const-def "SIZE" (ident "N"))
    (type-opaque "T" (process-type
        (port "In" - (ident "table"))
        (port "Out" + (ident "word"))))))
