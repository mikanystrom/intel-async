(cast3-file
  (interface "StrapArray"
    (type-opaque "T" (process-type
        (strap-port "lookup" - (array-type (subrange-type 0 3) (integer #f #f 8 ())))
        (port "Idx" - (integer #f #f 2 (0 3)))
        (port "Out" + (integer #f #f 8 ()))))))
