(cast3-file
  (generic-interface "G" (params (param-nat W))
    (type-opaque T (process-type
        (port L - (integer #f #f (id W) ())))))
  (generic-interface "Outer" (params (param-nat W) (param-interface B))
    (type-opaque T (process-type)))
  (interface-inst "C" (instantiated-type (id Outer) (actuals 8 (apply (id G) 16)))
))
