(cast3-file
  (interface "ModB"
    (import (ident "Types"))
    (type-opaque "T" (process-type
        (port "Out" + (field-access (ident "Types") "word")))))
  (module "ModB" (exports "ModB")
    (import (ident "Types"))
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (send (ident "Out") (int-lit 1)))))))
