(cast3-file
  (generic-interface "Base" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (generic-interface "Derived" (params (param-nat "W"))
    (import (ident "Base"))
    (reveal-partial (ident "T") (inst-type (ident "Base") (actuals (ident "W")) "T"))))
