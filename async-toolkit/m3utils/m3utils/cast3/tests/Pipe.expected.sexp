(cast3-file
  (generic-interface "Pipe" (params (param-nat "W") (param-nat "depth"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (interface-inst "Pipe8" (instantiated-type (ident "Pipe") (actuals (int-lit 8) (int-lit 2)))
))
