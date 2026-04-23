(cast3-file
  (generic-interface "Stage" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (interface-inst "Stage16" (instantiated-type (ident "Stage") (actuals (named-actual "W" (int-lit 16))))
))
