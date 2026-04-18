(cast3-file
  (generic-interface "SemiParams" (params (param-nat "W") (param-nat "D") (param-interface "E"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))))))
