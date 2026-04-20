(cast3-file
  (interface "Inner" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (interface "Middle" (params (param-nat "W") (param-nat "D"))
    (import (ident "Inner"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (interface "Outer" (params (param-nat "W") (param-nat "D") (param-nat "N"))
    (import (ident "Middle"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W")))))))
