(cast3-file
  (interface "Narrow"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (interface "Wide"
    (import-as (ident "Narrow") "N")
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 16)))
        (port "R" + (bits-type (int-lit 16)))))))
