(cast3-file
  (generic-interface "G" (params (param-nat W))
    (type-opaque T (process-type
        (port L - (integer #f #f (id W) ()))
        (port R + (integer #f #f (id W) ())))))
  (interface "User"
    (import (id G))
    (type-def S (inst-type (id G) (actuals 8) T))))
