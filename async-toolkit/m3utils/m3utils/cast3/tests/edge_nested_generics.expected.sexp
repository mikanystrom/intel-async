(cast3-file
  (generic-interface "Inner" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (generic-interface "Middle" (params (param-nat "W") (param-nat "K"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (generic-interface "Outer" (params (param-nat "W") (param-nat "K") (param-nat "D"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (interface-inst "Inner8" (instantiated-type (ident "Inner") (actuals (int-lit 8)))
)
  (interface-inst "Middle8_1" (instantiated-type (ident "Middle") (actuals (int-lit 8) (int-lit 1)))
)
  (interface-inst "Outer8_1_4" (instantiated-type (ident "Outer") (actuals (int-lit 8) (int-lit 1) (int-lit 4)))
))
