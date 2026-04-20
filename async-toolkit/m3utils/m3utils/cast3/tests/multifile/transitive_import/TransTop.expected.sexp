(cast3-file
  (interface "TransTop"
    (import (ident "Middle"))
    (type-opaque "T" (process-type
        (port "Out" + (field-access (ident "Middle") "pair")))))
  (module "TransTop" (exports "TransTop")
    (import (ident "Middle"))
    (reveal "(ident "T")" (process
      (chp
        (skip))))))
