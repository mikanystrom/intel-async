(cast3-file
  (generic-interface "Base" (params (param-nat W))
    (type-opaque T (process-type
        (port L - (integer #f #f (id W) ()))
        (port R + (integer #f #f (id W) ())))))
  (generic-interface "Derived" (params (param-nat W))
    (import (id Base))
    (reveal-partial (id T) (inst-type (id Base) (actuals (id W)) T))))
