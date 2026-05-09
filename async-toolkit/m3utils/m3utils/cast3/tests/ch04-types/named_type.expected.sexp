(cast3-file
  (interface "NamedType"
    (type-def word (integer #f #f 32 ()))
    (type-opaque T (process-type
        (port L - (id word))
        (port R + (id word))))))
