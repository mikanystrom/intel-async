(cast3-file
  (interface "LongName"
    (const-def VAL 99))
  (interface "User"
    (import-as (id LongName) L)
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255)))))))
