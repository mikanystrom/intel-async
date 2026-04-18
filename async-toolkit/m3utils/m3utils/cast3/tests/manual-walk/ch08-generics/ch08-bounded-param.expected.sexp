(cast3-file
  (generic-interface "BoundedParam" (params (param-nat-bounded "W" (int-lit 1) (int-lit 64)))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))))))
