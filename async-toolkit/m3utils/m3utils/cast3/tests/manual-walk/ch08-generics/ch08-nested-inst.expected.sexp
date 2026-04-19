(cast3-file
  (generic-interface "Inner" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (generic-interface "Outer" (params (param-nat "W") (param-interface "B"))
    (type-opaque "T" (process-type)))
  (interface-inst "Concrete" "Outer" (actuals (int-lit 8) (call (ident "Inner") (int-lit 8)))))
