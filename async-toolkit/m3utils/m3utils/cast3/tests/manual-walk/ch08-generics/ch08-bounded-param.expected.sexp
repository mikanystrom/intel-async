(cast3-file
  (generic-interface "BoundedParam" (params (param-nat-bounded W 1 64))
    (type-opaque T (process-type
        (port L - (integer #f #f (id W) ()))))))
