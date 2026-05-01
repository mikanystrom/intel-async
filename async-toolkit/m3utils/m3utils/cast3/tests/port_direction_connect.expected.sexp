(cast3-file
  (generic-interface "Src" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f (id W) ())))))
  (interface "DirConflict"
    (import (id Src))
    (type-opaque "T" (process-type)))
  (module "DirConflict" (exports "DirConflict")
    (import (id Src))
    (reveal (id T) (process
      (subcells
        (chan-decl "c" (slack 1))
        (instance "s1" (instantiated-type (inst-type (id Src) (actuals 8) "T") (actuals (id c))))
        (instance "s2" (instantiated-type (inst-type (id Src) (actuals 8) "T") (actuals (id c)))))))))
