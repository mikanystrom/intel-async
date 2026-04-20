(cast3-file
  (interface "FromUser"
    (from-import (ident "SrcTypes") "word")
    (type-opaque "T" (process-type
        (port "R" + (ident "word")))))
  (module "FromUser" (exports "FromUser")
    (from-import (ident "SrcTypes") "word")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (send (ident "R") (int-lit 0)))))))
