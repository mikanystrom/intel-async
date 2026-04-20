(cast3-file
  (interface "QualUser"
    (import (ident "Defs"))
    (type-opaque "T" (process-type
        (port "R" + (field-access (ident "Defs") "word")))))
  (module "QualUser" (exports "QualUser")
    (import (ident "Defs"))
    (reveal "(ident "T")" (process
      (chp
        (send (ident "R") (field-access (ident "Defs") "ZERO")))))))
