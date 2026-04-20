(cast3-file
  (interface "Inner" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (interface "Outer" (params (param-nat "W") (param-interface "B"))
    (type-opaque "T" (process-type)))
  (derived-interface "Concrete" (instantiated-type (ident "Outer") (actuals (int-lit 8) (call "Inner" (int-lit 8))))
))
