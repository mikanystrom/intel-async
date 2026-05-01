(cast3-file
  (generic-interface "Pair" (params (param-nat "W") (param-nat "D"))
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f (id W) ()))
        (port "R" + (integer #f #f (id D) ())))))
  (interface-inst "WrongCount" (instantiated-type (id Pair) (actuals 8))
))
