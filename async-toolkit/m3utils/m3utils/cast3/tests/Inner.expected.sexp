(cast3-file
  (generic-interface "Inner" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f (id W) ()))
        (port "R" + (integer #f #f (id W) ())))))
  (generic-interface "Middle" (params (param-nat "W") (param-nat "D"))
    (import (id Inner))
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f (id W) ()))
        (port "R" + (integer #f #f (id W) ())))))
  (generic-interface "Outer" (params (param-nat "W") (param-nat "D") (param-nat "N"))
    (import (id Middle))
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f (id W) ()))
        (port "R" + (integer #f #f (id W) ()))))))
