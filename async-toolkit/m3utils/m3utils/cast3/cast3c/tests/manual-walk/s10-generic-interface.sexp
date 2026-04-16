(cast3-file
  (generic-interface "S10GenericInterface" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (ident "W")))
        (port "R" + (nat-sugar-type (ident "W")))))))
