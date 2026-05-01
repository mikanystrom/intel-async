(cast3-file
  (generic-interface "BadGen" (params (param-nat "W") (param-nat "W"))
    (type-opaque "T" (process-type
        (port "D" - (integer #f #f (id W) ()))))))
