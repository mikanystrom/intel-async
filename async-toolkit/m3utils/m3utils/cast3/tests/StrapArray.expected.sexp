(cast3-file
  (interface "StrapArray"
    (type-opaque "T" (process-type
        (strap-port "lookup" - (array-type (subrange-type (int-lit 0) (int-lit 3)) (bits-type (int-lit 8))))
        (port "Idx" - (nat-type (int-lit 0) (int-lit 3)))
        (port "Out" + (bits-type (int-lit 8)))))))
