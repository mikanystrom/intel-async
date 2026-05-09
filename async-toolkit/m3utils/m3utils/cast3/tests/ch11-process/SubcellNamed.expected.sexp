(cast3-file
  (interface "SubcellNamed"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "SubcellNamed" (exports "SubcellNamed")
    (import (id ProcessChpOnly))
    (reveal (id T) (process
      (subcells
        (chan-decl c (slack 1))
        (instance s0 (instantiated-type (member-access (id ProcessChpOnly) T) (actuals (port-map L (id L)) (port-map R (id c)))))
        (instance s1 (instantiated-type (member-access (id ProcessChpOnly) T) (actuals (port-map L (id c)) (port-map R (id R))))))))))
