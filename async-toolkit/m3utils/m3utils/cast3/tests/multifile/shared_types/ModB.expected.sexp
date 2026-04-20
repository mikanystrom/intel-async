(cast3-file
  (interface "ModB"
    (import (ident "Types"))
    (type-opaque "T" (process-type
        (port "Out" + (field-access (ident "Types") "word")))))
  (module "ModB" (exports "ModB")
    (import (ident "Types"))
    (reveal "(ident "T")" (process
      (chp
        (send (ident "Out") (int-lit 1)))))))
