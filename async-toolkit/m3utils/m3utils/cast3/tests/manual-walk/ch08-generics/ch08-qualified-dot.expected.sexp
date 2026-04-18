(cast3-file
  (generic-interface "G" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (interface "User"
    (import "G")
    (type-def "S" (inst-type "G" (actuals (int-lit 8)) "T"))))
