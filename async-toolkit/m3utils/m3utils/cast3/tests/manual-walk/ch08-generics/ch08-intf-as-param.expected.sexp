(cast3-file
  (generic-interface "Elem" (params (param-nat "W"))
    (type-def "T" (bits-type (ident "W"))))
  (generic-interface "TypedBuf" (params (param-interface "E"))
    (type-opaque "T" (process-type
        (port "L" - (field-access (ident "E") "T"))
        (port "R" + (field-access (ident "E") "T"))))))
