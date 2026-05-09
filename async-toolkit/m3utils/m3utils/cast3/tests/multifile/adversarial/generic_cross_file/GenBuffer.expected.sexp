(cast3-file
  (generic-interface "GenBuffer" (params (param-nat W))
    (type-opaque T (process-type
        (port In - (integer #f #f (id W) ()))
        (port Out + (integer #f #f (id W) ()))))))
