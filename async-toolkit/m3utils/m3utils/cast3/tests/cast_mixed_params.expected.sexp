(cast3-file
  (generic-interface "Cell" (params (param-nat "W") (param-nat "D"))
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f (id W) ()))
        (port "R" + (integer #f #f (id W) ())))))
  (interface-inst "Cell8x4" (instantiated-type (id Cell) (actuals 8 4))
))
