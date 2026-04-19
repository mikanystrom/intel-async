(cast3-file
  (interface "Strapped"
    (type-opaque "T" (process-type
        (strap-port "Pos" - (nat-type (int-lit 0) (int-lit 7)))
        (port "In" - (bits-type (int-lit 8)))
        (port "Out" + (bits-type (int-lit 8)))))))
