(cast3-file
  (generic-interface "SubcellElabIf" (params (param-nat N))
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "SubcellElabIf" (exports "SubcellElabIf")
    (import (id ProcessChpOnly))
    (reveal (id T) (process
      (subcells
        (elab-if (== (id N) 1)         (instance buf (instantiated-type (member-access (id ProcessChpOnly) T) (actuals (id L) (id R))))))))))
