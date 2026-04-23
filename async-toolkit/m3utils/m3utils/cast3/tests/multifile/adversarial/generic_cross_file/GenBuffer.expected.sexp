(cast3-file
  (generic-interface "GenBuffer" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "In" - (bits-type (ident "W")))
        (port "Out" + (bits-type (ident "W")))))))
