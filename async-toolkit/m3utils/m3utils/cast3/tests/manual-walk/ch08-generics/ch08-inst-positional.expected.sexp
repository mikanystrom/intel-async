(cast3-file
  (interface "Stage" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (derived-interface "Stage8" (instantiated-type (ident "Stage") (actuals (int-lit 8)))
))
