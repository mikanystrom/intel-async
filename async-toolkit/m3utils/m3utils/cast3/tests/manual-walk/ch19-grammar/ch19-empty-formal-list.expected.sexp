(cast3-file
  (interface "EmptyFormal"
    (func-forward nop
      (formals )
      (void-type))
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255)))))))
