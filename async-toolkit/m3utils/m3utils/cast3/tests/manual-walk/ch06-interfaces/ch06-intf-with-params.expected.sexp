(cast3-file
  (interface "ParamIntf" (params (param-nat "W") (param-interface "E"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))))))
