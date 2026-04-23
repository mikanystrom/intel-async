(cast3-file
  (generic-interface "G" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W"))))))
  (generic-interface "Outer" (params (param-nat "W") (param-interface "B"))
    (type-opaque "T" (process-type)))
  (interface-inst "C" (instantiated-type (ident "Outer") (actuals (int-lit 8) (call "G" (int-lit 16))))
))
