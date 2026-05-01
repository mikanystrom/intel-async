(cast3-file
  (interface "Narrow"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 ()))
        (port "R" + (integer #f #f 8 ())))))
  (interface "Wide"
    (import-as (id Narrow) "N")
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 16 ()))
        (port "R" + (integer #f #f 16 ()))))))
