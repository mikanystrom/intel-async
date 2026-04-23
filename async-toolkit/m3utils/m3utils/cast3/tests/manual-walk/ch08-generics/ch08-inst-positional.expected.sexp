(cast3-file
  (generic-interface "Stage" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (interface-inst "Stage8" (instantiated-type (ident "Stage") (actuals (int-lit 8)))
))
