(cast3-file
  (interface "G" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W"))))))
  (interface "Outer" (params (param-nat "W") (param-interface "B"))
    (type-opaque "T" (process-type)))
  (derived-interface "C" (instantiated-type (ident "Outer") (actuals (int-lit 8) (call "G" (int-lit 16))))
))
