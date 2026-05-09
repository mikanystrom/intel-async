(cast3-file
  (generic-interface "Inner" (params (param-nat W))
    (type-opaque T (process-type
        (port L - (integer #f #f (id W) ()))
        (port R + (integer #f #f (id W) ())))))
  (generic-interface "Outer" (params (param-nat W) (param-interface B))
    (type-opaque T (process-type)))
  (interface-inst "Concrete" (instantiated-type (id Outer) (actuals 8 (apply (id Inner) 8)))
))
