(cast3-file
  (interface "QualUser"
    (import (ident "Defs"))
    (type-opaque "T" (process-type
        (port "R" + (field-access (ident "Defs") "word")))))
  (module "QualUser" (exports "QualUser")
    (import (ident "Defs"))
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (send (ident "R") (field-access (ident "Defs") "ZERO")))))))
