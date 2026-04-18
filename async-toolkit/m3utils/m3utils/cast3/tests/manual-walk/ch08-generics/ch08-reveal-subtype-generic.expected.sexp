(cast3-file
  (generic-interface "Base" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (generic-interface "Derived" (params (param-nat "W"))
    (import "Base")
    (reveal-partial "T" (inst-type "Base" (actuals (ident "W")) "T"))))
