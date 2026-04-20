(cast3-file
  (interface "ModA"
    (import (ident "Types"))
    (type-opaque "T" (process-type
        (port "Out" + (field-access (ident "Types") "word")))))
  (module "ModA" (exports "ModA")
    (import (ident "Types"))
    (reveal "(ident "T")" (process
      (chp
        (send (ident "Out") (int-lit 0)))))))
