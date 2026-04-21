(cast3-file
  (interface "Inner" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (interface "Middle" (params (param-nat "W") (param-nat "K"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (interface "Outer" (params (param-nat "W") (param-nat "K") (param-nat "D"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (derived-interface "Inner8" (instantiated-type (ident "Inner") (actuals (int-lit 8)))
)
  (derived-interface "Middle8_1" (instantiated-type (ident "Middle") (actuals (int-lit 8) (int-lit 1)))
)
  (derived-interface "Outer8_1_4" (instantiated-type (ident "Outer") (actuals (int-lit 8) (int-lit 1) (int-lit 4)))
))
