(cast3-file
  (generic-interface "Elem" (params (param-nat W))
    (type-def T (integer #f #f (id W) ())))
  (generic-interface "TypedBuf" (params (param-interface E))
    (type-opaque T (process-type
        (port L - (member-access (id E) T))
        (port R + (member-access (id E) T))))))
