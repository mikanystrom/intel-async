(cast3-file
  (generic-interface "G" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (interface-inst "G8" (instantiated-type (ident "G") (actuals (int-lit 8)))
)
  (interface-inst "G16" (instantiated-type (ident "G") (actuals (int-lit 16)))
)
  (interface-inst "G32" (instantiated-type (ident "G") (actuals (int-lit 32)))
))
