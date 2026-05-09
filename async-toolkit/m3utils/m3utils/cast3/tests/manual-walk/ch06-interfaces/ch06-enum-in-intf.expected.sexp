(cast3-file
  (interface "EnumIntf"
    (type-def state (enum-type idle busy done))
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255)))))))
