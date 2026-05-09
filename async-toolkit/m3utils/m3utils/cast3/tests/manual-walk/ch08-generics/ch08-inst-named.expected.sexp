(cast3-file
  (generic-interface "Stage" (params (param-nat W))
    (type-opaque T (process-type
        (port L - (integer #f #f (id W) ()))
        (port R + (integer #f #f (id W) ())))))
  (interface-inst "Stage16" (instantiated-type (id Stage) (actuals (named-actual W 16)))
))
