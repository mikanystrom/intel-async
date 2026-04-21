(cast3-file
  (interface "Stage" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (derived-interface "Stage16" (instantiated-type (ident "Stage") (actuals (named-actual "W" (int-lit 16))))
))
