(cast3-file
  (interface "G" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (derived-interface "G8" (instantiated-type (ident "G") (actuals (int-lit 8)))
)
  (derived-interface "G16" (instantiated-type (ident "G") (actuals (int-lit 16)))
)
  (derived-interface "G32" (instantiated-type (ident "G") (actuals (int-lit 32)))
))
