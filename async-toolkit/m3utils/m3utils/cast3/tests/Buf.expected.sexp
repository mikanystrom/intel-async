(cast3-file
  (generic-interface "Buf" (params (param-nat "W") (param-nat "D"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (interface-inst "Buf8x4" (instantiated-type (ident "Buf") (actuals (int-lit 8) (int-lit 4)))
))
