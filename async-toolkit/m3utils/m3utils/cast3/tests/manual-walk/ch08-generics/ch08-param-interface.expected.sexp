(cast3-file
  (generic-interface "ParamIntf" (params (param-interface "Types"))
    (type-opaque "T" (process-type
        (port "L" - (qualified-type "Types" "T"))
        (port "R" + (qualified-type "Types" "T"))))))
