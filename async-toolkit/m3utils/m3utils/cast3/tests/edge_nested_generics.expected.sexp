(cast3-file
  (generic-interface "Inner" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f (id W) ()))
        (port "R" + (integer #f #f (id W) ())))))
  (generic-interface "Middle" (params (param-nat "W") (param-nat "K"))
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f (id W) ()))
        (port "R" + (integer #f #f (id W) ())))))
  (generic-interface "Outer" (params (param-nat "W") (param-nat "K") (param-nat "D"))
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f (id W) ()))
        (port "R" + (integer #f #f (id W) ())))))
  (interface-inst "Inner8" (instantiated-type (id Inner) (actuals 8))
)
  (interface-inst "Middle8_1" (instantiated-type (id Middle) (actuals 8 1))
)
  (interface-inst "Outer8_1_4" (instantiated-type (id Outer) (actuals 8 1 4))
))
