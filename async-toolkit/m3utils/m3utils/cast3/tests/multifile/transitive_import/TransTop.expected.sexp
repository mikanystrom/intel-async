(cast3-file
  (interface "TransTop"
    (import (ident "Middle"))
    (type-opaque "T" (process-type
        (port "Out" + (field-access (ident "Middle") "pair")))))
  (module "TransTop" (exports "TransTop")
    (import (ident "Middle"))
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (skip))))))
