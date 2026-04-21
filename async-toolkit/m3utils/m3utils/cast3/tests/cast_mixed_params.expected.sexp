(cast3-file
  (interface "Cell" (params (param-nat "W") (param-nat "D"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (derived-interface "Cell8x4" (instantiated-type (ident "Cell") (actuals (int-lit 8) (int-lit 4)))
))
