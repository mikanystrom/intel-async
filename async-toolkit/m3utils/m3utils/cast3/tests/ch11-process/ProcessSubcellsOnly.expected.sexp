(cast3-file
  (interface "ProcessSubcellsOnly"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "ProcessSubcellsOnly" (exports "ProcessSubcellsOnly")
    (import (id ProcessChpOnly))
    (reveal (id T) (process
      (subcells
        (chan-decl c (slack 1))
        (instance s0 (instantiated-type (member-access (id ProcessChpOnly) T) (actuals (id L) (id c))))
        (instance s1 (instantiated-type (member-access (id ProcessChpOnly) T) (actuals (id c) (id R)))))))))
