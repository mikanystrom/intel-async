(cast3-file
  (generic-interface "Buf" (params (param-nat "W") (param-nat "D"))
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f (id W) ()))
        (port "R" + (integer #f #f (id W) ())))))
  (interface-inst "Buf8x4" (instantiated-type (id Buf) (actuals 8 4))
))
