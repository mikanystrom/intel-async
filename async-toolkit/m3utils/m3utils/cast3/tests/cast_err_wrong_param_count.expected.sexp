(cast3-file
  (generic-interface "Buffer" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f (id W) ()))
        (port "R" + (integer #f #f (id W) ())))))
  (interface-inst "Bad" (instantiated-type (id Buffer) (actuals 8 16))
))
