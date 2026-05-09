(cast3-file
  (generic-interface "G" (params (param-nat W))
    (type-opaque T (process-type
        (port L - (integer #f #f (id W) ()))
        (port R + (integer #f #f (id W) ())))))
  (interface-inst "G8" (instantiated-type (id G) (actuals 8))
)
  (interface-inst "G16" (instantiated-type (id G) (actuals 16))
)
  (interface-inst "G32" (instantiated-type (id G) (actuals 32))
))
