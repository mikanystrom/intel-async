(cast3-file
  (interface "Strapped"
    (type-opaque T (process-type
        (strap-port Pos - (integer #f #f 3 (0 7)))
        (port In - (integer #f #f 8 ()))
        (port Out + (integer #f #f 8 ()))))))
