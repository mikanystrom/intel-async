(cast3-file
  (generic-interface "Link" (params (param-nat "W") (param-nat "D"))
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f (id W) ()))
        (port "R" + (integer #f #f (id W) ())))))
  (interface-inst "Link8x4" (instantiated-type (id Link) (actuals 8 4))
))
