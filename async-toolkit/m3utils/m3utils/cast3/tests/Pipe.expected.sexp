(cast3-file
  (generic-interface "Pipe" (params (param-nat "W") (param-nat "depth"))
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f (id W) ()))
        (port "R" + (integer #f #f (id W) ())))))
  (interface-inst "Pipe8" (instantiated-type (id Pipe) (actuals 8 2))
))
