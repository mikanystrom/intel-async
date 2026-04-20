(cast3-file
  (interface "ParamIntf" (params (param-interface "Types"))
    (type-opaque "T" (process-type
        (port "L" - (field-access (ident "Types") "T"))
        (port "R" + (field-access (ident "Types") "T"))))))
